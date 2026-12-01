"""Execute linked ARM functions with modeled registers/events; not a silicon/timing proof."""
from pathlib import Path
import hashlib,json,struct,sys
from collections import Counter
sys.path.insert(0,'D:/Codex/KEIL/_codex_build/cp1_430_20261026/_emulator_deps')
from unicorn import Uc,UC_ARCH_ARM,UC_MODE_THUMB,UC_MODE_MCLASS,UC_HOOK_CODE,UC_HOOK_MEM_READ,UC_HOOK_MEM_WRITE
from unicorn.arm_const import *

ROOT=Path(__file__).resolve().parents[1]
AXF=ROOT/'Firmware/ATE_430_CP3_FT/Output/PCD102_CP3_FT_V01_14_DAC_RM.axf'
STOP=0x0801FF00
RCC=0x40021000;EXTI=0x40010400;LP=0x40007C00;TIM=0x40000400

class Image:
    def __init__(self,path):
        self.data=path.read_bytes();h=struct.unpack_from('<16sHHIIIIIHHHHHH',self.data)
        self.sections=[struct.unpack_from('<10I',self.data,h[6]+i*h[11]) for i in range(h[12])]
        self.symbols={};self.loads=[]
        for s in self.sections:
            if s[1]!=2:continue
            st=self.sections[s[6]];strings=self.data[st[4]:st[4]+st[5]]
            for pos in range(s[4],s[4]+s[5],s[9]):
                n,v,size,info,other,index=struct.unpack_from('<IIIBBH',self.data,pos)
                if n:self.symbols[strings[n:strings.index(b'\0',n)].decode()]=(v,size)
        for i in range(h[10]):
            p=struct.unpack_from('<8I',self.data,h[5]+i*h[9])
            if p[0]==1:self.loads.append((p[2],p[3],self.data[p[1]:p[1]+p[4]]))
    def addr(self,name):return self.symbols[name][0]&~1

IMAGE=Image(AXF)

