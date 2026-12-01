"""Actual ARM HSI startup execution with synthetic capture/DMA/Stop events.
This validates software decisions, not the silicon Stop restart/synchronizer boundary.
"""
import hashlib,json
from test_arm_phase1 import Machine,ROOT,AXF,IMAGE,RCC,error,hh
from unicorn.arm_const import UC_ARM_REG_PC,UC_ARM_REG_R0

T2=0x40000000;T3=0x40000400;D=0x40020000

class HsiMachine(Machine):
    def __init__(self,tolerance=12,fault='',wake=0x24,reference=0x25,post=None,wrap=False):
        self.wfe_count=0;self.armed=False;self.slept=False;self.ref_reads=0
        self.pre_counter=65420 if wrap else 840
        self.last_sample=self.pre_counter;self.sleep_snapshot=None;self.sleep_writes=None
        self.lp_offset=65520*30 if wrap else 0;self.clock_stopped=False;self.pending_wake=False
        self.wake_pin=wake;self.ref_pin=reference;self.post=post
        self.wake_address=0x48000010+(wake>>4)*0x400;self.wake_mask=1<<(wake&15)
        self.ref_address=0x48000010+(reference>>4)*0x400;self.ref_mask=1<<(reference&15)
        super().__init__([1,15,tolerance],fault)
        for i in range(6):self.put(0x1FFF190C+4*i,0)
        for pin in [wake,reference]:
            a=0x1FFF190C+4*(pin>>4);self.put(a,self.get(a)|(1<<(pin&15)))
        self.put(0x40022020,0x200) # OPTR1 nRST_STOP=1; no option programming.
    def capture_reference(self,value):
        left=self.get(D+0x20)
        if not left or not self.get(D+0x1C)&1:return
        if (self.get(0x40010008)>>8)&127!=37:return
        assert self.get(D+0x24)==T3+0x38
        assert self.get(D+0x1C)&0xFCE0==0x5400 # 16-bit peripheral/memory, MINC, single P->M
        self.put(T3+0x38,value&65535)
        self.put(self.get(D+0x28)+(64-left)*2,value,2)
        self.put(D+0x20,left-1)
        self.put(T3+0x10,self.get(T3+0x10)&~4)
        self.last_sample=value&65535
        if left==1:self.put(D,self.get(D)|16);self.put(D+0x1C,self.get(D+0x1C)&~1)
    def on_read(self,u,access,a,n,v,data):
        if a==0x40007C1C:
            if self.fault=='low_counter_stuck':value=0
            elif self.fault=='low_counter_unstable':value=self.get(a)+1
            elif self.fault=='low_counter_fast':value=self.time//2
            else:value=(self.time+self.lp_offset)//30
            self.put(a,value&65535)
        if a==0x40007010 and self.fault=='restore_mr_fail' and self.slept:
            self.put(a,0)
        if a==T2+0x24:
            self.reads[a]+=1;self.time+=10;self.put(a,(self.get(a)+10)&65535);return
        if a in (self.wake_address,self.ref_address):
            value=0
            if self.slept and self.fault!='unrelated_wake':value|=self.wake_mask if a==self.wake_address else 0
            if a==self.ref_address and self.armed and self.wfe_count>=1 and not self.slept:
                self.ref_reads+=1
                if self.fault=='stuck_reference_high':level=True
                else:level=self.ref_reads in (2,3)
                if level:value|=self.ref_mask
            if self.fault=='wake_initial_high' and a==self.wake_address:value|=self.wake_mask
            if self.fault=='wake_early' and self.armed and self.ref_reads>=4 and a==self.wake_address:value|=self.wake_mask
            self.put(a,value)
        super().on_read(u,access,a,n,v,data)
    def on_write(self,u,access,a,n,v,data):
        super().on_write(u,access,a,n,v,data)
        if a==D+4:self.pending[D]=self.get(D)&~v
        if a==0x40010008 and self.fault=='wrong_dma_request':self.pending[a]=v^(1<<8)
        if a==T3+0x0C and v==0x400:
            if self.fault!='no_reference_pre':
                for i in range(5):self.capture_reference((self.pre_counter+(i+1)*80)&65535)
                if self.fault=='pre_overcapture':self.put(T3+0x10,self.get(T3+0x10)|1024)
        if a==T3+0x0C and v&0x600==0x600:
            self.armed=True
            self.capture_reference((self.pre_counter+80)&65535)
            self.capture_reference((self.pre_counter+160)&65535)
        if a==0x40010404 and v==self.wake_mask and self.armed and self.fault in ('pending_event','pending_event_long_active'):
            self.pending_wake=True
            boundary=(self.last_sample+40)&65535
            self.put(self.get(D+0x14),boundary,2);self.put(D+0x0C,0)
            self.put(D+8,self.get(D+8)&~1);self.put(D,self.get(D)|1)
    def on_code(self,u,a,n,data):
        super().on_code(u,a,n,data)
        if self.reason or self.uc.reg_read(UC_ARM_REG_PC)!=a:return
        if n==2 and self.get(a,2)==0xBF20:
            self.wfe_count+=1
            if self.wfe_count==2:
                self.sleep_snapshot={'PWR_CR1':hex(self.get(0x40007000)),'TIM3_PSC':self.get(T3+0x28),
                  'TIM3_DIER':hex(self.get(T3+0x0C)),'EXTI_EMR':hex(self.get(0x40010404)),
                  'DMA_map':hex(self.get(0x40010008)&0xFFFF),'before_count':64-self.get(D+0x20),
                  'SystemCoreClock':self.glob('SystemCoreClock'),'SCB_SCR':hex(self.get(0xE000ED10))}
                self.sleep_writes=len(self.writes)
                self.slept=True
                if self.fault=='no_wake_stimulus':self.pause('awaiting_ATE_wake');return
                if not self.pending_wake and self.fault!='low_counter_stops_in_stop':
                    self.lp_offset+=1000;self.clock_stopped=True
                if self.fault=='pending_event_long_active':
                    self.time+=1000;self.put(T2+0x24,(self.get(T2+0x24)+1000)&65535)
                boundary=(self.last_sample+40)&65535
                if self.fault=='boundary_near_pre':boundary=(self.last_sample+3)&65535
                if self.fault!='no_wake_capture' and not self.pending_wake:
                    assert self.get(0x40010008)&127==36
                    assert self.get(D+0x10)==T3+0x34 and self.get(D+8)&0xFCE0==0x5000
                    self.put(T3+0x34,boundary)
                    self.put(self.get(D+0x14),boundary,2);self.put(D+0x0C,0)
                    self.put(D+8,self.get(D+8)&~1);self.put(D,self.get(D)|1)
                if self.fault not in ('no_reference_post','unrelated_wake'):
                    intervals=self.post if self.post is not None else [80]*8
                    phase=0 if self.fault=='boundary_equal' else (int(self.fault.split('_')[-1]) if self.fault.startswith('phase_') else 40)
                    at=(boundary+phase)&65535
                    self.capture_reference(at)
                    for distance in intervals:
                        at=(at+distance)&65535;self.capture_reference(at)
                if self.fault=='dma_error':self.put(D,self.get(D)|128)
                if self.fault=='post_overcapture':self.put(T3+0x10,self.get(T3+0x10)|1024)
                if self.fault=='second_wake_capture':self.put(T3+0x10,self.get(T3+0x10)|2)
                if self.fault=='reference_buffer_full':self.put(D+0x20,0)
            u.reg_write(UC_ARM_REG_PC,(a+2)|1)

