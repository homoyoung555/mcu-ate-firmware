"""独立解码实际PAT；验证固定引脚、AF、控制位及任意两case安全切换。"""
import hashlib
import json
import re
from pathlib import Path
from check_wire import decode, memory_trace

ROOT = Path(__file__).resolve().parents[1]
# 与生成器不共享映射提取器。下面按原始IOMUX行/AF表独立摘录。
PINS = {1:['PD5','PC11','PC7'], 2:['PD4','PC10','PC6'], 3:['PD3','PC9','PC4'],
        4:['PD1','PC8','PC1'], 5:['PD0','PC13','PC5'], 6:['PC15','PC12','PC0']}
NEGATIVE = {1:'PA15', 2:'PB0', 3:'PB1', 4:'PB2', 5:'PB3', 6:'PB4'}
ROUTES = {1:[('PB11',9),('PC6',12),('PD8',12),('PD15',8),('PF8',7)],
          2:[('PB12',9),('PC7',12),('PD7',12),('PF6',8),('PF8',8)],
          3:[('PB13',9),('PC8',12),('PD6',12),('PF8',9)],
          4:[('PB9',9),('PC9',12),('PD9',9),('PF8',11)],
          5:[('PB15',9),('PC10',12),('PD8',9),('PF8',12)],
          6:[('PB14',9),('PC11',12),('PD7',9),('PF8',13)]}
PORTS = {p:0x48000000 + n*0x400 for n,p in enumerate('ABCDEF')}
CSRS = [0x40016C00 + n*16 for n in range(6)]


def match(symbols, value):
    return all(ch not in 'HL' or (ch == 'H') == bool(value & (1 << bit)) for bit,ch in enumerate(symbols[:32]))


def apply(memory, trace, switching=False):
    for op in trace:
        address = op['address']
        if op['op'] == 'write':
            value = op['value']
            if address == 0x48001400:
                assert value & 3 == 3, 'PF0/NRST MODER changed'
            if address == 0x4800140C:
                assert value & 3 == 0, 'PF0 pull changed'
            if switching and any(address == PORTS[p] for p in 'BCDF'):
                assert not any(memory.get(csr,0)&1 for csr in CSRS), 'GPIO route changed while COMP enabled'
            memory[address] = value
        else:
            value = memory.get(address, 0)
            assert match(op['symbols'],value), (hex(address),hex(value))


def check_case(memory, entry):
    comp, channel, out, af = entry['comp'], entry['INPSEL'], entry['OUT'], entry['AF']
    assert entry['INP'] == PINS[comp][channel] and entry['INM'] == NEGATIVE[comp]
    assert entry['INNSEL'] == 0 and (out, af) in ROUTES[comp]
    for n, csr in enumerate(CSRS,1):
        assert memory[csr] == ((channel<<8)|1 if n == comp else 0)
        assert memory[csr+4] == 0
    active = []
    for port in 'BCDF':
        base = PORTS[port]
        for bit in range(9 if port == 'F' else 16):
            if (memory[base] >> (2*bit)) & 3 == 2:
                active.append(f'P{port}{bit}')
    assert active == [out], active
    base, bit = PORTS[out[1]], int(out[2:])
    actual_af = (memory[base+(0x20 if bit < 8 else 0x24)] >> (4*(bit%8))) & 15
    assert actual_af == af
    assert memory[base+4] & (1<<bit) == 0 and (memory[base+0x0C] >> (2*bit)) & 3 == 0
    for pin in [entry['INP'],entry['INM']]:
        port,bit=pin[1],int(pin[2:])
        assert (memory[PORTS[port]] >> (2*bit)) & 3 == 3, pin


