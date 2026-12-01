"""从实际量产PAT解码验证配置与顺序，执行实际注入的CPU字节。"""
import hashlib
import json
import re
import struct
import sys
from pathlib import Path
from check_wire import decode, memory_trace

try:
    import unicorn
except ImportError:
    sys.path.insert(0, str(Path(__file__).resolve().parents[4] /
                          '_codex_build/cp1_430_20261026/_emulator_deps'))
from unicorn import Uc, UC_ARCH_ARM, UC_MODE_THUMB, UC_MODE_MCLASS, UC_HOOK_MEM_WRITE
from unicorn.arm_const import UC_CPU_ARM_CORTEX_M33, UC_ARM_REG_SP, UC_ARM_REG_XPSR, UC_ARM_REG_PC

ROOT = Path(__file__).resolve().parents[1]
manifest = json.loads((ROOT / 'manifest.json').read_text())
_, base_rows, _ = decode((ROOT / 'tools/baseline_hsi8m.reference.txt').read_text())
PLL = {'PCD102_PLL_HSI4_X10_PA8':(0x10020,40,False),
       'PCD102_PLL_HSI8_X3_PA8':(4,24,False),
       'PCD102_PLL_HSI16_X12_PA8':(0x28,192,True),
       'PCD102_PLL_HSE15_X2_PA8':(1,30,False),
       'PCD102_PLL_HSE12_X16_PA8':(0x39,192,True)}