class Machine:
    def __init__(self,params=(),fault='',trigger=0x48000C0A):
        self.uc=Uc(UC_ARCH_ARM,UC_MODE_THUMB|UC_MODE_MCLASS);self.uc.ctl_set_cpu_model(UC_CPU_ARM_CORTEX_M33)
        for a,n in [(0x08000000,0x40000),(0x20000000,0x8000),(0x20010000,0x4000),
                    (0x40000000,0x30000),(0x48000000,0x20000),(0x1FFF1000,0x1000),(0xE000E000,0x2000),(0xE0044000,0x1000)]:self.uc.mem_map(a,n)
        for va,pa,data in IMAGE.loads:
            if data:
                self.uc.mem_write(va,data)
                if pa!=va:self.uc.mem_write(pa,data)
        # Function-level entry follows the C runtime's initialized RW/zero ZI state.
        for section in IMAGE.sections:
            if section[1]==1 and section[2]&2 and 0x20000000<=section[3]<0x20014000:
                self.uc.mem_write(section[3],IMAGE.data[section[4]:section[4]+section[5]])
        self.params=list(params);self.received=0;self.fault=fault;self.pending={};self.reason=None
        self.time=0;self.lp_start=None;self.lp_arr_pending=0;self.in_irq=False;self.irq=None
        self.edge_next=1000;self.edges_sent=0;self.ready=[];self.instruction_count=0;self.last_pc=None;self.repeated=0
        self.writes=[];self.reads=Counter()
        self.rx_boundaries=[]
        self.trigger_address=(trigger&~15)+0x10;self.trigger_mask=1<<(trigger&15)
        self.restore_started=None;self.restore_done=False;self.restore_reads=0;self.pending_pause=None
        self.put(0x1FFF1900,0x31455441);self.put(0x1FFF1904,trigger);self.put(0x1FFF1908,0)
        self.put(0x1FFF190C,0x100);self.put(0x40007010,0x800000)
        for a in [0x1FFF1A80,0x1FFF1A84,0x1FFF1A8C,0x1FFF1A90]:self.put(a,0x1234)
        self.put(RCC,0x500);self.put(IMAGE.addr('SystemCoreClock'),8000000)
        self.put(IMAGE.addr('g_ate430_diag_word'),0x100)
        self.uc.reg_write(UC_ARM_REG_SP,0x20007F00);self.uc.reg_write(UC_ARM_REG_XPSR,0x01000000)
        self.uc.hook_add(UC_HOOK_MEM_READ,self.on_read);self.uc.hook_add(UC_HOOK_MEM_WRITE,self.on_write);self.uc.hook_add(UC_HOOK_CODE,self.on_code)
    def get(self,a,n=4):return int.from_bytes(self.uc.mem_read(a,n),'little')
    def put(self,a,v,n=4):self.uc.mem_write(a,(v&((1<<(8*n))-1)).to_bytes(n,'little'))
    def glob(self,name):
        a,n=IMAGE.symbols[name];return self.get(a,n)
    def setglob(self,name,v):
        a,n=IMAGE.symbols[name];self.put(a,v,n)
    def pause(self,reason):
        self.reason=reason
        if reason=='interrupt':self.interrupted_context=self.uc.context_save()
        self.uc.reg_write(UC_ARM_REG_PC,STOP|1)
        self.uc.emu_stop()
    def on_read(self,u,access,a,n,v,data):
        self.reads[a]+=1
        if a==TIM+0x24:
            self.time+=10;self.put(a,(self.get(a)+10)&65535)
        if a==LP and self.lp_arr_pending:
            self.lp_arr_pending-=1
            if not self.lp_arr_pending and self.fault!='no_arrok':self.put(LP,self.get(LP)|16)
        if a==self.trigger_address and self.ready and 7<=((int(self.ready[-1]['diag'],16)>>16)&255)<=9:
            if not self.restore_done:
                if self.received==len(self.params):
                    self.restore_reads+=1
                    if self.restore_reads>16:self.pending_pause='waiting_restore'
                else:
                    if self.restore_started is None:self.restore_started=self.time
                    width=100 if self.fault=='short_handshake' else 5000
                    high=self.time-self.restore_started<width
                    self.put(a,self.trigger_mask if high else 0)
                    if not high:self.restore_done=True
    def on_write(self,u,access,a,n,v,data):
        self.writes.append((a,n,v))
        if a==RCC:
            value=v
            for on,ready,label in [(0x100,0x400,'hsi'),(0x10000,0x20000,'hse'),(0x1000000,0x2000000,'pll')]:
                value=(value|ready) if v&on and self.fault!='no_'+label else (value&~ready)
            self.pending[a]=value
        elif a==RCC+0x14:self.pending[a]=(v&~0x30)|((v&3)<<4)
        elif a==RCC+0xB0:
            val=v
            for on,ready,label in [(0x4000000,0x8000000,'lsi'),(1,2,'lse')]:
                val=(val|ready) if v&on and self.fault!='no_'+label else (val&~ready)
            self.pending[a]=val
        elif a==EXTI+0x14:self.pending[a]=self.get(a)&~v
        elif a==LP+4:
            self.pending[LP]=self.get(LP)&~v
            if self.fault=='stale_flag':self.pending[LP]|=2
        elif a==LP+0x18:self.lp_arr_pending=3
        elif a==LP+0x10 and v&2:self.lp_start=self.time
        elif a==0x48001018:
            self.pending[0x48001014]=(self.get(0x48001014)|(v&65535))&~(v>>16)
        elif a==0x20000000 and (v&0xFFFF)==0x3100:
            self.ready.append({'diag':hex(v),'CFGR1':hex(self.get(RCC+0x14)),'PLLCFGR1':hex(self.get(RCC+0x24))})
            if 7<=((v>>16)&255)<=9:
                self.restore_started=None;self.restore_done=False;self.restore_reads=0
    def schedule_events(self):
        if self.in_irq:return
        if self.glob('exti_armed') and self.time>=self.edge_next:
            selected=self.glob('exti_selected');lines=[i for i in range(16) if selected&(1<<i)]
            if self.fault=='missing_edge':lines=lines[:1]
            if self.fault=='repeat_edge':lines=lines[:1]*8
            if self.edges_sent<len(lines):
                pin=lines[self.edges_sent];self.edges_sent+=1;self.edge_next=self.time+100
                self.put(EXTI+0x14,self.get(EXTI+0x14)|(1<<pin))
                self.irq=f'EXTI{pin}_IRQHandler' if pin<5 else ('EXTI9_5_IRQHandler' if pin<10 else 'EXTI15_10_IRQHandler')
        if self.lp_start is not None and self.time-self.lp_start>=1900 and self.glob('lptim_armed'):
            if self.fault!='no_count':
                self.put(LP,self.get(LP)|2)
                if self.fault!='no_irq':self.irq='LPTIM_IRQHandler'
        if self.irq:self.pause('interrupt')
    def on_code(self,u,a,n,data):
        for address,value in self.pending.items():self.put(address,value)
        self.pending.clear();self.instruction_count+=1
        if self.pending_pause:
            reason=self.pending_pause;self.pending_pause=None;self.pause(reason);return
        if a==STOP:self.reason='return';u.emu_stop();return
        if a==IMAGE.addr('ATE_PlatformWaitHandshake'):
            # Transport/ATE fixture only; production config, dispatcher, MMIO and ISRs run unchanged.
            u.reg_write(UC_ARM_REG_PC,u.reg_read(UC_ARM_REG_LR));return
        if a==IMAGE.addr('ATE_PlatformReceiveByte'):
            self.rx_boundaries.append((self.received,self.instruction_count))
            if self.received==len(self.params):self.pause('waiting_next');return
            u.reg_write(UC_ARM_REG_R0,self.params[self.received]);self.received+=1
            u.reg_write(UC_ARM_REG_PC,u.reg_read(UC_ARM_REG_LR));return
        if a==self.last_pc:self.repeated+=1
        else:self.repeated=0
        self.last_pc=a
        if self.repeated>20 and self.ready:
            self.pause('holding_output');return
        self.schedule_events()
    def run(self,name='ATE_RunVerification',args=(),budget=1000000):
        for reg,v in zip([UC_ARM_REG_R0,UC_ARM_REG_R1,UC_ARM_REG_R2,UC_ARM_REG_R3],args):self.uc.reg_write(reg,v)
        self.uc.reg_write(UC_ARM_REG_LR,STOP|1);self.uc.reg_write(UC_ARM_REG_PC,IMAGE.addr(name)|1)
        while True:
            self.reason=None
            self.uc.emu_start(self.uc.reg_read(UC_ARM_REG_PC)|1,STOP,count=budget)
            if self.reason is None and self.uc.reg_read(UC_ARM_REG_PC)==STOP:self.reason='return'
            if self.reason!='interrupt':break
            context=self.interrupted_context;irq=self.irq;self.irq=None;self.in_irq=True
            self.uc.reg_write(UC_ARM_REG_LR,STOP|1)
            self.reason=None
            self.uc.emu_start(IMAGE.addr(irq)|1,STOP,count=10000)
            if self.reason is None and self.uc.reg_read(UC_ARM_REG_PC)==STOP:self.reason='return'
            assert self.reason=='return',irq
            self.uc.context_restore(context);self.in_irq=False
        assert self.reason is not None,hex(self.uc.reg_read(UC_ARM_REG_PC))
        result=self.reason
        if name=='ATE_RunVerification' and result=='return':
            returned_error=self.uc.reg_read(UC_ARM_REG_R0)
            if returned_error:
                # main records configuration/group errors returned before platform dispatch.
                self.run('ATE430_RecordCoreError',[returned_error])
        return result