def check():
    manifest = json.loads((ROOT/'manifest.json').read_text(encoding='utf-8'))
    assert len(manifest['patterns']) == 79
    assert len(list((ROOT/'pat').glob('*.pat'))) == 79
    decoded, reports = {}, []
    _, baseline,_=decode((ROOT/'tools/baseline_hsi8m.reference.txt').read_text())
    for entry in manifest['patterns']:
        path=ROOT/'pat'/entry['file']
        assert hashlib.sha256(path.read_bytes()).hexdigest() == entry['sha256']
        text=path.read_text(encoding='ascii')
        assert f"SPM_PATTERN({entry['name']})" in text
        pins, rows, packets=decode(text)
        trace,caps=memory_trace(packets,0x03000002)
        assert pins==['PE5','PE3'] and not caps
        assert set(re.findall(r'\bTS\d+\b',text))=={'TS2'}
        for op in trace:
            if op['op']=='write':
                a=op['address']
                assert a in [0xE000EDF0,0x40021000,0x40021074,0x4002108C] or \
                    a in [x+o for x in CSRS for o in [0,4]] or \
                    any(PORTS[p] <= a <= PORTS[p]+0x24 for p in 'ABCDF'), hex(a)
        if entry['role']=='init_once':
            assert rows[:293]==baseline[:293]
            init=entry['name']
        else:
            assert entry['name'] == f"PCD102_COMP{entry['comp']}_CASE{entry['case_number']}"
            assert not any(not p['ap'] and not p['read'] for p in packets), 'mode reconnect'
            assert [(o['address'],o['value']) for o in trace[:6]] == [(a,0) for a in CSRS]
            assert max(map(int,re.findall(r'RPT (\d+)',text)))<=8
        decoded[entry['name']]=trace
        reports.append(dict(name=entry['name'],vectors=len(rows),nominal_ms=len(rows)*.002))
    modes=[e for e in manifest['patterns'] if e['role']!='init_once']
    for comp in range(1,7):
        assert sorted(e['case_number'] for e in modes if e['comp']==comp)==list(range(1,3*len(ROUTES[comp])+1))
    readme=(ROOT/'README.txt').read_text(encoding='utf-8')
    for e in modes:
        assert f"{e['name']} | CASE{e['case_number']} | {e['INP']} (VINP{e['INPSEL']}, INPSEL={e['INPSEL']}) | {e['INM']} (VINN, INNSEL=0) | {e['OUT']} | AF{e['AF']}" in readme
    assert {(e['comp'],e['INPSEL'],e['OUT'],e['AF']) for e in modes} == \
        {(n,ch,pin,af) for n,routes in ROUTES.items() for ch in range(3) for pin,af in routes}
    initial={0xE000EDF0:0x20001,0x48001400:0x3FFFF,0x4800140C:0}
    apply(initial,decoded[init])
    switches=0
    for first in modes:
        prior=dict(initial)
        apply(prior,decoded[first['name']],True)
        check_case(prior,first)
        for second in modes:
            mem=dict(prior)
            apply(mem,decoded[second['name']],True)
            check_case(mem,second)
            switches+=1
    # CSR比较应忽略实时OUT状态，却必须检出LOCK和INP选择位出错。
    assertions=0
    for entry in modes:
        read=next(o for o in decoded[entry['name']] if o['op']=='read')
        assert match(read['symbols'],entry['CSR']|(1<<30))
        for bit in [31,8,9,10,3,4,0]:
            assert not match(read['symbols'],entry['CSR']^(1<<bit))
            assertions+=1
    report=dict(result='PASS',patterns=reports,fixed_cases=78,legal_OUT_routes=26,
                case_switches=switches,wrong_CSR_bits_rejected=assertions,
                OUT_status_not_mistaken_for_configuration=True,
                boundary='Digital routing/configuration checks only; analog behavior not simulated',
                ATE_compilation='NOT RUN',hardware_test='NOT RUN')
    (ROOT/'validation.json').write_text(json.dumps(report,indent=2)+'\n',encoding='utf-8')
    print(f'PASS: 79 PATs decoded, 78 cases, {switches} switches, {assertions} bad CSR bits rejected.')


if __name__=='__main__':
    check()
