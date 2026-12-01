"""Execute production COMP selection/switching code; analog output is not simulated."""
import hashlib,json,random
from test_arm_phase1 import Machine,IMAGE,ROOT,RCC,error,hh

P={1:[0x35,0x2B,0x27],2:[0x34,0x2A,0x26],3:[0x33,0x29,0x24],
   4:[0x31,0x28,0x21],5:[0x30,0x2D,0x25],6:[0x2F,0x2C,0x20]}
N={1:0x0F,2:0x10,3:0x11,4:0x12,5:0x13,6:0x14}
OUT={1:[(0x1B,9),(0x26,12),(0x38,12),(0x3F,8),(0x58,7)],
     2:[(0x1C,9),(0x27,12),(0x37,12),(0x56,8),(0x58,8)],
     3:[(0x1D,9),(0x28,12),(0x36,12),(0x58,9)],
     4:[(0x19,9),(0x29,12),(0x39,9),(0x58,11)],
     5:[(0x1F,9),(0x2A,12),(0x38,9),(0x58,12)],
     6:[(0x1E,9),(0x2B,12),(0x37,9),(0x58,13)]}
CASES=[(c,p,N[c],out) for c in range(1,7) for p in P[c] for out,af in OUT[c]]
CSRS=[0x40016C00+i*16 for i in range(6)]
RO=0x50000004 # OUT=1 and unrelated reserved bits.
def mask(i):return 0x200DFF19 if i%2==0 else 0x2005FF19
def gpio(pin):return 0x48000000+(pin>>4)*0x400

class CompMachine(Machine):
    def __init__(self,cases=(),fault='',trigger=0x48000000,raw=None):
        self.cases=list(cases);self.check_next=False;self.checked=[];self.old_output=None
        self.real_wait=False;self.wait_start=0
        payload=[1,0x19]+([v for case in cases for v in case] if raw is None else list(raw))
        super().__init__(payload,fault,trigger)
        for i in range(6):self.put(0x1FFF190C+i*4,0x1FF if i==5 else 0xFFFF)
        self.put(0x48001400,3);self.put(0x48001000,(2<<6)|(2<<10));self.put(0x4800100C,0x80000000)
        for i,base in enumerate(CSRS):
            self.put(base,RO|mask(i));self.put(base+4,0xFA000081)
        if fault=='locked':self.put(CSRS[5],self.get(CSRS[5])|0x80000000)

    def on_read(self,u,access,a,n,v,data):
        if a==0x40000424 and self.fault=='settle_stuck':self.reads[a]+=1;return
        super().on_read(u,access,a,n,v,data)

    def on_write(self,u,access,a,n,v,data):
        super().on_write(u,access,a,n,v,data)
        for i,base in enumerate(CSRS):
            if a==base:
                old=self.get(a)
                self.pending[a]=old if old&0x80000000 else (v&mask(i))|(old&~mask(i))
                if self.fault=='csr_blocked' and i==0:self.pending[a]&=~1
            if a==base+4:
                self.pending[a]=(v&0xFFFF0001)|(self.get(a)&~0xFFFF0001)
                if self.fault=='filter_blocked':self.pending[a]|=1
        if a==RCC+0x8C and self.fault=='gate_blocked':self.pending[a]=v&~0x1000000
        if a==0x48000000 and self.fault=='input_mode_blocked':self.pending[a]=v&~(3<<30)
        if a==0x48000420 and self.fault=='af_blocked':self.pending[a]=0 # PB11 actually AFRH below.
        if a==0x48000424 and self.fault=='af_blocked':self.pending[a]=0
        if a==0x48000400 and self.fault=='output_mode_blocked' and (v>>22)&3==2:self.pending[a]=v|(3<<22)
        if a==0x48000408 and self.fault=='speed_blocked':self.pending[a]=v&~(3<<22)
        if a==0x20000000 and v>>24==0x19 and v&0xFFFF==0x3100:self.check_next=True

    def on_code(self,u,a,n,data):
        if self.real_wait and a==IMAGE.addr('ATE_PlatformReceiveByte'):
            for address,value in self.pending.items():self.put(address,value)
            self.pending.clear();self.instruction_count+=1;return
        super().on_code(u,a,n,data)
        if self.check_next:
            self.check_next=False;self.verify_case(self.cases[len(self.checked)]);self.checked.append(self.cases[len(self.checked)])
        if self.real_wait and self.instruction_count-self.wait_start>3000:self.pause('output_held')

    def verify_case(self,case):
        comp,p,n,out=case;af=dict(OUT[comp])[out];channel=P[comp].index(p)
        assert self.glob('SystemCoreClock')==8000000
        for i,base in enumerate(CSRS):
            expected=(channel<<8)|1 if i+1==comp else 0
            assert self.get(base)==RO|expected,(case,i,hex(self.get(base)))
            assert self.get(base+4)==0x80
        for pin in (p,n):
            assert self.get(gpio(pin))>>(2*(pin&15))&3==3
            assert self.get(gpio(pin)+12)>>(2*(pin&15))&3==0
        b=gpio(out);bit=out&15
        assert self.get(b)>>(bit*2)&3==2
        assert self.get(b+8)>>(bit*2)&3==3 and self.get(b+4)&(1<<bit)==0
        assert self.get(b+0x20+(4 if bit>=8 else 0))>>(4*(bit%8))&15==af
        if self.old_output is not None and self.old_output!=out:
            assert self.get(gpio(self.old_output))>>(2*(self.old_output&15))&3==3
        self.old_output=out
        assert self.get(0x48001400)&3==3 and self.get(0x4800140C)&3==0
        assert self.get(0x48001000)==(2<<6)|(2<<10) and self.get(0x4800100C)==0x80000000
        assert not hh(self) and not error(self)

