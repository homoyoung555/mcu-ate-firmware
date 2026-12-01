"""Actual linked ARM DAC/common dispatcher/idle receiver; digital MMIO only, not analog proof."""
import hashlib,json,random
from test_arm_phase1 import Machine,IMAGE,ROOT,RCC,error,hh

DAC=0x40007400;VREF=0x40012000;GC=0x48000800;GA=0x48000000
CR_MASK=0x7FFD7FFD;OC_MASK=0x7EF;TRIM=0x3F000000
CR_RESERVED=0x80028002;OC_RESERVED=0xC0000810;CLK_RESERVED=0x80000200
CODES=[1,2,4,8,0x10,0x20,0x40,0x80,0x100,0x200,0x400,0x800,0xFFF,0x9C4,0xC1C,0xE92,0]
CONFIGS=[(ch,b,ref) for ch in (1,2) for b in (0,1) for ref in range(6)]
def payload(c):return [*c[:3],c[3]>>8,c[3]&255]

class DacMachine(Machine):
    def __init__(self,cases=(),fault='',trigger=0x48000C0A,raw=None,trim=0x2B):
        self.cases=list(cases);self.checked=[];self.check_next=False;self.real_wait=False;self.wait_start=0
        self.ready_writes=[];self.trim=trim;self.pulses=[]
        data=[v for c in cases for v in payload(c)] if raw is None else list(raw)
        super().__init__([1,0x17]+data,fault,trigger)
        for i in range(6):self.put(0x1FFF190C+i*4,0x1FF if i==5 else 0xFFFF)
        self.put(DAC,CR_RESERVED|CR_MASK);self.put(DAC+0x38,OC_RESERVED|(trim<<24)|0x60)
        self.put(DAC+0x6C,CLK_RESERVED|0x1FF)
        self.put(VREF,0xABCD0000|9)
        self.put(DAC+0x2C,0x80000321);self.put(DAC+0x30,0x80000654)
        self.put(GC,0xAAAAAAAA);self.put(GC+12,0x55555555)
        self.put(GA,0xA5A5A5A5);self.put(GA+12,0xAAAAAAAA)
        self.put(0x48001400,3);self.put(0x48001000,(2<<6)|(2<<10));self.put(0x4800100C,0x80000000)
        if fault=='cal_active':self.put(DAC+0x38,self.get(DAC+0x38)|0x80)

    def on_read(self,u,access,a,n,v,data):
        if a==0x40000424:
            self.reads[a]+=1
            if self.fault!='timer_stuck':self.time+=1;self.put(a,(self.get(a)+1)&65535)
            return
        super().on_read(u,access,a,n,v,data)

    def on_write(self,u,access,a,n,v,data):
        super().on_write(u,access,a,n,v,data)
        assert not (0x08000000<=a<0x08040000 or 0x1FFF1000<=a<0x1FFF2000),hex(a)
        assert a not in (DAC+0x2C,DAC+0x30),'CPU must not write DOR'
        if a==DAC:
            self.pending[a]=(v&CR_MASK)|(self.get(a)&~CR_MASK)
            if self.fault=='enable_blocked':self.pending[a]&=~0x10001
        if a==DAC+0x38:
            self.pending[a]=(v&(OC_MASK|TRIM))|(self.get(a)&~(OC_MASK|TRIM))
            if self.fault=='output_blocked':self.pending[a]&=~3
        if a==DAC+0x6C:
            self.pending[a]=(v&0x1FF)|(self.get(a)&~0x1FF)
            if self.fault=='clock_blocked':self.pending[a]=(self.get(a)&~0x1FF)|0x1FF
        if a in (DAC+8,DAC+0x14):
            index=0 if a==DAC+8 else 1;dor=DAC+0x2C+4*index
            if self.fault!='stale_DOR':self.pending[dor]=(self.get(dor)&~0xFFF)|(v&0xFFF)
        if a==VREF:
            self.pending[a]=(v&15)|(self.get(a)&~15)
            if self.fault=='vref_blocked':self.pending[a]&=~1
        if a==RCC+0x8C:
            if self.fault=='gate_blocked':self.pending[a]=v&~0x10000
            if self.fault=='vref_gate_blocked':self.pending[a]=v&~0x100
        if a==RCC+0x74 and self.fault=='gpio_gate_blocked':self.pending[a]=v&~4
        if a==GC and self.fault=='gpio_mode_blocked':self.pending[a]=v&~3
        if a==GC+12 and self.fault=='gpio_pull_blocked':self.pending[a]=v|1
        if a==GA and self.fault=='vref_pin_blocked':self.pending[a]=v&~3
        if a==0x40000424 and self.fault=='timer_wrap':self.pending[a]=65530
        if a==0x20000000 and v>>24==0x17 and v&0xFFFF==0x3100:self.check_next=True

    def on_code(self,u,a,n,data):
        if self.real_wait and a==IMAGE.addr('ATE_PlatformReceiveByte'):
            for address,value in self.pending.items():self.put(address,value)
            self.pending.clear();self.instruction_count+=1;return
        super().on_code(u,a,n,data)
        if self.check_next:
            self.check_next=False;case=self.cases[len(self.checked)];self.verify_case(case)
            self.checked.append(case);self.ready_writes.append(len(self.writes))
        if self.real_wait and self.instruction_count-self.wait_start>3000:self.pause('output_held')

    def verify_case(self,c):
        ch,b,ref,code=c
        assert self.glob('SystemCoreClock')==8000000
        assert self.get(RCC+0x14)&0x3FF00==0 # HCLK/APB1/APB2 undivided.
        assert self.get(DAC)==CR_RESERVED|(1 if ch==1 else 0x10000)
        output=(1 if b else 2)|(4 if ch==2 else 0)|(8 if ref else 0)
        assert self.get(DAC+0x38)==OC_RESERVED|(self.trim<<24)|output
        assert self.get(DAC+0x6C)==CLK_RESERVED|0xDA
        assert self.get(DAC+0x2C+(ch-1)*4)==0x80000000|code
        assert self.get(GC)==0xAAAAAAAF and self.get(GC+12)==0x55555550
        if ref:
            assert self.get(VREF)==0xABCD0000|((ref-1)<<1)|1
            assert self.get(GA)&3==3 and self.get(GA+12)&3==0
        assert self.get(0x48001400)&3==3 and self.get(0x4800140C)&3==0
        assert self.get(0x48001000)==(2<<6)|(2<<10) and self.get(0x4800100C)==0x80000000
        assert not hh(self) and not error(self)

