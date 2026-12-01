"""Exercise linked POWER frames and observe the real MMIO order; not a current/PLL model."""
import hashlib,json
from test_arm_phase1 import Machine,IMAGE,ROOT,error,hh,RCC
from unicorn.arm_const import UC_ARM_REG_R0,UC_ARM_REG_R3,UC_ARM_REG_PRIMASK,UC_ARM_REG_PC

PWR=0x40007000
FLASH=0x40022000

class PowerMachine(Machine):
    def __init__(self,params=(),fault='',trigger=0x48000000,wake=False):
        self.in_helper=False
        self.nops=0
        self.sleeps=[]
        self.wfes=0
        self.wake=wake
        self.mr_wait=0
        self.pll_wait=0
        self.sw_wait=0
        self.latency_read=False
        self.latency_value=None
        self.switches=[]
        self.expected=None
        self.shortened_waits=0
        payload = list(params)
        # Older fixture call sites request OFF explicitly in the new six-byte frame.
        if len(payload)==5 and payload[1]==0x0D and 1<=payload[4]<=5:payload.append(0)
        super().__init__(payload,fault,trigger)
        self.put(0x40002804,0x28) # RTC CRL RSF/RTOFF, no stale alarm.
        self.put(FLASH+0x20,0x7300) # NRST_STOP/STDBY bits9/8; software IWDG loaded.
        if fault=='bad_hsi16_trim':self.put(0x1FFF1A84,0xFFFFFFFF)

    def on_read(self,u,access,a,n,v,data):
        super().on_read(u,access,a,n,v,data)
        if a==PWR+0x10 and self.mr_wait:
            self.mr_wait-=1
            if not self.mr_wait:self.put(a,self.get(a)|0x800000)
        if a==RCC and self.pll_wait:
            self.pll_wait-=1
            if not self.pll_wait:self.put(a,self.get(a)|0x2000000)
        if a==RCC+0x14 and self.sw_wait:
            self.sw_wait-=1
            if not self.sw_wait:self.put(a,(self.get(a)&~0x30)|0x20)
        if a==FLASH and self.in_helper and self.get(a)==self.latency_value:
            self.latency_read=True

    def on_write(self,u,access,a,n,v,data):
        super().on_write(u,access,a,n,v,data)
        if not self.in_helper:return
        if a==PWR:
            self.put(PWR+0x10,self.get(PWR+0x10)&~0x800000)
            self.mr_wait=0 if self.fault=='no_mr_ready' else 3
        if a==FLASH:
            assert v&~15==0, 'Reserved ACR bits written'
            if self.expected is not None and v==self.expected[1]:
                self.latency_value=v
                self.latency_read=False
                if self.fault=='latency_rejected':self.pending[a]=0
            if self.get(RCC+0x14)&0x30==0x20:
                assert v>=self.expected[1], 'Latency decreased while PLL drives CPU'
        if a==RCC and not v&0x1000000 and self.fault=='pll_wont_stop':
            self.pending[a]=v|0x2000000
        if a==RCC and v&0x1000000:
            assert self.latency_read and self.get(FLASH)==self.expected[1]
            assert self.get(PWR+0x10)&0x800000
            assert bool(self.get(PWR)&0x10000)==self.expected[2]
            self.pending[a]&=~0x2000000
            self.pll_wait=0 if self.fault=='no_pll' else 3
        if a==RCC+0x14 and v&3==2:
            assert self.get(RCC)&0x2000000, 'Switched before PLL lock'
            assert self.latency_read and self.get(FLASH)==self.expected[1]
            self.switches.append((self.instruction_count,v))
            self.pending[a]=(v&~0x30)|(self.get(a)&0x30)
            self.sw_wait=0 if self.fault=='no_sws' else 3

    def on_code(self,u,a,n,data):
        super().on_code(u,a,n,data)
        if self.reason:return
        if a==IMAGE.addr('ATE430_PowerRunClock'):
            boost=u.reg_read(UC_ARM_REG_R0)
            if boost<=1:self.expected=(256 if boost else 192,9 if boost else 7,bool(boost))
            self.in_helper=True
        if a==IMAGE.addr('ATE430_WaitRegister') and self.fault in ('no_mr_ready','no_pll','no_sws','pll_wont_stop'):
            # Run the real timeout branch with an eight-read bound. No time claim.
            u.reg_write(UC_ARM_REG_R3,8)
            self.shortened_waits+=1
        start,size=IMAGE.symbols['ATE430_Cp1PowerRun']
        if not (start&~1)<=a<(start&~1)+size:return
        op=bytes(u.mem_read(a,2))
        if op==b'\x00\xbf':
            self.nops+=1
            if self.nops==32:self.pause('run_current_hold')
        if op==b'\x20\xbf':
            self.wfes+=1
            if self.wake and self.wfes==2:
                self.put(0x48000810,2) # ATE GPIO stimulus PC1 rises and stays high.
            u.reg_write(UC_ARM_REG_PC,(a+2)|1) # Synthetic event register/wake, no CPU sleep emulation.
        if op==b'\x40\xbf':
            u.reg_write(UC_ARM_REG_PC,(a+2)|1)
        if op==b'\x30\xbf':
            self.sleeps.append({'clock':self.glob('SystemCoreClock'),'PWR':self.get(PWR),
                                'SCR':self.get(0xE000ED10),'ACR':self.get(FLASH)})
            self.pause('sleep_current_hold')

