"""Execute production dispatcher, BKP markers and pre-CRT resume in current AXF."""
import hashlib,json
from arm_fixture import Machine,IMAGE,ROOT,RCC,hh
from unicorn.arm_const import UC_ARM_REG_R0,UC_ARM_REG_PC

KR,PR,RLR,SR=0x40003000,0x40003004,0x40003008,0x4000300C
BKP0,BKP4=0x40002840,0x40002850

class WdgMachine(Machine):
    def __init__(self,params=(),fault='',retained=None):
        self.running=False;self.sync=0;self.hold_enter=None;self.hold_action=None;self.violations=[];self.feeds=0
        super().__init__(params,fault,0x48000C0A)
        self.put(0x40022020,0xF3AA);self.put(0x40002804,0x28)
        self.put(RCC+0xB8,0x08000000)
        if retained:
            ram,regs=retained;self.uc.mem_write(0x20000000,ram)
            for a,v in regs.items():self.put(a,v)
            self.put(RCC+0xB8,0x20000000);self.running=True

    def on_read(self,u,access,a,n,v,d):
        super().on_read(u,access,a,n,v,d)
        if a==SR and self.sync and self.running:
            self.sync-=1
            if not self.sync and self.fault!='stuck_sync':self.put(SR,0)

    def on_write(self,u,access,a,n,v,d):
        super().on_write(u,access,a,n,v,d)
        if a==RCC+0xB8 and v&0x100:self.pending[a]=0
        if a==KR:
            if v==0xCCCC:self.running=True
            if v==0xAAAA:self.feeds+=1
        if a in (PR,RLR):
            assert n==4,'non-word IWDG write'
            assert self.running,'configuration before software start'
            if a==RLR:assert self.get(SR)&1==0,'RLR written before PVU completion'
            self.put(SR,self.get(SR)|(1 if a==PR else 2));self.sync=3
        if BKP0<=a<=BKP4:
            # Clock-gated BKP fixture: prevents a readback test from passing by write-through.
            assert self.get(RCC+0xB0)&0x8000,'BKP marker without RTC gate'
        if 0x20000000<=a<0x2000C000 and v==1000000 and self.fault=='stuck_sync':self.pending[a]=8

    def on_code(self,u,a,n,d):
        super().on_code(u,a,n,d)
        if self.reason:return
        if a==IMAGE.addr('ATE430_IwdgHold'):
            action=u.reg_read(UC_ARM_REG_R0)
            if action==5:self.pause('fail');return
            self.hold_action=action
            self.hold_enter=self.instruction_count
        if hh(self):self.pause('complete');return
        if self.hold_action==1 and self.hold_enter and self.instruction_count-self.hold_enter>40:
            self.pause('wait_run_reset');return
        if bytes(u.mem_read(a,n))==b'\x30\xbf':self.pause('wait_stop_reset')
        if bytes(u.mem_read(a,n)) in (b'\x40\xbf',b'\x20\xbf'):
            u.reg_write(UC_ARM_REG_PC,(a+n)|1)

    def kept(self):
        regs={a:self.get(a) for a in range(0x40002800,0x40002854,4)}
        regs.update({RCC+0xB0:self.get(RCC+0xB0),PR:self.get(PR),RLR:self.get(RLR)})
        return bytes(self.uc.mem_read(0x20000000,0xC000)),regs

def main():
    reports=[]
    frames=[('RUN',[1,0x15,4],0,10,'wait_run_reset'),
            ('Stop1-short',[1,0x0D,2,1,0x80,2,3,1,0,0,8],6,8,'wait_stop_reset'),
            ('Stop1-long',[1,0x0D,2,1,0x80,2,3,1,0,0,0x80],6,0x80,'wait_stop_reset')]
    for name,frame,pr,rlr,expected in frames:
        m=WdgMachine(frame)
        assert m.run(budget=500000)==expected,(name,m.reason,hex(m.get(0x20000000)))
        assert m.received==len(frame) and m.get(PR)==pr and m.get(RLR)==rlr
        if name=='RUN':assert m.get(BKP4)==0x49574404 and m.get(0x20000000)==0x15042300
        else:assert m.get(BKP0)==0x50575243 and m.glob('SystemCoreClock')==1000000
        assert not hh(m)
        # Resume goes through real SystemInit: POWER first, then ordinary IWDG.
        r=WdgMachine(retained=m.kept())
        assert r.run('SystemInit',budget=500000)=='complete',(name,r.reason,hex(r.get(0x20000000)))
        assert hh(r) and r.get(RLR)==0xFFF and r.get(PR)==6
        assert r.get(BKP4 if name=='RUN' else BKP0)==0
        assert r.get(RCC+0xB8)==0
        assert all(n==4 for a,n,v in r.writes if KR<=a<=SR)
        reports.append(name+': requestedD/R, marker, reset resume, consume marker/flags, wordIWDG, HH PASS')
        for fault in ('wrong_cause','bad_marker'):
            f=WdgMachine(retained=m.kept())
            if fault=='wrong_cause':f.put(RCC+0xB8,0x30000000)
            else:f.put(BKP4 if name=='RUN' else BKP0,0)
            assert f.run('SystemInit',budget=500000)=='fail',(name,fault,f.reason,hex(f.get(0x20000000)))
            assert not hh(f)
    for frame in ([1,0x15,4],[1,0x0D,2,1,0x80,2,3,1,0,0,8]):
        m=WdgMachine(frame,'stuck_sync');assert m.run(budget=500000) in ('fail','return')
        assert m.get(0x20000000)&255==3 and not hh(m)
    result={'result':'PASS','AXF_sha256':hashlib.sha256(IMAGE.data).hexdigest(),'reports':reports,
            'access_width':32,'PR_PVU_before_RLR':True,'BKP_gate_modeled':True,
            'faults':'mixed reset, missing marker, sync timeout','hardware':'NOT_TESTED',
            'limits':'Actual ARM with byte/MMIO/reset fixture; gated BKP and start-required sync are test conditions, not proven field root cause; no physical short-period timing proof.'}
    (ROOT/'Validation/iwdg_full_regression.json').write_text(json.dumps(result,indent=2)+'\n',encoding='utf-8')
    print(json.dumps(result,indent=2))

if __name__=='__main__':main()