def main():
    count=0
    for cfg in CONFIGS:
        cases=[(*cfg,code) for code in CODES]
        m=DacMachine(cases);assert m.run(budget=2000000)=='waiting_next';assert m.checked==cases
        # All sixteen later code updates avoid channel/reference/route restarts.
        later=m.writes[m.ready_writes[0]:]
        assert not any(a in (DAC,DAC+0x38,DAC+0x6C,VREF,GC,GC+12,GA,GA+12) for a,n,v in later)
        assert m.received==2+5*len(cases);count+=len(cases)
    for trim in (0,1,0x20,0x3F):
        cases=[(*cfg,0x800) for cfg in CONFIGS]
        rng=random.Random(430+trim);rng.shuffle(cases)
        m=DacMachine(cases,trim=trim);assert m.run(budget=2000000)=='waiting_next';assert m.checked==cases;count+=len(cases)
    for cfg in CONFIGS:
        m=DacMachine([(*cfg,0xC00)],fault='timer_wrap');assert m.run()=='waiting_next';count+=1
    faults=[]
    for values in ([0,0,0,8,0],[3,0,0,8,0],[1,2,0,8,0],[1,0,6,8,0],[1,0,0,16,0]):
        m=DacMachine(raw=values);assert m.run()=='return';assert error(m)==1 and not hh(m)
        assert not any(DAC<=a<=DAC+0x6C for a,n,v in m.writes);faults.append(str(values))
    for fault,expected,ref in [('cal_active',9,0),('gate_blocked',5,0),('gpio_gate_blocked',5,0),
        ('enable_blocked',5,0),('output_blocked',5,0),('clock_blocked',5,0),('stale_DOR',5,0),
        ('gpio_mode_blocked',5,0),('gpio_pull_blocked',5,0),('vref_blocked',5,3),('vref_pin_blocked',5,3),
        ('vref_gate_blocked',5,3),('timer_stuck',3,0),('no_hsi',2,0)]:
        m=DacMachine([(1,1,ref,0x800)],fault=fault)
        assert m.run(budget=15000000 if fault=='no_hsi' else 1800000)=='return',fault
        assert error(m)==expected and not hh(m) and not m.checked,(fault,hex(m.get(0x20000000)))
        if fault=='cal_active':assert not any(DAC<=a<=DAC+0x6C for a,n,v in m.writes)
        assert m.get(DAC+0x38)&TRIM==m.trim<<24;faults.append(fault)
    for trigger,ref in ((0x48000800,0),(0x48000801,0),(0x48000000,3)):
        m=DacMachine([(1,1,ref,0x800)],trigger=trigger);assert m.run()=='return';assert error(m)==9
        assert not any(DAC<=a<=DAC+0x6C for a,n,v in m.writes);faults.append(f'trigger {hex(trigger)}')
    m=DacMachine([(1,0,0,0x400)],trigger=0x48000000);assert m.run()=='waiting_next';count+=1
    # The common receiver owns PA0 when it is the trigger; DAC must not change it to analog.
    assert m.get(GA)==(0xA5A5A5A5&~3) and m.get(GA+12)==0xAAAAAAAA
    for port,bit,ref in ((2,0,0),(2,1,0),(0,0,3)):
        m=DacMachine([(1,1,ref,0x800)]);m.put(0x1FFF190C+4*port,0xFFFF&~(1<<bit))
        assert m.run()=='return' and error(m)==9;faults.append(f'FT missing {port}:{bit}')
    m=DacMachine(raw=[1,1,3,8]);assert m.run()=='waiting_next' and not m.checked
    assert not any(DAC<=a<=DAC+0x6C for a,n,v in m.writes)
    first=(1,1,3,0x800)
    m=DacMachine([first],raw=payload(first)+[2,0,0,4]);assert m.run()=='waiting_next' and m.checked==[first]
    assert m.glob('dac_output_active')==1 and m.get(0x20000000)==0x17013100
    m=DacMachine([first],raw=payload(first)+[3,0,0,4,0]);assert m.run()=='return' and error(m)==1
    assert not m.get(DAC)&0x10001 and not m.get(DAC+0x38)&3 and m.glob('dac_output_active')==0
    # A same-configuration request must detect live drift, not restart into a fake ready.
    class Drift(DacMachine):
        def verify_case(self,c):
            super().verify_case(c)
            if not self.checked:self.put(DAC,self.get(DAC)&~1)
    m=Drift([first,first]);assert m.run()=='return' and error(m)==5 and len(m.checked)==1
    m=DacMachine([first]);assert m.run()=='waiting_next'
    m.real_wait=True;m.wait_start=m.instruction_count
    assert m.run('ATE_PlatformReceiveByte')=='output_held';m.verify_case(first)
    assert m.get(0x20000000)==0x17013100
    report=dict(result='PASS',AXF_sha256=hashlib.sha256(IMAGE.data).hexdigest(),configurations=24,
        code_points=CODES,successful_updates=count,continuous_code_updates_no_restart=True,mixed_configuration_chains=4,
        trim_values=[0,1,0x20,0x2B,0x3F],faults_rejected=faults,real_idle_receiver_preserves_ready=True,
        partial_initial_no_DAC_change=True,partial_next_holds_previous=True,invalid_next_disconnects=True,
        live_drift_detected=True,SWD_NRST_preserved=True,no_HH=True,no_Flash_OTP_write=True,
        scope='Actual ARM common dispatcher/DAC/idle receiver, synthetic register/timer model; no analog, PAD mapping or minimum timing proof')
    (ROOT/'Validation/dac_regression.json').write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8')
    print(json.dumps(report,ensure_ascii=False,indent=2))

if __name__=='__main__':main()