def window(values,before,wake,tolerance=12):
    m=Machine();address=0x20002000
    for i,v in enumerate(values):m.put(address+i*2,v,2)
    m.put(0x20007F00,tolerance)
    assert m.run('ATE430_HsiStartupWindow',[address,len(values),before,wake])=='return'
    return m.uc.reg_read(UC_ARM_REG_R0)

def test():
    reports=[];snapshots=[]
    for tolerance in (12,16,20):
        for wrap in (False,True):
            m=HsiMachine(tolerance,wrap=wrap);assert m.run()=='return'
            assert not error(m) and hh(m),(tolerance,wrap,hex(m.get(0x20000000)),m.sleep_snapshot)
            assert m.get(0x20000000)==0x0F033200
            s=m.sleep_snapshot;assert s['SystemCoreClock']==8000000 and s['TIM3_PSC']==0
            assert int(s['PWR_CR1'],16)&0x10013==0x10 and int(s['SCB_SCR'],16)&4
            assert int(s['DMA_map'],16)==0x2524 and int(s['EXTI_EMR'],16)==m.wake_mask
            assert int(s['TIM3_DIER'],16)==0x600 and s['before_count']>0
            assert m.get(D+8)&1==0 and m.get(D+0x1C)&1==0
            assert m.reads[T3+0x34]==0 and m.reads[T3+0x38]==0
            assert m.clock_stopped and m.get(0x40007C08)==0
            # No TIM reset/reprogramming or SR clearing between wake and capture stop.
            for address,n,value in m.writes[m.sleep_writes:]:
                if address==T3+0x0C and value==0:break
                assert address not in (T3,T3+0x10,T3+0x14,T3+0x24,T3+0x28,T3+0x2C)
            snapshots.append(s)
    for wake,ref in [(0x01,0x35),(0x16,0x38),(0x34,0x25),(0x37,0x35),(0x46,0x38)]:
        m=HsiMachine(wake=wake,reference=ref);m.run();assert not error(m) and hh(m),(wake,ref,hex(m.get(0x20000000)))
    for base,group,flag in [(0x1FFF190C,2,0),(0x1FFF190C,1,0xDE)]:
        m=HsiMachine();m.params[0]=group;m.put(0x1FFF1908,flag)
        for i in range(6):m.put(base+4*i,0x30 if i==2 else 0)
        m.run();assert not error(m) and hh(m)
    for flag in (0,0xDE):
        m=HsiMachine();m.put(0x1FFF1908,flag)
        for i,mask in enumerate((0,0xC000,0xFFFF,0x3BF,0,0)):
            m.put(0x1FFF190C+4*i,mask)
        for address in (0x1FFF1924,0x1FFF1928,0x1FFF192C):m.put(address,0xFFFFFFFF)
        m.run();assert not error(m) and hh(m) and m.slept
        assert int(m.sleep_snapshot['DMA_map'],16)==0x2524
    reports.append('V01_07 single full27ADC-pad FT table also runsHSI case PC4/PC5; extra ADC/candidate pads ignored; unused FT tail poison has no effect PASS')
    reports.append('Actual FT group roles/dispatch: three tolerance choices, supported TIM3 AF pairs, HSI8 MR run -> LPR Stop1, prearmed dual DMA, 16-bit wrap and complete -> HH PASS')
    for cycle in range(3):
        distances=[80]*10;distances[cycle]=100
        m=HsiMachine(post=distances);m.run();assert error(m)==5 and not hh(m)
        assert m.get(0x20000000)==(0x0F000000|((cycle+1)<<16)|0x2305)
    for tolerance in (12,16,20):
        for distance in (80-tolerance,80+tolerance):
            values=[1000,1080,1080+distance,1080+2*distance,1080+3*distance,1080+3*distance+80]
            assert window(values,1,1040,tolerance)==1
        for distance in (79-tolerance,81+tolerance):
            assert window([1000,1080,1080+distance,1240+distance,1320+distance,1400+distance],1,1040,tolerance)==2
    assert window([1000,1080,1160,1240],1,1040)==0 # insufficient first four + commit fence
    assert window([1000,1080,1160,1240,1320,1400],1,1080)==3
    assert window([1000,1080,1160,1240,1320,1400],1,1003)==1
    assert window([1000,1080,1080,1240,1320,1400],1,1040)==3
    assert window([1000,1080,1070,1240,1320,1400],1,1040)==3
    assert window([1000,1080,1160,1240,1320,1320,1300],1,1040)==1 # do not judge a fourth period
    reports.append('Actual first-window evaluator: inclusive +/-15/20/25% boundaries; bad cycle1/2/3 cannot be rescued by later good cycles; incomplete/tied/reversed/duplicate samples rejected PASS')
    for fault,expected in [('no_reference_pre',4),('pre_overcapture',7),('wake_initial_high',6),
       ('wake_early',11),('wrong_dma_request',4),('stuck_reference_high',4),('unrelated_wake',6),('no_wake_capture',4),
       ('no_reference_post',4),('boundary_equal',8),('dma_error',7),
       ('post_overcapture',7),('second_wake_capture',7),('reference_buffer_full',8),('restore_mr_fail',3),
       ('pending_event',11),('pending_event_long_active',11),('low_counter_stuck',3),
       ('low_counter_unstable',3),('low_counter_fast',3),('low_counter_stops_in_stop',11),('no_lsi',3)]:
        m=HsiMachine(fault=fault);assert m.run()=='return' and error(m)==expected and not hh(m),(fault,hex(m.get(0x20000000)),m.reason)
    for invalid in (0,1,11,13,255):
        m=HsiMachine(invalid);m.run();assert error(m)==1 and not hh(m) and not m.slept
    m=HsiMachine();m.put(0x40022020,0);m.run();assert error(m)==9 and not hh(m) and not m.slept
    m=HsiMachine();m.put(0x1FFF1904,0x48000804);m.run();assert error(m) and not hh(m) and not m.slept
    for wake,ref in [(0x08,0x25),(0x24,0x34),(0x25,0x35)]:
        m=HsiMachine(wake=wake,reference=ref);m.run();assert error(m)==9 and not hh(m) and not m.slept
    m=HsiMachine(fault='no_wake_stimulus');assert m.run()=='awaiting_ATE_wake' and not hh(m)
    for phase in range(1,80):
        m=HsiMachine(fault=f'phase_{phase}');assert m.run()=='return' and not error(m) and hh(m),(phase,hex(m.get(0x20000000)))
    m=HsiMachine(fault='boundary_near_pre');m.run();assert not error(m) and hh(m)
    for low,active,expected in [(8,15,1),(32,15,1),(0,10,0),(32,1000,0),(8,16,0),(40000,10,1)]:
        m=Machine();m.run('ATE430_HsiStartupStopped',[low,active])
        assert m.uc.reg_read(UC_ARM_REG_R0)==expected
    reports.append('V01_04: pre-WFE pending event (including long awake delay) cannot HH; low-clock witness faults rejected; phases1..79 pass, exact same-tick remains coverage error; no CPU CCR reads PASS')
    reports.append('Actual failure paths: missing reference/wake stamp, early/wrong wake, DMA/overcapture/full buffer, ambiguous boundary, invalid FT roles/tolerance/options; no stimulus remains asleep with no HH PASS')
    return {'result':'PASS','AXF_sha256':hashlib.sha256(IMAGE.data).hexdigest(),'reports':reports,'sleep_snapshots':snapshots,
      'scope':'Actual linked ARM code. Synthetic GPIO/Stop resume/TIM/DMA events. Not cycle-accurate silicon/Flash restart/input synchronizer proof.',
      'hardware_gate':'ATE must validate paired timestamp behavior on Stop1 restart and confirm first reference edge coverage/power transition; no hardware verification yet.'}

if __name__=='__main__':
    result=test();(ROOT/'Validation/hsi_startup_regression.json').write_text(json.dumps(result,ensure_ascii=False,indent=2),encoding='utf-8')
    print('\n'.join(result['reports']))
