"""Execute actual collection ARM code with synthetic ADC/DMA register events."""
import hashlib,json
from test_arm_phase1 import Machine,IMAGE,AXF,ROOT,error,hh,RCC
from unicorn.arm_const import UC_ARM_REG_SP, UC_ARM_REG_R3

BASES={1:0x40012400,2:0x40012800,3:0x40013C00}
RESULT=0x20006000
DATA=0x20006040
DMA=0x40020000

class AdcMachine(Machine):
    def __init__(self,adc=1,ch=4,n=10,mode=2,fault='',trigger=0x48000000):
        self.adc_pending=None
        self.adc_starts=[]
        self.raw=[]
        self.payload=[1,8,mode,adc,ch,n>>8,n&255]
        super().__init__(self.payload,fault,trigger)
        self.uc.reg_write(UC_ARM_REG_SP,0x20005F00)
        for i,mask in enumerate([0,0xC000,0xFFFF,0x3BF,0,0]):
            self.put(0x1FFF190C+i*4,mask)
        # First-order stimulus: values cover14bit high bits and all16raw bits
        # for differential data. They are transport samples, not analog models.
        self.mode=mode
        self.put(0x40022020,0x4000) # loaded IWDG_SW=1; emulate ordinary software-watchdog POR.
        self.put(DMA,9) # stale TC+TE must be cleared by actual code.
        self.uc.mem_write(DATA,b'\xAD\xDE'*16)
        self.adc_result_before=[]

    def on_write(self,u,access,a,n,v,data):
        super().on_write(u,access,a,n,v,data)
        if a==RCC+0x14 and v&3==2 and self.fault=='adc_sws_blocked':
            self.pending[a]=v&~0x30
        if a==RCC+0x9C and self.fault=='adc_clock_route_blocked':self.pending[a]=v&~0x300
        if a==0x40012708 and self.fault=='adc_clock_mode_blocked':self.pending[a]=0x30000
        if a==DMA+4:
            self.pending[DMA]=self.get(DMA)&~v
        if a==RCC+0x64 and v&0x3800:
            for base in BASES.values():
                for off in [0,4,8,12,16,20,24,0x30,0x34,0x38,0x3C,0xB0,0xC4,0x308]:
                    self.pending[base+off]=0
        for instance,base in BASES.items():
            if a==base:
                self.pending[a]=self.get(a)&~v
            if a!=base+8:
                continue
            if v&0x10:
                self.pending[a]=v&~0x14
            elif v&2:
                if self.fault!='stop_stuck':self.pending[a]=v&~3
            elif v&0x80000000:
                if self.fault!='no_calibration':
                    self.pending[a]=v&~0x80000000
                    self.pending[base]=self.get(base)|0x800
            elif v&4:
                self.adc_pending=(instance,base)
            elif v&1 and self.fault!='no_adc_ready':
                self.pending[base]=self.get(base)|1
        if a==RESULT+8 and v==2:
            assert self.get(DMA+8)&1==0
            assert self.get(DMA+12)==0
            assert all(self.get(b+8)&5==0 for b in BASES.values())
            assert self.get(RESULT+36)==self.get(RESULT+32)
            self.adc_result_before.append(self.uc.mem_read(DATA,32))

    def on_code(self,u,a,n,data):
        super().on_code(u,a,n,data)
        if a==IMAGE.addr('ATE430_WaitRegister') and self.fault in ('no_pll','adc_sws_blocked'):
            u.reg_write(UC_ARM_REG_R3,8) # Exercise the real failure branch without a silicon time claim.
        if self.adc_pending:
            if self.get(RESULT+52)==64000000:
                assert self.glob('SystemCoreClock')==64000000
                assert self.get(0x40022000)==2
                assert self.get(RCC+0x24)&0x3003D==8 # HSI16 /1 x4
                assert self.get(RCC+0x14)&0x7F33==0x5022
                assert self.get(RCC+0x18)&0x7700==0x5500
                assert self.get(0x40012708)&0x3F0000==0
                assert self.get(BASES[3]+0x308)&0x3F0000==0
                assert self.get(RCC+0x9C)&0x7F00==0x6D00 # all ADC gates, PLL for12 and3
            instance,base=self.adc_pending
            self.adc_pending=None
            self.adc_starts.append(instance)
            count=(self.get(base+0x30)&15)+1
            channel=(self.get(base+0x30)>>6)&31
            for rank in range(count):
                reg=base+0x30 if rank<4 else base+0x34+4*((rank-4)//5)
                shift=6*(rank+1) if rank<4 else 6*((rank-4)%5)
                assert (self.get(reg)>>shift)&31==channel
            assert self.get(base+12)==1 # explicit14bit, finite sequence, DMA-only
            assert self.get(base+0xB0)==(16 if self.mode==3 else 0)
            assert self.get(DMA+8)==0x5401
            assert self.get(DMA+12)==count
            assert self.get(DMA+16)==base+0x40
            assert self.get(DMA+20)==DATA
            assert self.get(DMA+24)==0
            assert self.get(0x40010008)&127==instance-1
            assert self.get(DMA)&9==0 # old flags are not accepted
            if self.fault=='no_dma':return
            if self.fault=='dma_error':
                self.put(DMA,8);return
            self.raw=[((instance*0x1345+i*0x951)&0x3FFF)|(0xC000 if self.mode==3 else 0) for i in range(count)]
            for i,raw in enumerate(self.raw):self.put(DATA+i*2,raw,2)
            self.put(DMA+12,1 if self.fault=='short_dma' else 0)
            self.put(DMA,1)
            self.put(base,(0 if self.fault=='no_eos' else 8)|(16 if self.fault=='overrun' else 0))
            self.put(base+8,self.get(base+8)&~4)


def header(m):return [m.get(RESULT+4*i) for i in range(16)]

def check_success(m):
    h=header(m)
    assert h[0]==0x44434441 and h[2]==2 and h[3]==0 and h[7]==14
    assert h[8]==h[9]==len(m.raw) and h[10]==DATA and h[11]==2 and h[12]==2*len(m.raw)
    assert h[1]==0x1000B and h[13:]==[64000000,0,1]
    assert [m.get(DATA+i*2,2) for i in range(len(m.raw))]==m.raw
    assert not hh(m) and error(m)==0
    assert not any(m.reads[b+0x40] for b in BASES.values()), 'CPU directly readADC DR'
    assert not any(DATA<=a<DATA+32 for a,n,v in m.writes), 'CPU overwrote DMA samples'
    assert m.adc_starts==[h[5]]


def main():
    cases=0
    for adc,maximum in [(1,11),(2,8),(3,17)]:
        for ch in range(4,maximum+1):
            for n in (1,10,16):
                m=AdcMachine(adc,ch,n)
                assert m.run(budget=2000000)=='return'
                check_success(m);cases+=1
    for adc in (1,2,3):
        for n in (1,10,16):
            m=AdcMachine(adc,4,n,3)
            assert m.run(budget=2000000)=='return'
            check_success(m);cases+=1

    failures=[]
    for fault,expected in [('no_calibration',3),('no_adc_ready',3),('no_dma',4),('dma_error',10),
                           ('short_dma',7),('no_eos',7),('overrun',7),('stop_stuck',3),('no_hsi',2),('no_pll',2),('adc_sws_blocked',2),('adc_clock_route_blocked',5),('adc_clock_mode_blocked',5)]:
        m=AdcMachine(fault=fault)
        assert m.run(budget=25000000 if fault=='no_hsi' else 3500000)=='return'
        if fault=='no_hsi':
            # The common FT/clock initialization fails before ADC dispatch.
            # Descriptor must remain EMPTY; public diagnostic identifies it.
            assert header(m)[2]==0 and not m.adc_starts and not hh(m)
        else:
            assert header(m)[2:4]==[3,expected] and header(m)[9]==0 and not hh(m),(fault,header(m),error(m))
        assert error(m)==expected
        failures.append(fault)
    for kwargs,expected in [({'n':0},1),({'n':17},1),({'adc':0},1),({'adc':4},1),({'mode':1},1),
                           ({'mode':4},11),({'adc':1,'ch':0},9),({'adc':3,'ch':20},9),
                           ({'adc':3,'ch':6,'mode':3},9),({'trigger':0x48000C05},9)]:
        m=AdcMachine(**kwargs);m.run(budget=1000000)
        assert header(m)[2:4]==[3,expected] and not m.adc_starts and not hh(m),(kwargs,header(m))
        failures.append(str(kwargs))
    m=AdcMachine();m.put(0x1FFF1918,0);m.run()
    assert header(m)[2:4]==[3,9] and not m.adc_starts
    failures.append('FT-selected mask excludesADC pad')
    m=AdcMachine(mode=3);m.put(0x1FFF1918,1<<5);m.run()
    assert header(m)[2:4]==[3,9] and not m.adc_starts
    failures.append('FT-selected mask excludes differential negative pad')

    m=AdcMachine();m.put(RESULT+8,2);m.put(RESULT+36,16)
    m.run('ATE430_AdcInvalidate')
    assert header(m)[2]==0 and header(m)[9]==0 and m.get(DATA,2)==0xDEAD
    m=AdcMachine(adc=3,n=10,mode=3)
    reason=m.run('Reset_Handler',budget=2500000)
    assert reason=='holding_output',reason
    check_success(m)
    snapshot=m.uc.mem_read(RESULT,96)
    m.run('ATE430_RecordCoreError',[0])
    assert m.uc.mem_read(RESULT,96)==snapshot and not hh(m)

    report=dict(result='PASS',AXF_sha256=hashlib.sha256(AXF.read_bytes()).hexdigest(),
                successful_collection_cases=cases,full_reset_scatter_main_case='PASS',
                faults_rejected=failures,CPU_ADC_DR_reads=0,CPU_sample_buffer_writes=0,
                result_region=['0x20006000','0x20006060'],data_address=hex(DATA),
                header_READY_written_last=True,SWD_kept_available=True,
                boundary='Synthetic ADC/DMA MMIO, actual linked ARM code; no analog, silicon timing, or ATE proof')
    (ROOT/'Validation/adc_dma_regression.json').write_text(json.dumps(report,indent=2)+'\n',encoding='utf-8')
    print(json.dumps(report,indent=2))


if __name__=='__main__':main()
