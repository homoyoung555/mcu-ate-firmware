"""Current ARM image: actual source configuration and DMA handoff; analog values synthetic."""
import hashlib,json
from test_arm_adc_dma import AdcMachine,header,BASES,DATA,RESULT,DMA
from test_arm_phase1 import ROOT,AXF,error,hh,RCC,Machine

INTERNAL={1:list(range(4))+[12,13,14],2:list(range(4))+list(range(9,15)),3:list(range(4))+[18,19]}
OPA_PADS=[0x10,0x15,0x21,0x2B]

class InternalMachine(AdcMachine):
    def __init__(self,adc,ch,n=10,fault='',trigger=0x48000000):
        self.channel=ch;self.instance=adc;self.source_fault=fault
        super().__init__(adc,ch,n,fault=fault,trigger=trigger)
        for i,mask in enumerate([0xFFFF]*5+[0x1FF]):self.put(0x1FFF190C+i*4,mask)
        self.put(0x40007438,0x2A000000)
        self.put(0x40007838,0x12340008) # Only VREFSEL may change in the 8bit block.

    def on_read(self,u,access,a,n,v,data):
        if a==0x40000424 and self.source_fault=='settle_timer_stuck':
            self.reads[a]+=1;return
        super().on_read(u,access,a,n,v,data)

    def on_write(self,u,access,a,n,v,data):
        super().on_write(u,access,a,n,v,data)
        if self.source_fault=='clock_route_blocked' and a==RCC+0x9C:self.pending[a]=v&~0x4000
        if self.source_fault=='clock_mode_blocked' and a==0x40012708:self.pending[a]=v&~0x30000
        if self.source_fault=='sample_time_blocked' and a in [BASES[self.instance]+0x14,BASES[self.instance]+0x18]:self.pending[a]=0
        if self.source_fault=='source_enable_blocked':
            if a in (0x40007400,0x40007800,0x40012000,0x40017000):self.pending[a]=0
            if a==0x40012708:self.pending[a]=v&~0x3C00000
        if self.source_fault=='vcc3_enable_blocked' and a==BASES[self.instance]+0xC4:self.pending[a]=0

    def check_sources(self):
        adc,ch=self.instance,self.channel
        assert self.get(0x20000004)==16000000
        assert self.get(0x40000428)==15 # Source settling uses 1MHz TIM3 at HCLK16.
        base=BASES[adc]
        smpr=base+0x14 if ch<10 else base+0x18
        assert self.get(smpr)==6<<(3*(ch if ch<10 else ch-10))
        vcc3=(adc==1 and ch==14) or (adc==3 and ch==19)
        assert self.get(base+0xC4)==(32 if vcc3 else 0)
        assert self.get(0x40012708)&0x3F0000==0x30000
        if ch<4:
            assert self.get(0x40017000+ch*4)==0x8101
            pad=OPA_PADS[ch];gpio=0x48000000+(pad>>4)*0x400;shift=(pad&15)*2
            assert self.get(gpio)&(3<<shift)==3<<shift
            assert self.get(gpio+12)&(3<<shift)==0
        elif adc==2 and 9<=ch<=12:
            idx=ch-9;block=0x40007400 if idx<2 else 0x40007800
            assert self.get(block)==(1 if idx%2==0 else 0x10000)
            assert self.get(block+(8 if idx%2==0 else 0x14))==[1489,1365,128,159][idx]
            if idx<2:assert self.get(block+0x38)==0x2A000000|(0x20 if idx==0 else 0x40)
            else:
                assert self.get(block+0x38)==0x12340000
                assert not any(a==block+0x38 and ((v^0x12340008)&~8) for a,n,v in self.writes)
        elif adc==2 and ch==13:
            assert self.get(0x40012000)&15==1
        elif not vcc3:
            expected=0x800000 if adc==2 and ch==14 else (0x3400000 if ch in (13,18) else 0x400000)
            assert self.get(0x40012708)&0x7C00000==expected

    def on_code(self,u,a,n,data):
        if self.adc_pending:
            # Writes have already committed in Machine before reaching this callback on the next instruction.
            for address,value in self.pending.items():self.put(address,value)
            self.pending.clear()
            self.check_sources()
        super().on_code(u,a,n,data)

