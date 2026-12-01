"""Execute current linked CP1 command routing/PVD/GPIO code with synthetic PVDO states."""
import hashlib
import json
from arm_fixture import Machine,IMAGE,ROOT,RCC,error
from unicorn.arm_const import UC_ARM_REG_PRIMASK

PD=0x48000C00;PC=0x48000800;PE=0x48001000;PWR=0x40007000;TIM3=0x40000400
SEQUENCE=[0,1,1,0,1,0,0,1]*8


class PvdMachine(Machine):
    def __init__(self,level=1,fault='',params=None,initial=0):
        self.sequence_index=0;self.outputs=[];self.pc_latch=None;self.owned=False
        self.pvd_entered=False;self.initial=initial
        super().__init__([1,14,level] if params is None else params,fault,0x48000C0A)
        self.put(PC,0xAAAAAAAA);self.put(PD,0xAAAAAAAA);self.put(PE,0xAAAAAAAA)
        self.put(PC+12,0x55555555);self.put(PD+12,0x55555555)
        self.put(PWR+4,0x80000F00) # unrelated bit and filters initially set
        self.put(PWR+16,0x800000|(initial<<22))
        self.put(0x40010004,4 if fault=='locked' else 0)
        self.put(PD+16,(1<<10) if fault=='sender_high' else 0)
        if fault=='trim_erased':self.put(0x1FFF1A80,0xFFFFFFFF)

    def on_read(self,u,access,a,n,v,data):
        super().on_read(u,access,a,n,v,data)
        if a==TIM3+0x24 and self.fault=='no_timer':self.put(a,0)
        if a==PWR+16:
            bit=SEQUENCE[self.sequence_index%len(SEQUENCE)] if self.owned else self.initial
            self.put(a,(self.get(a)&~(1<<22))|(bit<<22))

    def on_write(self,u,access,a,n,v,data):
        super().on_write(u,access,a,n,v,data)
        if self.pvd_entered:
            assert not (PE<=a<PE+0x400),'CP1 PVD modified SWD port'
            if a==PD:assert (v&~(3<<20))==(0xAAAAAAAA&~(3<<20)),'FBIST/other D pins changed'
            if a==PC:assert (v&~(3<<2))==(0xAAAAAAAA&~(3<<2)),'Other C pins changed'
            if a==PC+24:
                self.pc_latch=1 if v&2 else 0
                assert v in (2,2<<16)
            if a==PD+24:
                assert v in (1<<10,1<<26)
                high=1 if v&(1<<10) else 0
                assert high==self.pc_latch,'Two outputs used different PVDO samples'
                if self.owned:
                    assert high==SEQUENCE[self.sequence_index%len(SEQUENCE)]
                    self.outputs.append(high);self.sequence_index+=1
                    if len(self.outputs)==len(SEQUENCE):self.pending_pause='pvd_monitor'
            if a==PWR+4 and self.fault=='config_blocked':self.pending[a]=v&~1
            assert a!=0x40010004,'PVDL lock written'
            assert a not in range(0x40022010,0x40022080),'Flash/Option register written'

    def on_code(self,u,a,n,data):
        super().on_code(u,a,n,data)
        if self.reason:return
        if a==IMAGE.addr('ATE430_Cp1PvdRun'):self.pvd_entered=True
        self.owned=(self.get(PD)&(3<<20))==(1<<20) and (self.get(PC)&(3<<2))==(1<<2)


passed=[]
for level in range(1,8):
    for initial in (0,1):
        m=PvdMachine(level,initial=initial)
        assert m.run()=='pvd_monitor'
        assert m.received==3 and m.outputs==SEQUENCE and error(m)==0
        assert m.get(0x20000000)==(14<<24)|(level<<16)|0x3100
        assert m.get(PWR+4)&0x0F==((level<<1)|1)
        assert m.get(PWR+4)&0xF00==0 and m.get(PWR+4)&0x80000000
        assert m.get(PE)==0xAAAAAAAA
        assert m.get(PC+12)&(3<<2)==0 and m.get(PD+12)&(3<<20)==0
        assert m.get(PC+4)&2==0 and m.get(PD+4)&(1<<10)==0
        assert m.get(TIM3+0x28)==7 and m.get(TIM3)&1==0
        assert m.get(0x40000000)&1==0 and m.get(0x4000000C)==0
        assert m.uc.reg_read(UC_ARM_REG_PRIMASK)==1
        assert not any(0x1FFF1900<=a<0x1FFF1930 for a in m.reads),'FT page read'
        passed.append(dict(level=level,initial_PVDO=initial,transitions=len(SEQUENCE),diag=hex(m.get(0x20000000))))

rejected=[]
for level in (0,8,255):
    m=PvdMachine(level);assert m.run()=='return' and error(m)==1
    assert not m.outputs and m.get(PC)==0xAAAAAAAA and (m.get(PD)&(3<<20))==0
    rejected.append(f'invalid_level_{level}')
for fault,expected in [('locked',9),('config_blocked',5),('no_timer',3),('sender_high',3),('trim_erased',5),('no_hsi',2)]:
    m=PvdMachine(fault=fault)
    assert m.run(budget=15000000 if fault=='no_hsi' else 1000000)=='return',(fault,m.reason)
    assert error(m)==expected,(fault,error(m),hex(m.get(0x20000000)))
    assert not m.outputs and m.get(PC)==0xAAAAAAAA and (m.get(PD)&(3<<20))==0
    rejected.append(fault)
m=PvdMachine(params=[1,14]);assert m.run()=='waiting_next'
assert m.received==2 and not m.outputs and (m.get(PD)&(3<<20))==0
rejected.append('missing_level_waits_without_output')
report=dict(result='PASS',AXF_sha256=hashlib.sha256(IMAGE.data).hexdigest(),
    positive=passed,rejected=rejected,frame='01 0E level01..07,PD10 receive; PD10/PC1 continuous state',
    total_following_samples=len(passed)*len(SEQUENCE),reserved_pins_unchanged=True,FT_page_not_read=True,
    PVD_filter_disabled=True,PVDL_not_written=True,generic_PASS_not_published=True,
    scope='Actual linked ARM dispatcher/configuration/timer/GPIO with synthetic byte input and PVDO. No analog threshold/current/pad-timing or ATE compiler proof.')
(ROOT/'Validation/pvd_cp1_regression.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print(json.dumps(dict(result='PASS',positive=len(passed),following_samples=report['total_following_samples'],rejected=rejected),ensure_ascii=False))
