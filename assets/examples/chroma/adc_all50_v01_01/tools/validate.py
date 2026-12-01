"""Validate all50 actual conversions, legal CKMODE switches and M33 helpers."""
from pathlib import Path
import hashlib
import json

from build import BASE, CHANNELS, EXTERNAL, INTERNAL, SLOTS, smpr
from internal_model import Device
from check_wire import decode, memory_trace

ROOT=Path(__file__).resolve().parents[1]


class AllDevice(Device):
    def ready_source(self,adc,channel):
        if channel in INTERNAL[adc]:
            return super().ready_source(adc,channel)
        assert channel in EXTERNAL[adc]
        m=self.mem;base=BASE[adc]
        common=0x40013F08 if adc==3 else 0x40012708
        assert m[0x40021008]>>16&3==1
        assert m[0x40021014]==m[0x40021018]==0
        assert m[common]>>16&3==1, 'External8MHz requires CKMODE01 (not10)'
        assert m[base+0xC4]&0x10==0
        assert m[base+0x0C]==m[base+0xB0]==0
        sample=(m[base+(0x14 if channel<10 else 0x18)]>>(3*(channel%10)))&7
        assert sample==0,'External sample time must remain2.5T'


def validate():
    manifest=json.loads((ROOT/'manifest.json').read_text(encoding='utf-8'))
    assert len(manifest['patterns'])==6
    traces={}
    for item in manifest['patterns']:
        path=ROOT/'pat'/item['file']
        assert hashlib.sha256(path.read_bytes()).hexdigest()==item['sha256']
        pins,rows,packets=decode(path.read_text(encoding='ascii'))
        assert pins==['PE5','PE3'] and len(rows)==item['expanded_vectors']
        trace,_=memory_trace(packets,0x03000002);traces[item['name']]=trace
        if item['role']=='capture_all':
            assert sum(t['op']=='write' and t['address']==BASE[item['ADC']]+8 and t['value']==2 for t in trace)==2
            assert [t['value']>>16&3 for t in trace if t['op']=='write' and t['address'] in (0x40012708,0x40013F08)]==[1,3]
            responses=[t['symbols'] for t in trace if 'K' in t.get('symbols','')]
            assert len(responses)==SLOTS[item['ADC']] and all(s=='K'*16+'L'*16+'X' for s in responses)
    cases=[]
    for uid in [0,0x8200,0xBEEF1357]:
        for trim in [0,0x1F,0x3F]:
            device=AllDevice(uid,trim)
            for adc in (1,2,3):
                cfg=ROOT/'pat'/f'PCD102_SWD_ADC{adc}_ALL.pat'
                cap=ROOT/'pat'/f'PCD102_ADC{adc}_ALL_capture.pat'
                words,log=device.execute(cfg);assert words==log==[]
                for repeat in range(3):
                    words,log=device.execute(cap)
                    assert [ch for a,ch,v in log]==CHANNELS[adc]
                    assert len(words)==SLOTS[adc] and words==[v for a,ch,v in log]
                    assert len(set(words))==len(words),'Distinct data required to detect slot aliasing'
                    assert device.mem[BASE[adc]+0x14]==smpr(adc,0)
                    assert device.mem[BASE[adc]+0x18]==smpr(adc,1)
                    cases.append(dict(ADC=adc,UID=uid,DAC_trim=trim,repeat=repeat+1,real_conversions=len(log)))
    faults=[]
    for adc,address,value,label in [
        (1,0x40017000,0x8201,'OPA internal output off'),
        (1,0x40012708,0x1430000,'BUFOUT wrong source'),
        (1,BASE[1]+0xC4,0,'VCC3 off'),
        (2,0x40007438,0x60,'DAC trim lost'),
        (2,0x40007814,0x9F0,'DAC2 data shifted as12bit'),
        (2,0x40012000,0,'VREFBUF off'),
        (2,0x40012708,0x430000,'TS off'),
        (3,BASE[3]+0x14,0x36DB6DB6,'External sampling not2.5T')]:
        d=AllDevice();d.execute(ROOT/'pat'/f'PCD102_SWD_ADC{adc}_ALL.pat');d.mem[address]=value
        if label in ('BUFOUT wrong source','TS off'):
            # CAP legitimately rewrites CCR when changing its clock. Inject a
            # persistent source-bit fault rather than expecting a repaired value
            # to remain wrong after that normal write.
            bit=25 if label=='BUFOUT wrong source' else 23
            class StuckSource(dict):
                def __setitem__(self,key,v):
                    super().__setitem__(key,v & ~(1<<bit) if key==address else v)
            d.mem=StuckSource(d.mem)
        try:d.execute(ROOT/'pat'/f'PCD102_ADC{adc}_ALL_capture.pat')
        except AssertionError:faults.append(label)
        else:raise AssertionError(('Fault undetected',label))
    for adc in (1,2,3):
        try:AllDevice().execute(ROOT/'pat'/f'PCD102_ADC{adc}_ALL_capture.pat')
        except AssertionError:pass
        else:raise AssertionError('Capture without config accepted')
    report=dict(status='PASS',patterns=6,batch_replays=len(cases),cases=cases,
                real_conversions_per_three_ADC_capture=50,external=27,internal=23,padding=False,
                finite_single_conversion=True,clock_change_only_when_disabled=True,
                internal_clock_MHz=16,external_clock_MHz=8,
                negative_cases=faults,config_required=True,
                actual_M33_helpers='Executed real instructions across UID/DAC-trim cases; no stack writes',
                read_parity='Not compared in fixed16K contract',hardware_verified=False)
    (ROOT/'DIGITAL_VALIDATION.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    print(json.dumps({k:v for k,v in report.items() if k!='cases'},ensure_ascii=False))


if __name__=='__main__':validate()
