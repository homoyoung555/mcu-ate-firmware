"""Real ARM wait/store path; injected EXTI wake is not an analog wake-time model."""
import hashlib,json
from arm_fixture import Machine,IMAGE,ROOT,RCC,EXTI,error,hh
from unicorn.arm_const import UC_ARM_REG_R0,UC_ARM_REG_R1,UC_ARM_REG_PC,UC_ARM_REG_PRIMASK

PD=0x48000C00;PC=0x48000800;PWR=0x40007000
FRAME=[1,0x0D,2,1,6]

class IoTimeMachine(Machine):
    def __init__(self,params=None,fault=''):
        self.awoken=False;self.helper_entered=False;self.marker_edges=[]
        self.edge_wfe=None;self.last_instruction=None;self.pc1_reads=0;self.source_snapshot=None
        self.fault_polls=0;self.post_wake_pc1_reads=0
        super().__init__(FRAME if params is None else params,fault,0x48000C0A)
        self.put(0x40022020,0xF3AA if fault!='option_resets_stop' else 0)
        self.put(PC+0x10,2 if fault=='initial_high' else 0)
        # GPIO timing must not depend on a running/gated RTC.
        self.put(0x40002804,0)
        self.fbist_modes=self.get(PD)&(0x3F<<14)

    def on_read(self,u,access,a,n,v,d):
        super().on_read(u,access,a,n,v,d)
        if a==PC+0x10:
            if self.awoken:self.post_wake_pc1_reads+=1
            self.pc1_reads+=1
            if self.fault=='early_gpio' and self.pc1_reads==2:self.put(a,2)

    def on_write(self,u,access,a,n,v,d):
        super().on_write(u,access,a,n,v,d)
        if a==RCC+0xB8 and v&0x100:self.pending[a]=v&~0xFF000100
        if a==EXTI+4 and v==2 and self.fault=='early_pulse':
            self.pending[EXTI+0x14]=2 # short pulse already ended before final arm check
        if a==PD+0x18 and v==1<<10:
            assert self.awoken,'marker raised before wake'
            assert self.last_instruction==self.edge_wfe+2,'C work or branch precedes edge store'
            assert u.reg_read(UC_ARM_REG_R0)==PD+0x18 and u.reg_read(UC_ARM_REG_R1)==1<<10
            self.marker_edges.append({'pc':hex(self.last_instruction),'clock':self.glob('SystemCoreClock')})
        if a==PWR and self.awoken and self.fault=='no_restore_ready':self.put(PWR+0x10,0)
        if self.awoken and self.fault=='no_restore_ready' and 0x20000000<=a<0x2000C000 and v==1000000 and a!=IMAGE.addr('SystemCoreClock'):
            self.pending[a]=8;self.fault_polls+=1

    def on_code(self,u,a,n,d):
        super().on_code(u,a,n,d)
        if self.reason:return
        self.last_instruction=a
        if a==IMAGE.addr('gpio_wake_time_edge'):
            self.helper_entered=True
            assert self.received==5
            assert (self.get(PD)&(3<<20))==1<<20 and not self.get(PD+0x14)&(1<<10)
            assert not self.get(PC)&(3<<2) and not self.get(PC+0xC)&(3<<2)
            assert self.get(PD)&(0x3F<<14)==self.fbist_modes,'FBIST pins changed'
            assert self.get(PWR)&1 and self.get(PWR)&0x10 and not self.get(PWR)&2
            assert self.get(EXTI)==2 and self.get(EXTI+4)==2 and self.get(EXTI+8)==2
            assert any(a==0xE000E180 and v&0x100 for a,n,v in self.writes),'EXTI1 NVIC not disabled'
            assert not self.get(EXTI+0xC)
            assert self.glob('SystemCoreClock')==1000000
            assert u.reg_read(UC_ARM_REG_PRIMASK)==1
            assert self.get(0xE000ED10)&4 and not hh(self)
            self.source_snapshot={'clock':self.glob('SystemCoreClock'),'EMR':self.get(EXTI+4),'RTSR':self.get(EXTI+8),'PD10_mode':(self.get(PD)>>20)&3}
        if a==IMAGE.addr('gpio_wake_time_hold'):
            assert self.marker_edges and self.get(PD+0x14)&(1<<10)
            assert not self.get(PC)&(3<<2),'timing branch must not publish PC1 HH'
            assert self.get(0x20000000)==0x0D063200
            assert self.glob('SystemCoreClock')==8000000 and not self.get(PWR)&1
            assert self.get(EXTI)==0 and self.get(EXTI+0x14)&2==0
            assert self.post_wake_pc1_reads==0,'short pulse still depends on post-wake GPIO level'
            self.pause('timing_complete');return
        op=bytes(u.mem_read(a,n))
        if op==b'\x40\xbf':u.reg_write(UC_ARM_REG_PC,(a+n)|1);return
        if op==b'\x20\xbf':
            helper,size=IMAGE.symbols['gpio_wake_time_edge'];helper&=~1
            if helper<=a<helper+size:
                self.edge_wfe=a
                assert not self.get(PD+0x14)&(1<<10) and not self.get(PC+0x10)&2
                if self.fault=='no_wake':self.pause('sleeping_no_edge');return
                self.awoken=True
                # Independent IMR/RTSR latch model: EMR alone does not set PR (RM13.2.3).
                if self.fault not in ('wrong_event','level_without_edge') and self.get(EXTI)&self.get(EXTI+8)&2:
                    self.put(EXTI+0x14,self.get(EXTI+0x14)|2)
                self.put(PC+0x10,0 if self.fault in ('wrong_event','short_pulse') else 2)
            u.reg_write(UC_ARM_REG_PC,(a+n)|1)