reports, models = [], []
assert len(manifest['patterns']) == 14
for item in manifest['patterns']:
    path = ROOT / 'pat' / item['file']
    raw = path.read_text()
    assert hashlib.sha256(path.read_bytes()).hexdigest() == item['sha256']
    pins, rows, packets = decode(raw)
    assert pins == ['PE5', 'PE3'] and rows[:293] == base_rows[:293]
    assert len(rows)*.002 < 15, 'Production timing regression above15ms at TS2=2us'
    assert not re.search(r'RPT\s+(?:4096|1024)\b', raw)
    assert [(p['ap'],p['read'],p['offset']) for p in packets[:6]] == [
        (0,1,0),(0,0,0),(0,0,8),(0,0,4),(0,1,4),(1,0,0)]
    assert packets[1]['value'] == 0x1E and packets[3]['value'] == 0x50000000
    assert packets[4]['symbols'][29] == packets[4]['symbols'][31] == 'H'
    assert packets[5]['value'] == 0x03000002
    assert packets[-1]['ap'] == 0 and packets[-1]['read'] and packets[-1]['offset'] == 4
    assert all(packets[-1]['symbols'][b] == 'L' for b in [1,4,5,7])
    trace, caps = memory_trace(packets, 0x03000002)
    assert not caps
    assert not any(t['op']=='read' and 0x20000000<=t['address']<0x20000024 for t in trace)
    writes = [t for t in trace if t['op']=='write']
    assert not any(0x08000000<=t['address']<0x20000000 or
                   0x40022000<=t['address']<0x40022200 for t in writes)
    gpio = [(t['address'],t['value']) for t in writes if 0x48000000<=t['address']<0x48000400]
    assert gpio == [(0x48000004,0),(0x4800000C,0),(0x48000008,0x30000),
                    (0x48000020,0),(0x48000000,0xFFFEFFFF)]
    mux = [t['value'] for t in writes if t['address']==0x40021014]
    src = {'HSI':2,'HSE':3,'LSI':5,'LSE':6,'PLL':4}[item['family']]
    assert mux == [((0xE if item['divider']==128 else 0)<<28)|(src<<24)]
    power = [t['value'] for t in writes if t['address']==0x40007000]
    if item['family'] == 'PLL':
        cfg, mhz, boost = PLL[item['name']]
        assert [t['value'] for t in writes if t['address']==0x40021024] == [cfg]
        assert item['target_Hz'] == mhz*1_000_000/128
        assert power == ([0x02010000] if boost else [])
        configi = next(i for i,t in enumerate(trace) if t['op']=='write' and t['address']==0x40021024)
        on = [(i,t['value']) for i,t in enumerate(trace) if t['op']=='write' and
              t['address']==0x40021000 and t['value']&0x01000000]
        assert len(on)==1 and on[0][0]>configi
        ready = [i for i,t in enumerate(trace) if t['op']=='read' and
                 t['address']==0x40021000 and t['symbols'][25]=='H']
        muxi = next(i for i,t in enumerate(trace) if t['op']=='write' and t['address']==0x40021014)
        assert len(ready)==2 and ready[0]<muxi<ready[1]
        if boost:
            assert any(t['op']=='read' and t['address']==0x40007000 and t['symbols'][16]=='H'
                       for t in trace[:configi])
    elif item['family'] in ['LSI','LSE']:
        assert power == [0x02000100]
        assert not any(t['address']==0x400210B0 for t in writes), 'Trim must not be replaced by fixed BDCR word'
    else:
        assert not power
    if item['family']=='LSI':
        assert item['divider']==1 and item['target_Hz']==32768
        assert any(t['op']=='read' and t['address']==0x400210B0 and t['symbols'][26:28]=='HH' for t in trace)
    if item['family']=='LSE':
        assert item['divider']==1 and item['target_Hz']==32768
        checks = [t['symbols'] for t in trace if t['op']=='read' and t['address']==0x400210B0]
        assert checks[0][:2]=='LL' and checks[-1][1]=='X' and checks[-1][28:30]=='HH'
    if item['family']=='HSE':
        val = [t['value'] for t in writes if t['address']==0x40021000][-1]
        assert val == 0x10100 | (item['HSEBYP']<<18)

    ram, regs, snapshots = {}, {}, []
    dcrdr = None
    for t in trace:
        if t['op']!='write':
            continue
        a,v = t['address'],t['value']
        if 0x20000000<=a<0x20000024:
            ram[a]=v
        elif a==0xE000EDF8:
            dcrdr=v
        elif a==0xE000EDF4 and v&0x10000:
            regs[v&0xFFFF]=dcrdr
        elif a==0xE000EDF0 and v==0xA05F0001:
            snapshots.append((dict(ram),dict(regs)))
    hsi_mhz = item.get('source_MHz') if item['family']=='HSI' else (16 if item['name']=='PCD102_PLL_HSI16_X12_PA8' else 8)
    hsi_helper = item['family']=='HSI' and hsi_mhz!=8 or item['name']=='PCD102_PLL_HSI16_X12_PA8'
    expected_runs = 2 if item['family']=='LSE' else 1 if hsi_helper or item['family']=='LSI' else 0
    assert len(snapshots)==expected_runs
    if snapshots:
        for uid in [0,0x8200,0xBEEF1357]:
            for trim in [0,0x100,0x1FF]:
                uc = Uc(UC_ARCH_ARM,UC_MODE_THUMB|UC_MODE_MCLASS)
                uc.ctl_set_cpu_model(UC_CPU_ARM_CORTEX_M33)
                for a in [0x20000000,0x1FFF1000,0x40007000,0x40021000]:
                    uc.mem_map(a,0x1000)
                for a in [0x1FFF1A84,0x1FFF1A8C,0x1FFF1A90]:
                    uc.mem_write(a,struct.pack('<I',uid))
                old_bdcr = (trim<<17)|0x84008301
                uc.mem_write(0x400210B0,struct.pack('<I',old_bdcr))
                observed=[]
                uc.hook_add(UC_HOOK_MEM_WRITE,lambda u,a,addr,size,value,data: observed.append((addr,size,value)))
                for payload,r in snapshots:
                    assert r[20]==1 and r[15]==0x20000001
                    for a,v in payload.items():
                        uc.mem_write(a,struct.pack('<I',v))
                    uc.reg_write(UC_ARM_REG_SP,r[13])
                    uc.reg_write(UC_ARM_REG_XPSR,r[16])
                    uc.emu_start(r[15],0,count=100)
                    assert uc.reg_read(UC_ARM_REG_PC)==0x2000000E
                if hsi_helper:
                    fs,addr={16:(1,0x1FFF1A84),24:(2,0x1FFF1A8C),48:(3,0x1FFF1A90)}[hsi_mhz]
                    assert snapshots[0][0][0x20000018]==addr
                    expected=[(0x40021008,4,(uid&0xFFFF)|(fs<<16))]
                elif item['family']=='LSI':
                    expected=[(0x400210B0,4,old_bdcr|0x04000000)]
                else:
                    selected=0x30000019|(item['LSEBYP']<<2)
                    off=old_bdcr&~1
                    expected=[(0x400210B0,4,off),(0x400210B0,4,(off&~0x3000001D)|selected)]
                assert observed==expected
                models.append(dict(name=item['name'],UID=uid,LSI_trim=trim,result='PASS'))
    reports.append(dict(name=item['name'],vectors=len(rows),time_ms_at_TS2=len(rows)*.002,
                        packets=len(packets),result='PASS'))

report=dict(result='PASS',patterns=reports,actual_byte_M33_cases=models,
            tested='activation preserved; parity/ACK framing; posted reads; final sticky status; chip fields; no per-word readbacks; CPU dataflow and no stack writes',
            ATE_compilation='NOT RUN',hardware_test='NOT RUN')
(ROOT/'validation.json').write_text(json.dumps(report,indent=2)+'\n')
print(f'PASS: {len(reports)} production PATs decoded; {len(models)} actual-byte M33 cases.')
for r in reports:
    print(f"{r['name']}: {r['time_ms_at_TS2']:.3f}ms, {r['packets']} packets")