def error(m):return m.get(0x20000000)&255
def hh(m):return (m.get(0x48001000)&((3<<6)|(3<<10)))==((1<<6)|(1<<10)) and m.get(0x48001014)&0x28==0x28
reports=[]

def run_tests():
    # Configuration is fetched from the actual FT reader, one32bit word for each A..F port.
    m=Machine()
    for i in range(6):m.put(0x1FFF190C+i*4,0x8000+i)
    for i in range(6):
        assert m.run('ATE_PlatformReadWord',[0x1FFF190C+i*4])=='return';assert m.uc.reg_read(UC_ARM_REG_R0)==0x8000+i
    for address in (0x1FFF190D,0x1FFF190E,0x1FFF1924,0x1FFF1930,0x1FFF1AD0):
        m.run('ATE_PlatformReadWord',[address]);assert m.uc.reg_read(UC_ARM_REG_R0)==0xFFFFFFFF
    m.put(0x1FFF1900,0xFFFFFFFF);m.run('ATE_PlatformReadWord',[0x1FFF1904]);assert m.uc.reg_read(UC_ARM_REG_R0)==0xFFFFFFFF
    reports.append('Real FT reader: 6 separate32bit port words, invalid marker/address and no fixed fallback PASS')
    m=Machine([1,0xF0,0xA5,0x5A]);assert m.run()=='return' and hh(m) and not error(m)
    for trigger in (0x48001003,0x48001005,0x4800140F):
        m=Machine([1,0xF0,0xA5,0x5A],trigger=trigger);m.run();assert error(m) and not hh(m)
    m=Machine([1,0xF0,0xA5,0x5A]);m.put(0x1FFF1900,0xFFFFFFFF);m.run();assert error(m) and not hh(m) and m.received==0
    m=Machine([1,0x0B]);m.run();assert error(m) and not hh(m)
    reports.append('Real common flow: F0 HH, invalid FT/no fixed fallback, SWD/nonexistent PF trigger rejection, unimplemented command no-HH PASS')
    for group,flag,masks in [(1,0,[0x100,0,0,0,0,0]),(2,0,[0,0x200,0,0,0,0]),
                             (2,0xDE,[0,0,0x400,0,0,0]),(1,0,[0xFFFF]*5+[0x1FE])]:
        payload=[b for mask in masks for b in (mask>>8,mask&255)]
        m=Machine([group,0xF4]+payload);m.put(0x1FFF1908,flag)
        base=0x1FFF190C
        for i,mask in enumerate(masks):m.put(base+4*i,mask)
        assert m.run()=='return' and not error(m) and hh(m),(group,flag,masks,hex(m.get(0x20000000)))
    reports.append('Real single FT table: legacy01/02/DE frame aliases, selected-mask roundtrip and full 88 GPIO mask PASS')

    for trigger in (0x48000C0A,0x4800000D):
        m=Machine([1,0x14,3,0x11,0x22,0x47],trigger=trigger)
        assert m.run()=='return';assert not error(m) and hh(m),(hex(m.get(0x20000000)),m.reason)
        assert m.reads[0x1FFF1904]>0
    for fault in ('missing_edge','repeat_edge'):
        m=Machine([1,0x14,3,0x11,0x22,0x47],fault=fault);assert m.run()=='return'
        assert error(m)==4 and not hh(m),(fault,hex(m.get(0x20000000)))
    for params,expected in [([0],1),([8],1),([2,0x11,0x21],1),([1,0x6F],9),([1,0x68],0),([1,0x53],9),([1,0x4A],9)]:
        m=Machine([1,0x14]+params);m.run();assert error(m)==expected,(params,hex(m.get(0x20000000)))
    reports.append('Real EXTI dispatch/ISRs: independent lines, duplicate/missing IRQ rejection, groups/trigger/SWD conflicts, PA13 FT trigger PASS')

    for start in (1,0xA5):
        m=Machine([1,0x16,start]);assert m.run()=='return';assert not error(m) and hh(m)
        assert m.get(LP+0x18)==30 and m.get(LP+0xC)&0xE00==0x200
    for fault,expected in [('no_lsi',2),('no_arrok',3),('no_count',4),('no_irq',4),('stale_flag',3)]:
        m=Machine([1,0x16,1],fault=fault);m.run();assert error(m)==expected and not hh(m),(fault,hex(m.get(0x20000000)))
    m=Machine();m.put(LP,2);m.put(LP+8,2);m.run('LPTIM_IRQHandler');assert m.glob('lptim_seen')==0
    reports.append('Real LPTIM dispatch/ISR: LSI /2 ARR30, sync then armed ARRM, stale/no-IRQ/no-count/no-ready faults PASS')

    def config(src,freq=0,mul=0,pin=8,div=7,hpre=0,p1=0,p2=0):return [src,freq,mul,pin,div,hpre,p1,p2]
    samples=[(config(1,f),2,f*1000000) for f in (8,16,24,48)]
    samples += [(config(2),5,8000000),(config(3,12),3,8000000),(config(4),6,8000000),
                (config(5,4,10),4,8000000),(config(5,16,12),4,16000000),(config(6,12,16),4,8000000)]
    for cfg,source,cpu in samples:
        m=Machine([1,0x18]+cfg);assert m.run()=='waiting_next';assert not error(m) and not hh(m)
        assert (m.get(RCC+0x14)>>24)&15==source and (m.get(RCC+0x14)>>28)&15==14
        assert m.glob('SystemCoreClock')==cpu
    m=Machine([1,0x18]+config(1,8)+config(1,48,pin=0x29));m.run()
    assert len(m.ready)==2 and (m.get(0x48000000)>>16)&3==3 and (m.get(RCC+0x14)>>16)&15==2
    m=Machine([1,0x18]+config(4)+config(1,8,pin=0x3D));m.run()
    assert not error(m) and m.get(RCC+0xB0)&3==0 and (m.get(0x48000C00)>>26)&3==2
    for cfg in [config(0),config(1,7),config(5,48,16),config(1,8,pin=0x43),config(4,pin=0x3D),config(1,8,hpre=1),config(1,8,div=9)]:
        m=Machine([1,0x18]+cfg);assert m.run()=='return' and error(m) in (1,9) and not hh(m),cfg
    for cfg,fault in [(config(2),'no_lsi'),(config(3,12),'no_hse'),(config(4),'no_lse'),(config(5,8,3),'no_pll')]:
        m=Machine([1,0x18]+cfg,fault=fault);m.run();assert error(m)==2 and not hh(m),(cfg,fault)
    m=Machine([1,0x18]+config(7,48,hpre=15));assert m.run()=='waiting_restore'
    assert not error(m) and not hh(m) and m.glob('SystemCoreClock')==93750
    assert (m.get(RCC+0x14)>>4)&3==0 and (m.get(RCC+0x14)>>24)&15==10
    for cfg in (config(7,48,hpre=15),config(8,48,p1=7),config(9,48,p2=7)):
        m=Machine([1,0x18]+cfg+config(1,16));assert m.run()=='waiting_next'
        assert not error(m) and len(m.ready)==2 and m.glob('SystemCoreClock')==16000000
        assert m.get(RCC+0x14)&0x7F00==0 and m.get(RCC+0x18)&0x7700==0
        assert not hh(m) and m.restore_done
    m=Machine([1,0x18]+config(7,48,hpre=15)+config(1,8),fault='short_handshake');m.run()
    assert error(m)==1 and not hh(m)
    reports.append('Real Clock Check: HSI four points, LSI/HSE/LSE, PLL HSI4/16 and HSE12, MCO AF/divider/switch, invalid/timeout faults PASS')
    reports.append('Real RCC buses: true HCLK /512 held until ATE handshake; HCLK/PCLK1/PCLK2 H5ms/L restore then next frame; short pulse rejected PASS')

if __name__=='__main__':
    run_tests()
    result={'result':'PASS','AXF_sha256':hashlib.sha256(IMAGE.data).hexdigest(),'reports':reports,'scope':'Linked ARM functions with synthetic transport and modeled MMIO/interrupt dispatch. Not cycle-accurate interrupt timing or silicon proof.',
            'RCC_low_clock_continuation':'User-confirmed H5ms/L on the FT trigger restores communication after measurement; no extra command bytes.'}
    (ROOT/'Validation/arm_regression.json').write_text(json.dumps(result,ensure_ascii=False,indent=2),encoding='utf-8')
    print('\n'.join(reports))