def assert_clock(m,mhz,latency,boost,mul):
    assert m.glob('SystemCoreClock')==mhz*1000000
    assert m.get(RCC+8)&0x30000==0x10000 # calibrated HSI16 input
    assert m.get(RCC)&0x3001800==0x3000000 # PLL on/ready, HSIDIV1
    assert m.get(RCC+0x24)&0x3003D==(mul-2)<<2
    assert m.get(RCC+0x14)&0x7F33==0x5022 # HCLK/1, PCLK1/4, SW/SWS PLL
    assert m.get(RCC+0x18)&0x7700==0x5500 # PCLK2/4 and PCLK3/4
    assert m.get(FLASH)==latency
    assert bool(m.get(PWR)&0x10000)==boost
    assert m.get(PWR)&1==0 # MR active, not LPR

def main():
    reports=[]
    for group in (1,2):
        for trigger in (0x48000000,0x48000C0A):
            for voltage,mhz,latency,mul in ((1,192,7,12),(2,256,9,16)):
                m=PowerMachine([group,0x0D,1,voltage,5],trigger=trigger)
                assert m.run(budget=200000)=='run_current_hold',(m.reason,hex(m.get(0x20000000)))
                assert_clock(m,mhz,latency,voltage==2,mul)
                assert not error(m) and not hh(m) and m.received==6
                assert len(m.switches)==1 and m.latency_read
                assert m.get(RCC+0x80)&12==0 # TIM2/3 clocks remain gated.
                assert m.get(0xE000E010)==0
                assert m.uc.reg_read(UC_ARM_REG_PRIMASK)==1
                assert m.get(0x20006008)==0 # ADC result stays invalid for POWER.
                # PE3/PE5 remain accessible instead of being forced HH for current measurement.
                assert m.get(0x48001000)&((3<<6)|(3<<10))==0
    reports.append('8 real group01/02 POWER frames with FT PA0/PD10 triggers: Normal192MHz latency7; Boost256MHz latency9; delayed MR/PLL/SWS readiness; noHH; held NOP; timers gated')

    for voltage in (1,2):
        m=PowerMachine([1,0x0D,2,voltage,5])
        assert m.run(budget=200000)=='run_current_hold'
        assert m.glob('SystemCoreClock')==1000000 and m.get(RCC)&0x1800==0x1800
        assert m.get(PWR)&1 and m.get(FLASH)==0 and not m.switches
        assert not error(m) and not hh(m)
    for regulator in (1,2):
        for voltage in (1,2):
            for selector in (1,2,3,4):
                m=PowerMachine([1,0x0D,regulator,voltage,selector])
                assert m.run(budget=200000)=='sleep_current_hold'
                assert not m.switches and not error(m) and not hh(m)
                assert m.sleeps[0]['clock']==(8000000 if regulator==1 else 1000000)
                assert bool(m.sleeps[0]['SCR']&4)==(selector!=1)
                assert bool(m.get(PWR+8)&0x10000)==(selector==4) # CR3 RRS
    reports.append('LPR RUN remains1MHz; 16 original Sleep/Stop/Standby/RRS frames retain HSI8 or1MHz and never enable the new high-speed PLL path')

    for frame in ([1,0x0D,0,1,5],[1,0x0D,3,1,5],[1,0x0D,1,0,5],[1,0x0D,1,3,5],[1,0x0D,1,1,6]):
        m=PowerMachine(frame);assert m.run()=='return'
        assert error(m) in (1,11) and not hh(m) and not m.switches and not m.nops
    for fault,ee in (('bad_hsi16_trim',5),('no_mr_ready',3),('latency_rejected',5),
                     ('pll_wont_stop',2),('no_pll',2),('no_sws',2)):
        m=PowerMachine([1,0x0D,1,2,5],fault)
        assert m.run(budget=300000)=='return',(fault,m.reason,hex(m.get(0x20000000)))
        assert error(m)==ee and not hh(m) and not m.nops,(fault,hex(m.get(0x20000000)))
        if fault!='no_sws':assert not m.switches
    reports.append('11 invalid-frame/HSI16-trim/MR-ready/ACR-readback/PLL-stop/PLL-lock/SWS faults: explicit error and never reach RUN-current hold; timeout fixtures shorten actual loop to8 reads')

    # The refactored shared clock body must keep Flash/RWW points unchanged.
    for mhz,boost,hsi,mul,lat in ((144,0,48,3,5),(160,0,16,10,6),(192,1,16,12,7)):
        m=PowerMachine();m.in_helper=True;m.expected=(mhz,lat,bool(boost))
        assert m.run('ATE430_Cp1Clock',[mhz,boost])=='return'
        assert m.uc.reg_read(UC_ARM_REG_R0)==1 and m.glob('SystemCoreClock')==mhz*1000000
        assert m.get(RCC+8)&0x30000==(3 if hsi==48 else 1)<<16
        assert m.get(RCC+0x24)&0x3003D==(mul-2)<<2 and m.get(FLASH)==lat
    for mhz,boost in ((192,0),(256,1),(144,1),(160,1)):
        m=PowerMachine();assert m.run('ATE430_Cp1Clock',[mhz,boost])=='return'
        assert error(m)==1 and not m.switches
    m=PowerMachine();m.put(RCC+0x14,0x22)
    assert m.run('ATE430_PowerRunClock',[1])=='return' and error(m)==6
    assert not any(a==FLASH for a,n,v in m.writes), 'Unsafe public SetClock entered from PLL'
    reports.append('Existing Flash/RWW144/160/192MHz latency5/6/7 unchanged; POWER frequencies not admitted as Flash cases; already-PLL entry rejected before any ACR write')

    m=PowerMachine([1,0x0D,2,1,0x80,2,1,0x21],wake=True)
    m.put(0x1FFF190C,2);m.put(0x1FFF1910,0);m.put(0x1FFF1914,2)
    assert m.run(budget=200000)=='return',(m.reason,hex(m.get(0x20000000)))
    assert not error(m) and hh(m) and not m.switches and m.glob('SystemCoreClock')==8000000
    reports.append('Inherited Stop1 PC1 GPIO wake real frame: HSI1MHz sleep, stimulus high, MR/HSI8 restored, final SWD-route HH; no new POWER PLL call')
    result={'result':'PASS','AXF_sha256':hashlib.sha256(IMAGE.data).hexdigest(),'reports':reports,
            'scope':'Actual linked ARM, synthetic ATE byte transport and MMIO. No silicon PLL lock/current/waveform or analog validation. Fault timeout bound8 reads, not timing verification.'}
    (ROOT/'Validation/power_run_regression.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    print('\n'.join(reports))

if __name__=='__main__':main()
