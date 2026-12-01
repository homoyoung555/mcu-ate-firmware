"""Linked ARM dispatcher/ISR and injected sleep/wake events; no silicon timing claim."""
import hashlib,json
from arm_fixture import Machine,IMAGE,ROOT,RCC,EXTI,LP,error,hh
from unicorn.arm_const import UC_ARM_REG_PC,UC_ARM_REG_PRIMASK

PWR=0x40007000
ISER=0xE000E104;ICER=0xE000E184;ISPR=0xE000E204;ICPR=0xE000E284
IRQBIT=1<<(50-32)

def frame(d=2,arr=1023):
    return [1,0x0D,2,1,0x80,2,0x0A,1,1,1,d,1,arr>>8,arr&255]

class LptimMachine(Machine):
    def __init__(self,params=None,fault=''):
        self.irq_enabled=False;self.irq_pending=False;self.started=False;self.sleep_count=0
        self.irq_entries=0;self.sleep_snapshot=None;self.config_writes=[]
        self.shortened_fault_polls=0
        super().__init__(frame() if params is None else params,fault,0x48000C0A)
        self.put(0x40022020,0xF3AA)
        # Leave RTC/BKP unclocked and not ready: this source must not depend on them.
        self.put(0x40002804,0)

    def on_write(self,u,access,a,n,v,d):
        super().on_write(u,access,a,n,v,d)
        # Speed only fault-case timeout exhaustion; execute the ARM error path unchanged.
        if self.fault in ('no_lsi','no_arrok','stale_flag') and 0x20000000<=a<0x2000C000 and v==1000000 and a!=IMAGE.addr('SystemCoreClock'):
            self.pending[a]=8;self.shortened_fault_polls+=1
        if a==RCC+0xB8 and v&0x100:self.pending[a]=v&~0xFF000100
        if a==ISER:
            self.irq_enabled=self.irq_enabled or bool(v&IRQBIT)
            self.pending[ISER]=IRQBIT if self.irq_enabled else 0
        elif a==ICER:
            if v&IRQBIT:self.irq_enabled=False
            self.pending[ISER]=IRQBIT if self.irq_enabled else 0
        elif a==ICPR:
            if v&IRQBIT:self.irq_pending=False
            self.pending[ISPR]=IRQBIT if self.irq_pending else 0
        if LP<=a<=LP+0x20:
            assert n==4,'non-word LPTIM access'
            if a in (LP+8,LP+0xC):
                assert not self.get(LP+0x10)&1,'IER/CFGR changed with ENABLE=1'
            self.config_writes.append((a,v))
        if a==LP+0x18 and self.fault=='arr_readback':self.pending[a]=v^1
        if a==LP+0x10 and v&2:
            assert v&1 and self.get(LP+8)==2
            assert self.get(RCC+0xB8)&0x100==0,'reset flags not consumed'
            assert self.received==len(self.params)
            assert u.reg_read(UC_ARM_REG_PRIMASK)==1
            self.started=True
            if self.fault=='early_event':
                self.pending[LP]=2;self.irq_pending=True;self.pending[ISPR]=IRQBIT

    def on_code(self,u,a,n,d):
        super().on_code(u,a,n,d)
        if self.reason:return
        if a==IMAGE.addr('LPTIM_IRQHandler'):self.irq_entries+=1
        if hh(self):self.pause('complete');return
        op=bytes(u.mem_read(a,n))
        if op in (b'\x40\xbf',b'\x20\xbf'):
            u.reg_write(UC_ARM_REG_PC,(a+n)|1);return
        if op==b'\x30\xbf':
            self.sleep_count+=1
            assert self.started and self.irq_enabled and not self.irq_pending
            assert u.reg_read(UC_ARM_REG_PRIMASK)==1
            assert self.get(0xE000ED10)&4 # SLEEPDEEP
            assert self.get(PWR)&1 and self.get(PWR)&0x10 # register table PWR R14: Stop1 LPR
            assert not self.get(PWR)&2 # not Standby
            assert self.glob('SystemCoreClock')==1000000
            assert self.get(EXTI)==1<<26 and self.get(EXTI+4)==0
            assert self.get(LP+8)==2 and self.get(LP+0x10)&1
            assert self.get(RCC+0x84)&0x10000
            assert self.get(RCC+0x80)==0 # TIM3 setup clock stopped before sleep
            assert self.get(0x40000400)&1==0 and not hh(self)
            self.sleep_snapshot={'ARR':self.get(LP+0x18),'PRESC':self.get(LP+0xC)>>9,
                                 'IMR':self.get(EXTI),'clock':self.glob('SystemCoreClock')}
            if self.fault=='no_count':self.pause('no_wakeup');return
            if self.fault=='arrok_only':self.put(LP,16)
            elif self.fault=='wrong_wake':self.put(LP,0)
            elif self.fault=='wrong_irq_event':self.put(LP,1)
            else:self.put(LP,2)
            self.irq_pending=self.fault not in ('no_irq','arrok_only','wrong_wake')
            self.put(ISPR,IRQBIT if self.irq_pending else 0)
            u.reg_write(UC_ARM_REG_PC,(a+n)|1);return
        if self.irq_pending and self.irq_enabled and not self.in_irq and u.reg_read(UC_ARM_REG_PRIMASK)==0:
            self.irq='LPTIM_IRQHandler';self.pause('interrupt')

