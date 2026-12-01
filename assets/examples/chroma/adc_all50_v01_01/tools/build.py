"""Three real ADCs, all50 channels; PCD009-style OPA input routes in IOMUX.

One power/stimulus session per ADC. HCLK/PCLK=16MHz; ADC internal clock16MHz
and external debug clock8MHz. CKMODE changes only with both common ADCs off.
"""
from pathlib import Path
import csv
import hashlib
import json

import internal_baseline as baseline
from production_wire import ARGS
from check_wire import decode, memory_trace

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'pat'
BASE, SLOTS = baseline.BASE, baseline.SLOTS
HSI_CODE, RMW_CODE, OPA = baseline.HSI_CODE, baseline.RMW_CODE, baseline.OPA
INTERNAL = baseline.CHANNELS
CHANNELS = {a: list(range(SLOTS[a])) for a in SLOTS}
EXTERNAL = {1: list(range(4,12)), 2: list(range(4,9)), 3: list(range(4,18))}
PADS = {1:['PD5','PD4','PD3','PD2','PC3','PC2','PD7','PD8'],
        2:['PD1','PD0','PC15','PC14','PD9'],
        3:['PC11','PC10','PC9','PC8','PC13','PC12','PC7','PC6','PC5','PC4','PC1','PC0','PB15','PB14']}
W1C = baseline.W1C


def smpr(adc, register):
    return sum(6 << (3*(ch%10)) for ch in INTERNAL[adc] if ch//10 == register)


def ccr(adc, mode):
    # Table ADC!R246:01=PCLK/2;10=PCLK/4;11=PCLK. Do not swap01 and10.
    return (0xC00000 if adc == 2 else 0x3400000) | (mode << 16)


class AllPattern(baseline.InternalPattern):
    def memory_write(self, address, value, settle_clocks=0):
        for adc, base in BASE.items():
            if address == base+0x14:
                value=smpr(adc,0)
            elif address == base+0x18:
                value=smpr(adc,1)
        return super().memory_write(address,value,settle_clocks)

    def change_clock(self, adc, mode):
        base=BASE[adc]
        common=0x40013F08 if adc==3 else 0x40012708
        self.lines.append(f'// ADC clock -> {16 if mode==3 else 8}MHz; disable before common CKMODE write.')
        self.memory_read(base+8,value=1,mask=0x8000001F)
        self.memory_write(base+8,2)      # ADDIS, only after ADSTART=0.
        self.memory_read(base+8,value=0,mask=0x8000001F)
        self.memory_write(common,ccr(adc,mode))
        self.memory_write(base,W1C)
        self.memory_write(base+8,1)
        self.memory_read(base,value=1,mask=1)

    def capture_dr16(self, adc, slot):
        self.write(1,4,BASE[adc]+0x40,'TAR')
        self.read(1,12)
        self.idle(8)
        self.lines.append(f'// Real ADC{adc} CH{slot}; low16 raw DR, LSB first. No padding.')
        self.request(0,1,12)
        self.lines.append(f'cap_{slot:02d}:*1K*; // D0')
        self.row('K',15)
        self.row('L',16)
        self.row('X')
        self.row('X')
        self.idle(3)
        self.capture_count+=16


def write_csv(name, rows):
    with (ROOT/name).open('w',encoding='utf-8-sig',newline='') as f:
        w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)


def build():
    OUT.mkdir(exist_ok=True)
    patterns, captures, registers=[],[],[]
    def save(p, adc, role):
        p.finish(OUT)
        path=OUT/(p.name+'.pat')
        pins,rows,packets=decode(path.read_text(encoding='ascii'))
        assert pins==['PE5','PE3']
        assert sum(r[1]=='K' for r in rows)==p.capture_count
        trace,_=memory_trace(packets,0x03000002)
        patterns.append(dict(name=p.name,file=path.name,ADC=adc,role=role,capture_K=p.capture_count,
                             expanded_vectors=len(rows),timeset='TS2',period_ns=2000,
                             nominal_ms=len(rows)*.002,sha256=hashlib.sha256(path.read_bytes()).hexdigest()))
        for i,op in enumerate(trace,1):
            registers.append(dict(pattern=p.name,index=i,op=op['op'],address=f"0x{op['address']:08X}",
                                  value=f"0x{op['value']:08X}" if op['op']=='write' else '',response_symbols=op.get('symbols','')))
    for adc in (1,2,3):
        p=baseline.configure(adc,AllPattern,f'PCD102_SWD_ADC{adc}_ALL')
        p.lines.append('// Paired table provides OPA1/2=1.65V; ADC3 OPA3=2.5V and OPA4=0.1V.')
        save(p,adc,'config_all')
        p=AllPattern(f'PCD102_ADC{adc}_ALL_capture','capture_all',
                     'Each real CH converted once; fixed16K/CH, all slots judged',ARGS)
        mode=3
        for channel in CHANNELS[adc]:
            required=1 if channel in EXTERNAL[adc] else 3
            if required!=mode:
                p.change_clock(adc,required);mode=required
            base=BASE[adc]
            p.memory_read(base+8,value=1,mask=0x8000001F)
            p.memory_write(base+0x30,channel<<6)
            p.memory_write(base,W1C)
            p.memory_write(base+8,5)
            p.memory_read(base,value=0xC,mask=0x1C)
            p.capture_dr16(adc,channel)
            internal=channel in INTERNAL[adc]
            source=baseline.source_name(adc,channel) if internal else PADS[adc][channel-4]
            input_pin=baseline.PGA_PINS[channel] if channel<4 else ('' if internal else source)
            voltage=(2.5 if channel==2 else .1) if adc==3 and channel in (2,3) else (1.65 if channel<4 else '')
            captures.append(dict(pattern=p.name,ADC=adc,slot=channel,hardware_CH=channel,start_K=channel*16,
                                 width_K=16,source=source,ATE_input=input_pin,PGA_voltage_V=voltage,
                                 ADC_clock_MHz=16 if internal else 8,sample_cycles=247.5 if internal else 2.5,
                                 judge='YES_REAL',raw_resolution_bits=14,parity_captured=False))
        assert mode==3
        save(p,adc,'capture_all')
    manifest=dict(version='V01_01_ALL50',date='2026-11-03',scope='27 external+23 internal single-ended channels',
                  resolution_bits=14,word_K=16,physical_HCLK_PCLK_MHz=16,
                  ADC_clocks_MHz=dict(external_debug=8,internal=16),
                  sample_cycles=dict(external=2.5,internal=247.5),
                  CKMODE=dict(PCLK=3,PCLK_div2=1),patterns=patterns,
                  all50_real_conversions=True,padding=False,hardware_verified=False,
                  PGA_inputs=baseline.PGA_PINS,PGA3_ADC3_V=2.5,PGA4_ADC3_V=.1,
                  SRAM_helper_ranges=['0x20000100..0x20000123','0x20000140..0x20000163'],
                  limitations=['External8MHz debug, not SPEC64MHz speed acceptance',
                               'Read parity X under fixed16K contract',
                               'One sample per channel; no10-sample trimmed mean/dual/differential'])
    (ROOT/'manifest.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    write_csv('CAP_MAP.csv',captures);write_csv('REGISTER_FLOW.csv',registers)
    print(json.dumps(dict(patterns=len(patterns),real_conversions=50,
                         nominal_ms={p['name']:p['nominal_ms'] for p in patterns},
                         total_nominal_ms=sum(p['nominal_ms'] for p in patterns)),ensure_ascii=False))


if __name__=='__main__':build()
