"""Independent reference edges progress during ARM instructions, not SR reads.
This is a timing sensitivity model, not a cycle-accurate silicon qualification.
"""
import collections
import hashlib
import json
from test_arm_hsi_startup import HsiMachine, T3
from test_arm_phase1 import Machine, IMAGE, ROOT, error

class AsyncDmaMachine(HsiMachine):
    def __init__(self, phase, ticks_per_instruction=1, stall_ticks=0):
        self.async_pre=False
        self.tick=0
        self.phase=phase
        self.tick_step=ticks_per_instruction
        self.stall_ticks=stall_ticks
        self.pending_stall=0
        self.events=0
        super().__init__()

    def advance(self, ticks):
        for _ in range(ticks):
            self.tick+=1
            if self.tick%80==self.phase and self.get(T3+0x20)&16:
                self.capture_reference(self.tick&65535)
                self.events+=1

    def on_code(self, u, address, size, data):
        super().on_code(u,address,size,data)
        if not self.reason and self.async_pre:
            if self.pending_stall:
                ticks=self.pending_stall;self.pending_stall=0
                self.advance(ticks)
                self.time+=ticks//8
                self.put(0x40000024,(self.get(0x40000024)+ticks//8)&65535)
            self.advance(self.tick_step)

    def on_write(self,u,access,address,size,value,data):
        if address==T3+0x0C and value==0x400:
            Machine.on_write(self,u,access,address,size,value,data)
            self.async_pre=True
            return
        if address==T3+0x0C and value&0x600==0x600:
            self.pause('DMA_precheck_complete')
            return
        super().on_write(u,access,address,size,value,data)
        if address==T3+0x20 and value==16 and self.async_pre and self.stall_ticks:
            # Reference/DMA continue while the CPU is delayed by 200us.
            self.pending_stall=self.stall_ticks
            self.stall_ticks=0

def test():
    totals=collections.Counter()
    for step in (1,2,4):
        for phase in range(80):
            m=AsyncDmaMachine(phase,step)
            assert m.run()=='DMA_precheck_complete' and not error(m),(step,phase,hex(m.get(0x20000000)))
            assert m.reads[T3+0x38]==0 and m.events>=5
            totals[f'{step}ticks/instruction']+=1
    for phase in range(80):
        m=AsyncDmaMachine(phase,2,1600)
        assert m.run()=='DMA_precheck_complete' and not error(m),(phase,hex(m.get(0x20000000)))
        assert m.reads[T3+0x38]==0 and m.events>=20
        totals['CPU_200us_delay']+=1
    return {'result':'PASS','AXF_sha256':hashlib.sha256(IMAGE.data).hexdigest(),
            'cases':dict(totals),'scope':'Actual linked ARM; independent perfect100kHz DMA events, optimistic/sensitivity instruction costs. No silicon timing claim.'}

if __name__=='__main__':
    report=test()
    (ROOT/'Validation/hsi_async_dma_regression.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
    print(json.dumps(report,indent=2))
