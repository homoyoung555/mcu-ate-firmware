"""Actual PLL output dispatcher and blocking receiver/ISR; synthetic READY and timing."""
import hashlib,json
from test_arm_phase1 import Machine,IMAGE,ROOT,RCC,error,hh
from unicorn.arm_const import UC_ARM_REG_R0

T2=0x40000000
RX=IMAGE.addr('g_ate_receiver')

def cfg(source=5,mhz=8,mul=3,pin=8):return [source,mhz,mul,pin,7,0,0,0]

class ReceiverMachine(Machine):
    def __init__(self,request,phase='',byte=0xA5,trigger=0x48000000):
        self.real=False;self.phase=phase;self.polls=0;self.dropped=False
        self.byte=byte;self.bits=[1,0,1,0]+[(byte>>i)&1 for i in range(7,-1,-1)]
        self.bit_index=0;self.next_tick=0;self.tail_reads=0;self.saw_rejected=False
        super().__init__([1,0x18]+request,trigger=trigger)

    def schedule_events(self):
        super().schedule_events()
        if not self.real or self.in_irq:return
        state=self.get(RX,1)
        if state==6:self.saw_rejected=True
        if self.get(T2)&1 and self.get(T2+12)&1 and self.bit_index<len(self.bits):
            if self.instruction_count>=self.next_tick:
                level=self.bits[self.bit_index]
                if self.phase=='rejected' and self.bit_index==1:level=1
                self.put(self.trigger_address,self.trigger_mask if level else 0)
                self.put(T2+16,1);self.bit_index+=1;self.next_tick=self.instruction_count+45
                self.irq='TIM2_IRQHandler';self.pause('interrupt')

    def on_code(self,u,a,n,data):
        if self.real and a==IMAGE.addr('ATE_PlatformReceiveByte'):
            # Keep real receive loops and TIM2 ISR, bypass only the parent byte-queue fixture.
            for address,value in self.pending.items():self.put(address,value)
            self.pending.clear();self.instruction_count+=1
            return
        super().on_code(u,a,n,data)
        if self.real and self.in_irq:
            self.next_tick=self.instruction_count+160 # Main-loop progress between synthetic IRQs.
        if self.real and self.phase=='healthy_idle' and self.polls>=40:
            self.pause('healthy_output_hold')

    def on_read(self,u,access,a,n,v,data):
        super().on_read(u,access,a,n,v,data)
        if not self.real:return
        if a==T2+16 and not self.get(T2+12)&1 and self.get(T2)&1:
            self.tail_reads+=1
            if self.tail_reads>=2 and self.phase!='tail':self.put(a,1)
        if a==self.trigger_address and self.get(RX,1)==5 and not self.get(T2)&1:
            if self.phase not in ('wait_low',):self.put(a,0)
        if a!=RCC or not self.glob('pll_monitor_active'):return
        self.polls+=1
        state=self.get(RX,1);running=bool(self.get(T2)&1);dier=bool(self.get(T2+12)&1)
        drop=(self.phase in ('idle','pll_off') and self.polls>=10 or
              self.phase=='sampling' and running and dier and self.bit_index>=3 or
              self.phase=='tail' and running and not dier and state==5 or
              self.phase=='wait_low' and not running and state==5 or
              self.phase=='rejected' and self.saw_rejected)
        if drop and not self.dropped:
            self.dropped=True
            self.put(RCC,self.get(RCC)&~(0x1000000 if self.phase=='pll_off' else 0x2000000))

def output_failed(m,pin,source):
    assert m.glob('pll_monitor_failed')==1 and m.glob('pll_monitor_active')==0
    assert m.get(0x20000000)==(0x18002302|(source<<16)),hex(m.get(0x20000000))
    assert m.get(RCC+0x14)&0x0F0F0000==0
    base=0x48000000+(pin>>4)*0x400;bit=pin&15
    assert m.get(base)&(3<<(bit*2))==1<<(bit*2)
    assert any(a==base+24 and v==1<<(bit+16) for a,n,v in m.writes)
    assert not hh(m)