def verify(m):
    h=header(m)
    assert h[2:4]==[2,0] and h[7]==14 and h[8]==h[9]==len(m.raw)
    assert h[13:]==[16000000,6,5]
    assert m.get(DMA+8)&1==0 and m.get(DMA+12)==0
    assert [m.get(DATA+2*i,2) for i in range(len(m.raw))]==m.raw
    assert not hh(m) and not error(m)
    assert not any(m.reads[b+0x40] for b in BASES.values())
    assert not any(DATA<=a<DATA+32 for a,n,v in m.writes)
    assert m.adc_starts==[h[5]]

def main():
    cases=[]
    for adc,channels in INTERNAL.items():
        for ch in channels:
            for count in (1,10,16):
                m=InternalMachine(adc,ch,count)
                assert m.run(budget=3000000)=='return'
                verify(m)
                cases.append({'ADC':adc,'channel':ch,'count':count})
    faults=[]
    for adc,ch in ((1,0),(1,12),(1,13),(2,9),(2,10),(2,11),(2,12),(2,13),(2,14),(3,18)):
        m=InternalMachine(adc,ch,fault='source_enable_blocked')
        assert m.run(budget=3000000)=='return'
        assert header(m)[2:4]==[3,3] and not m.adc_starts and not hh(m),(adc,ch,header(m))
        faults.append(f'source_enable_blocked ADC{adc}CH{ch}')
    for fault,expected in [('clock_route_blocked',5),('clock_mode_blocked',5),('sample_time_blocked',5),('settle_timer_stuck',3)]:
        m=InternalMachine(2,9,fault=fault)
        assert m.run(budget=8000000)=='return'
        assert header(m)[2:4]==[3,expected] and not m.adc_starts and not hh(m),(fault,header(m))
        faults.append(fault)
    for adc,ch in ((1,14),(3,19)):
        m=InternalMachine(adc,ch,fault='vcc3_enable_blocked')
        assert m.run()=='return' and header(m)[2:4]==[3,5] and not m.adc_starts
        faults.append(f'VCC3_EN write blocked ADC{adc}CH{ch}')
    for adc,ch in ((1,15),(2,15),(3,20)):
        m=InternalMachine(adc,ch)
        assert m.run()=='return' and header(m)[2:4]==[3,9] and not m.adc_starts
        faults.append(f'unsupported ADC{adc}CH{ch}')
    m=InternalMachine(1,0);m.put(0x1FFF1910,0);m.run()
    assert header(m)[2:4]==[3,9] and not m.adc_starts
    faults.append('OPA input missing from FT')
    m=InternalMachine(1,0,trigger=0x48000400);m.run()
    assert header(m)[2:4]==[3,9] and not m.adc_starts
    faults.append('OPA input conflicts with FT trigger')
    m=InternalMachine(2,9);m.put(0x1FFF1A84,0xFFFFFFFF);m.run()
    assert header(m)[2:4]==[3,5] and error(m)==5 and not m.adc_starts
    faults.append('HSI16 trim absent: preserve first error in descriptor')
    report={'result':'PASS','AXF_sha256':hashlib.sha256(AXF.read_bytes()).hexdigest(),'successful_cases':len(cases),
        'cases':cases,'faults_rejected':faults,'implemented_internal_channels':sum(map(len,INTERNAL.values())),
        'ADC_clock_hz':16000000,'sample_time_code':6,'DAC12_bits':12,'DAC34_bits':8,
        'ADC_CPU_DR_reads':0,'CPU_sample_writes':0,'scope':'Actual ARM configuration and DMA handoff, synthetic peripheral/stimulus model; no analog or silicon proof'}
    (ROOT/'Validation/adc_internal_regression.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    print(json.dumps({k:v for k,v in report.items() if k!='cases'},ensure_ascii=False,indent=2))
if __name__=='__main__':main()
