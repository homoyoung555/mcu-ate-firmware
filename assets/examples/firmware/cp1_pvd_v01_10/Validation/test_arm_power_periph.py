"""Run actual ARM pure-power frames, with independent RCC whitelist and RS-bit models."""
import hashlib,json
from test_arm_power_run import PowerMachine,PWR
from arm_fixture import IMAGE,ROOT,RCC,error,hh

# Independently transcribed from PCD102 register table RCC R133..201.
# UART3/bit2 is reserved in that table, so it is deliberately absent here.
MASKS={0x70:0x000100F3,0x74:0x0000003F,0x78:0x00000003,
       0x80:0x001001FE,0x84:0x80010100,0x88:0x10C31043,0x8C:0x01133B01}
CANARY={o:(1<<30 if o==0x84 else 1<<31) for o in MASKS}
CANARY[0x88]|=4 # model reserved SDK UART3bit2 as a preserved unrelated bit.

class GateMachine(PowerMachine):
    def __init__(self,params,fault=''):
        self.gate_entry=None
        super().__init__(params,fault)
        for o,mask in MASKS.items():
            self.put(RCC+o,CANARY[o]|(mask&~(0x80000000 if o==0x84 else 0)))
        self.put(0x40002C00,0) # WWDG WDGA disabled; enabling bus clock must not write it.

    def on_code(self,u,a,n,data):
        super().on_code(u,a,n,data)
        if a==IMAGE.addr('apply_peripheral_clocks'):
            self.gate_entry={'received':self.received,'clock':self.glob('SystemCoreClock'),
                             'regs':{o:self.get(RCC+o) for o in MASKS}}

    def on_write(self,u,access,a,n,v,data):
        super().on_write(u,access,a,n,v,data)
        if a==RCC+0x84:
            self.pending[a]=v|(self.get(a)&0x80000000) # real RS: zero cannot clear WWDGEN.
        if self.gate_entry and self.fault=='gate_on_blocked' and a==RCC+0x78:
            self.pending[a]=v&~1
        if self.gate_entry and self.fault=='gate_off_blocked' and a==RCC+0x80:
            self.pending[a]=v|2

def main():
    count=0
    for regulator in (1,2):
        for voltage in (1,2):
            for selector in (1,2,3,4,5):
                for enable in (0,1):
                    frame=[1,0x0D,regulator,voltage,selector,enable]
                    m=GateMachine(frame)
                    reason=m.run(budget=300000)
                    assert reason==('run_current_hold' if selector==5 else 'sleep_current_hold'),(frame,reason,hex(m.get(0x20000000)))
                    assert not error(m) and not hh(m) and m.received==6
                    assert m.gate_entry['received']==6
                    expected_clock=(192 if voltage==1 else 256)*1000000 if selector==5 and regulator==1 else (8000000 if regulator==1 else 1000000)
                    assert m.glob('SystemCoreClock')==expected_clock==m.gate_entry['clock']
                    for o,mask in MASKS.items():
                        expected=mask if enable else (0x200 if o==0x8C else 0)
                        actual=m.get(RCC+o)
                        assert actual&mask==expected,(frame,hex(o),hex(actual),hex(expected))
                        assert actual&~mask==CANARY[o],(frame,hex(o),'reserved bits changed')
                    # IO setup and communication quiescing happen before GPIO clocks can be gated.
                    assert m.get(0x40000000)&1==0 and m.get(0x40000400)&1==0
                    assert m.get(0x48001000)&((3<<6)|(3<<10))==0
                    assert m.get(0x40002C00)&128==0
                    assert not any(a==0x40002C00 for a,n,v in m.writes)
                    assert not any(a in (0x40012408,0x40012808,0x40013C08,0x40007400) for a,n,v in m.writes), 'Functional ADC/DAC start'
                    assert m.get(PWR+0x10)&0x800000
                    count+=1

    rejected=[]
    for enable in (2,255):
        m=GateMachine([1,0x0D,1,1,5,enable]);assert m.run()=='return'
        assert error(m)==1 and not m.gate_entry and not m.nops and not hh(m)
        rejected.append('invalid_option_'+str(enable))
    m=GateMachine([1,0x0D,1,1,5]) # actual five-byte old frame, no automatic fixture completion.
    assert m.run()=='waiting_next' and not m.gate_entry and not m.nops and not hh(m)
    rejected.append('old_frame_without_mandatory_option_waits_no_current_hold')
    for fault,enable in (('gate_on_blocked',1),('gate_off_blocked',0)):
        m=GateMachine([1,0x0D,1,1,5,enable],fault)
        assert m.run()=='return' and error(m)==5 and not hh(m) and not m.nops
        rejected.append(fault)
    m=GateMachine([1,0x0D,1,1,5,0]);m.put(RCC+0x84,m.get(RCC+0x84)|0x80000000)
    assert m.run()=='return' and error(m)==9 and not hh(m) and not m.nops
    rejected.append('WWDGEN_already_RS_locked_rejects_false_OFF')
    report={'result':'PASS','AXF_sha256':hashlib.sha256(IMAGE.data).hexdigest(),
            'pure_power_frames':count,'modes':'MR/LPR, Normal/Boost, Sleep/Stop/Standby0/1/Run, clockOFF/ON',
            'gate_masks':{hex(RCC+o):hex(m) for o,m in MASKS.items()},'faults_rejected':rejected,
            'gate_readback_checked':True,'reserved_and_UART3_conflict_bit_preserved':True,
            'WWDGEN_RS_modeled':True,'functional_WWDG_ADC_DAC_start_writes':0,
            'scope':'Actual linked ARM and synthetic transport/MMIO. No silicon current or hardware clock-establishment timing validation.'}
    (ROOT/'Validation/power_periph_regression.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    print(json.dumps(report,ensure_ascii=False,indent=2))

if __name__=='__main__':main()
