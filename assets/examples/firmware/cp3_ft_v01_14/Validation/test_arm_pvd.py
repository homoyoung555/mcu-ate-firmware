"""PVD linked-ARM regression. PVDO is modeled, so this does not validate analog thresholds."""
import hashlib,json
from test_arm_phase1 import Machine,ROOT,AXF,IMAGE,error,hh

PWR=0x40007000
SYSCFG=0x40010000
GPIOE=0x48001000
PVDO=1<<22
MODE_MASK=(3<<6)|(3<<10)
MODE_OUT=(1<<6)|(1<<10)

class PvdMachine(Machine):
    def __init__(self,params=(),fault='',initial=0):
        self.samples=[];self.next_level=0;self.initial=initial
        super().__init__(params,fault)
        self.put(PWR+0x10,initial*PVDO)
    def on_read(self,u,access,a,n,v,data):
        if a==PWR+0x10 and self.get(GPIOE)&MODE_MASK==MODE_OUT:
            self.put(a,self.next_level*PVDO)
        if a==0x40000424 and self.fault=='timer_stuck':
            self.reads[a]+=1
            return
        super().on_read(u,access,a,n,v,data)
    def on_write(self,u,access,a,n,v,data):
        super().on_write(u,access,a,n,v,data)
        if a==PWR+4 and self.fault=='pvd_write_blocked':self.pending[a]=0
        if a==GPIOE+0x18 and self.get(GPIOE)&MODE_MASK==MODE_OUT:
            self.samples.append(v)
            self.next_level=1-self.next_level
            if len(self.samples)>=4:self.pending_pause='pvd_observing'

def test():
    reports=[]
    for level in range(1,8):
        for initial in (0,1):
            m=PvdMachine([1,0x0E,level],initial=initial)
            # Deliberately seed unrelated bits: only PVDE/PVDT/filter fields may change.
            m.put(PWR+4,0x10000F10)
            m.put(GPIOE+4,0xFFFFFFFF);m.put(GPIOE+8,0xFFFFFFFF);m.put(GPIOE+0xC,0xFFFFFFFF)
            assert m.run()=='pvd_observing'
            assert not error(m) and m.get(0x20000000)==(0x0E000000|level<<16|0x3100)
            assert m.get(PWR+4)==(0x10000010|level<<1|1)
            assert m.get(GPIOE)&MODE_MASK==MODE_OUT
            assert m.get(GPIOE+4)&0x28==0
            assert m.get(GPIOE+8)&MODE_MASK==0 and m.get(GPIOE+0xC)&MODE_MASK==0
            assert m.samples==[0x00280000,0x28,0x00280000,0x28],m.samples
            # Preload reflects the real initial PVDO; no unconditional ready-HH.
            outputs=[v for a,n,v in m.writes if a==GPIOE+0x18]
            assert outputs[0]==(0x28 if initial else 0x280000)
            assert not any(a==SYSCFG+4 for a,n,v in m.writes)
            assert all(v&0xFF00!=0x3200 for a,n,v in m.writes if a==0x20000000)
    reports.append('Levels 01..07, initial PVDO 0/1, readback, unrelated-bit preservation, filter disabled, no PVDL write PASS')
    reports.append('Actual ARM loop maps changing PVDO to PE3/PE5 LL/HH; initial output follows PVDO, no COMPLETE/PASS diagnostic PASS')
    for level in (0,8,255):
        m=PvdMachine([1,0x0E,level]);assert m.run()=='return' and error(m)==1
        assert m.get(GPIOE)&MODE_MASK!=MODE_OUT and not hh(m)
        assert not any(a==PWR+4 for a,n,v in m.writes)
    m=PvdMachine([1,0x0E,3]);m.put(SYSCFG+4,4)
    assert m.run()=='return' and error(m)==9 and not hh(m)
    assert not any(a==PWR+4 or a==SYSCFG+4 for a,n,v in m.writes)
    for fault,expected in [('pvd_write_blocked',5),('no_hsi',2),('timer_stuck',3)]:
        m=PvdMachine([1,0x0E,3],fault=fault)
        assert m.run(budget=15000000 if fault=='no_hsi' else 1000000)=='return' and error(m)==expected,(fault,m.reason,hex(m.get(0x20000000)))
        assert m.get(GPIOE)&MODE_MASK!=MODE_OUT and not hh(m)
    reports.append('Invalid level, preexisting irreversible PVDL, blocked CR2 write, HSI fault, stopped settle timer: fail before SWD GPIO takeover PASS')
    return {'result':'PASS','AXF_sha256':hashlib.sha256(IMAGE.data).hexdigest(),'reports':reports,
            'scope':'Executed actual linked ARM code; transport, PVDO and peripheral timing are synthetic. No silicon/analog threshold or propagation time evidence.',
            'PVD_settle_us':100,'ATE_first_observation_us':1000,'timing_status':'CANDIDATE_NOT_HARDWARE_VERIFIED'}

if __name__=='__main__':
    result=test()
    (ROOT/'Validation/pvd_regression.json').write_text(json.dumps(result,ensure_ascii=False,indent=2),encoding='utf-8')
    print('\n'.join(result['reports']))