def main():
    assert len(CASES)==78
    for case in CASES:
        m=CompMachine([case]);assert m.run(budget=500000)=='waiting_next'
        assert m.checked==[case] and m.get(0x20000000)==0x19003100|(case[0]<<16)
    chains=[CASES,CASES[::-1]]
    rng=random.Random(430)
    for i in range(3):
        seq=CASES.copy();rng.shuffle(seq);chains.append(seq)
    for cases in chains:
        m=CompMachine(cases);assert m.run(budget=3500000)=='waiting_next'
        assert m.checked==cases and m.received==2+4*len(cases)
    faults=[]
    for values,expected in [([0,0x35,0x0F,0x1B],1),([7,0x35,0x0F,0x1B],1),
        ([1,0x80,0x0F,0x1B],9),([1,0x35,0x10,0x1B],9),([1,0x35,0x0F,0x1C],9),
        ([1,0x35,0x0F,0x35],9),([1,0x35,0x0F,0x43],9),([1,0x35,0x0F,0x50],9),
        ([1,0x35,0x0F,0x59],9),([1,0x34,0x0F,0x1B],9)]:
        m=CompMachine(raw=values);assert m.run()=='return'
        assert error(m)==expected and not m.checked and not hh(m);faults.append(str(values))
    for fault,expected in [('locked',9),('gate_blocked',5),('csr_blocked',5),('filter_blocked',5),
        ('input_mode_blocked',5),('af_blocked',5),('output_mode_blocked',5),('speed_blocked',5),('settle_stuck',3)]:
        m=CompMachine([CASES[0]],fault=fault);assert m.run(budget=1800000)=='return',fault
        assert error(m)==expected and not m.checked and not hh(m),(fault,hex(m.get(0x20000000)))
        assert m.glob('output_active')==0;faults.append(fault)
    for port,pin in [(3,5),(0,15),(1,11)]:
        m=CompMachine([CASES[0]],trigger=0x48000000+port*0x400+pin);assert m.run()=='return'
        assert error(m)==9 and not m.checked;faults.append('trigger collision '+str((port,pin)))
    for port,bit in [(3,5),(0,15),(1,11)]:
        m=CompMachine([CASES[0]]);m.put(0x1FFF190C+4*port,0xFFFF&~(1<<bit));assert m.run()=='return'
        assert error(m)==9 and not m.checked;faults.append('FT excludes '+str((port,bit)))
    m=CompMachine(raw=[1,0x35,0x0F]);assert m.run()=='waiting_next' and not m.checked
    assert not any(a in CSRS for a,n,v in m.writes)
    m=CompMachine([CASES[0]],raw=list(CASES[0])+[2,0x34,0x10]);assert m.run()=='waiting_next'
    assert m.checked==[CASES[0]] and m.glob('output_active')==1
    m=CompMachine([CASES[0]],raw=list(CASES[0])+[2,0x34,0x10,0x1B]);assert m.run()=='return'
    assert error(m)==9 and m.glob('output_active')==0 and m.get(0x48000400)>>22&3==3
    # Real idle receive must preserve 19SS3100 and retain the hardware AF route.
    m=CompMachine([CASES[0]]);assert m.run()=='waiting_next'
    m.real_wait=True;m.wait_start=m.instruction_count
    assert m.run('ATE_PlatformReceiveByte')=='output_held';m.verify_case(CASES[0])
    assert m.get(0x20000000)==0x19013100
    result=dict(result='PASS',AXF_sha256=hashlib.sha256(IMAGE.data).hexdigest(),
      external_cases=78,continuous_chains=len(chains),configurations_checked=78+sum(map(len,chains)),
      faults_rejected=faults,partial_initial_no_hardware_change=True,partial_next_keeps_old_output=True,
      invalid_next_releases_old_output=True,real_idle_receiver_preserves_ready=True,
      SWD_NRST_preserved=True,CSR_reserved_RO_bits_preserved=True,no_HH=True,
      scope='Actual ARM common dispatch/COMP/receiver; register fault model only, no analog/100ns or silicon startup qualification')
    (ROOT/'Validation/comp_regression.json').write_text(json.dumps(result,ensure_ascii=False,indent=2),encoding='utf-8')
    print(json.dumps(result,ensure_ascii=False,indent=2))

if __name__=='__main__':main()