def main():
    good=[]
    for d in (1,2,4,8,16,32,64,128):
        m=LptimMachine(frame(d));assert m.run(budget=600000)=='complete'
        assert m.received==14 and error(m)==0 and m.sleep_count==1 and m.irq_entries==1
        assert m.sleep_snapshot['PRESC']==d.bit_length()-1 and m.sleep_snapshot['ARR']==1023
        assert m.get(0x08000000+(16+50)*4)==IMAGE.addr('LPTIM_IRQHandler')|1
        assert m.glob('SystemCoreClock')==8000000 and not m.get(0xE000ED10)&4
        assert not m.irq_enabled and not m.irq_pending and not m.get(LP+0x10)&1
        assert not m.get(RCC+0x84)&0x10000 and m.get(0x40000400)&1==0
        assert not any(0x40002800<=a<0x40002860 for a in m.reads),'RTC/BKP dependency'
        assert not any(0x40002800<=a<0x40002860 for a,n,v in m.writes),'RTC/BKP write'
        good.append({'divider':d,'ARR':1023,'sleep_irq_restore_HH':True})
    rejected=[]
    for fault in ('arr_readback','early_event','arrok_only','wrong_wake','wrong_irq_event','no_irq'):
        m=LptimMachine(fault=fault);reason=m.run(budget=600000)
        assert reason=='return' and error(m) and not hh(m),(fault,reason,hex(m.get(0x20000000)))
        if fault in ('arr_readback','early_event'):assert m.sleep_count==0
        rejected.append(fault)
    m=LptimMachine(fault='no_count');assert m.run()=='no_wakeup' and not hh(m)
    rejected.append('no_count_holds_for_ATE_timeout')
    for idx,value in [(5,1),(5,3),(7,2),(8,2),(9,2),(10,0),(10,3),(11,2)]:
        p=frame();p[idx]=value
        if idx==5 and value==1:p[2]=1
        m=LptimMachine(p);assert m.run()=='return' and error(m)==1 and not hh(m)
        assert not m.started
        rejected.append(f'parameter_{idx}_{value}')
    for d,arr in [(1,0),(1,1),(1,62)]:
        m=LptimMachine(frame(d,arr));assert m.run()=='return' and error(m)==1 and not m.started
        rejected.append(f'entry_budget_D{d}_ARR{arr}')
    m=LptimMachine(frame()[:-1]);assert m.run()=='waiting_next' and not m.started and not hh(m)
    rejected.append('missing_last_byte_waits_no_start_no_HH')
    # Fault-only stack counters shortened to8, as in the inherited POWER/IWDG fixtures.
    for fault in ('no_lsi','no_arrok','stale_flag'):
        m=LptimMachine(fault=fault);reason=m.run(budget=600000)
        assert reason=='return' and error(m)==3 and not m.started and not hh(m),(fault,reason,hex(m.get(0x20000000)))
        assert m.shortened_fault_polls>0
        rejected.append(fault)
    report={'result':'PASS','AXF_sha256':hashlib.sha256(IMAGE.data).hexdigest(),
            'successful_dividers':good,'faults_rejected':rejected,'actual_vector_and_ISR':True,
            'RTC_BKP_independent':True,'HAL_legacy_EXTI24_not_used':True,
            'fault_timeout_stack_counters_shortened_to':8,
            'transport':'byte input fixture; full production dispatcher, MMIO, ISR and result code executed',
            'limits':'Synthetic register/IRQ and WFI completion injection; not silicon current, clock-domain or physical Stop dwell proof. New V01_10 awaits ATE; V01_07 LPTIM has separate user PASS feedback.'}
    (ROOT/'Validation/lptim_wake_regression.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
    print(json.dumps(report,indent=2))

if __name__=='__main__':main()