def main():
    positive=[];negative=[]
    five=[(5,4,10),(5,8,3),(5,16,12),(6,15,2),(6,12,16)]
    for source,mhz,mul in five:
        m=ReceiverMachine(cfg(source,mhz,mul),phase='healthy_idle')
        assert m.run()=='waiting_next' and len(m.ready)==1
        m.real=True;m.put(m.trigger_address,0)
        assert m.run('ATE_PlatformReceiveByte')=='healthy_output_hold'
        assert m.polls>=40 and not error(m) and m.glob('pll_monitor_active')==1
        assert m.get(0x20000000)==(0x18003100|(source<<16))
        assert m.glob('SystemCoreClock') in (8000000,16000000) and not hh(m)
        positive.append(f'PLL {source}/{mhz}x{mul}: real idle receive keeps monitoring and MCO')

    for phase in ('idle','sampling','tail','wait_low','rejected','pll_off'):
        for source,pin in ((5,8),(6,0x10)):
            m=ReceiverMachine(cfg(source,8 if source==5 else 12,3 if source==5 else 16,pin),phase=phase)
            assert m.run()=='waiting_next'
            m.real=True;m.put(m.trigger_address,0 if phase in ('idle','pll_off') else m.trigger_mask)
            assert m.run('ATE_PlatformReceiveByte',budget=800000)=='return',phase
            assert m.dropped,phase
            output_failed(m,pin,source)
            assert m.get(T2)&1==0 and m.get(T2+12)==0
            # Even a restored READY cannot clear the sticky failure or restart MCO.
            m.put(RCC,m.get(RCC)|0x3000000)
            m.run('ATE430_ClockMonitorPoll');assert m.uc.reg_read(UC_ARM_REG_R0)==0
            before=m.get(0x20000000)
            assert m.run('ATE430_ClockCheck')=='return'
            assert m.get(0x20000000)==before
            output_failed(m,pin,source)
            negative.append(f'{phase},source{source},pin{pin:02X}: sticky failure; relock cannot recover')

    # Real TIM2 ISR parses the original header/MSB sequence while monitoring is active.
    for byte in (0,0xA5,0xFF):
        m=ReceiverMachine(cfg(),byte=byte)
        assert m.run()=='waiting_next'
        m.real=True;m.put(m.trigger_address,m.trigger_mask)
        assert m.run('ATE_PlatformReceiveByte')=='return'
        assert m.uc.reg_read(UC_ARM_REG_R0)==byte and m.bit_index==12
        assert m.polls>12 and not error(m) and m.glob('pll_monitor_active')==1
        positive.append(f'Actual TIM2_IRQHandler receives {byte:02X} while monitoring PLL')

    for nxt in (cfg(5,16,12),cfg(6,12,16),[1,16,0,8,7,0,0,0]):
        m=Machine([1,0x18]+cfg()+nxt)
        assert m.run()=='waiting_next' and len(m.ready)==2 and not error(m)
        assert m.glob('pll_monitor_active')==(1 if nxt[0] in (5,6) else 0)
        positive.append(f'Clean complete next frame source{nxt[0]} disarms before deliberate PLL reconfiguration')
    # An inactive monitor never interprets an off PLL as a failure in other tests.
    m=Machine();m.put(RCC,0x500);m.run('ATE430_ClockMonitorPoll')
    assert m.uc.reg_read(UC_ARM_REG_R0)==1 and not error(m)
    result=dict(result='PASS',AXF_sha256=hashlib.sha256(IMAGE.data).hexdigest(),
       positive=positive,faults_rejected=negative,wire_format='unchanged G18 + eight fields',
       actual_blocking_receiver_and_TIM2_ISR=True,
       boundary='Synthetic register levels, GPIO and interrupt timing. No claim about minimum lost-lock pulse width or silicon timing.',
       monitor_window='After PLL output configured, through waiting/receiving full next frame; disarm before deliberate reconfiguration')
    (ROOT/'Validation/pll_monitor_regression.json').write_text(json.dumps(result,ensure_ascii=False,indent=2),encoding='utf-8')
    print(json.dumps(result,ensure_ascii=False,indent=2))

if __name__=='__main__':main()