def main():
    m=IoTimeMachine();body=bytes(m.uc.mem_read(IMAGE.addr('gpio_wake_time_edge'),IMAGE.symbols['gpio_wake_time_edge'][1]))
    expected=bytes.fromhex('bff34f8f20bf01607047') # DSB SY; WFE; STR r1,[r0]; BX lr
    assert body==expected,body.hex()
    for fault in ('','short_pulse'):
        m=IoTimeMachine(fault=fault)
        assert m.run(budget=400000)=='timing_complete'
        assert len(m.marker_edges)==1 and m.marker_edges[0]['clock']==1000000 and not hh(m)
        assert m.post_wake_pc1_reads==0
        if fault=='short_pulse':assert not m.get(PC+0x10)&2
        assert not any(0x40002800<=a<0x40002860 for a in m.reads),'RTC/BKP dependency'
        assert not any(0x40002800<=a<0x40002860 for a,n,v in m.writes),'RTC/BKP touched'
    rejected=[]
    for fault,ee in [('initial_high',6),('early_gpio',6),('early_pulse',6),('option_resets_stop',9),('wrong_event',6),('level_without_edge',6),('no_restore_ready',3)]:
        n=IoTimeMachine(fault=fault);reason=n.run(budget=400000)
        assert reason=='return' and error(n)==ee and not hh(n),(fault,reason,hex(n.get(0x20000000)))
        assert not n.get(PD+0x14)&(1<<10),fault
        if fault=='no_restore_ready':assert n.fault_polls>0
        rejected.append(fault)
    n=IoTimeMachine(fault='no_wake');assert n.run()=='sleeping_no_edge' and not n.marker_edges
    rejected.append('missing_PC1_edge_no_marker_for_ATE_timeout')
    for f in ([1,0x0D,1,1,6],[1,0x0D,2,2,6],[1,0x0D,2,1,7]):
        n=IoTimeMachine(f);assert n.run()=='return' and error(n) and not n.helper_entered
        rejected.append('invalid_frame_'+''.join(f'{b:02X}' for b in f))
    n=IoTimeMachine(FRAME[:-1]);assert n.run()=='waiting_next' and not n.helper_entered
    rejected.append('missing_last_byte_no_marker')
    report={'result':'PASS','AXF_sha256':hashlib.sha256(IMAGE.data).hexdigest(),
            'frame_hex':'01 0D 02 01 06','roles':'PC1 rising wake input; PD10 L before sleep, first post-WFE STR raises H',
            'naked_helper_hex':body.hex(),'first_instruction_after_WFE':'STR r1,[r0]','post_wake_clock_at_marker':1000000,
            'faults_rejected':rejected,'final_marker_held_H':True,'PC1_remains_input':True,
            'positive_cases':['held_high','pulse_ended_before_CPU_readback'],
            'IMR_hardware_PR_latch_checked':True,'post_wake_PC1_level_reads':0,'ATE_deadline_us':15,
            'fixed_1ms_high_requirement':False,
            'no_generic_HH_publish':True,'RTC_BKP_independent':True,'fault_poll_counter_shortened_to':8,
            'limits':'Synthetic byte/MMIO/WFE/PR-latch events execute real linked ARM; no proof of physical15us timing, pad slew or Stop dwell. User specified15us; original420 PAT search stopped at user request.'}
    (ROOT/'Validation/io_wake_time_regression.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
    print(json.dumps(report,indent=2))

if __name__=='__main__':main()
