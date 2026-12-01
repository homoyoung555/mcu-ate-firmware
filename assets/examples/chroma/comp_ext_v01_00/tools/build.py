"""六COMP外部输入/硬件OUT固定组合；不运行CPU，不把PAD当任意GPIO。

INPSEL0/1/2到IOMUX VINP0/1/2由用户于2026-11-02明确确认。
每条PAT固定INP/INM/OUT，不接收选择参数。内部源及窗口另核实。
"""
import hashlib
import json
import re
from pathlib import Path
from production_wire import ARGS, ProductionPattern, connect

ROOT = Path(__file__).resolve().parents[1]
WORK = Path('D:/Codex/KEIL')
OUT = ROOT / 'pat'
GPIO = {p: 0x48000000 + n * 0x400 for n, p in enumerate('ABCDEF')}
ANALOG = {'B': 0xFFFFFFFF, 'C': 0xFFFFFFFF, 'D': 0xFFFFFFFF, 'F': 0x3FFFF}


def pin_normalize(pin):
    pin = pin.split('-')[0]
    return pin[:2] + str(int(pin[2:]))


def mapping():
    """读取已审阅IOMUX逐单元格文本，AF列L..AA对应AF0..15。"""
    text = (WORK / '_codex_build/pcd102_material_audit/pcd102_iomux_v1.7.4.xlsx.txt').read_text(encoding='utf-8')
    positive, negative, outputs = {}, {}, []
    for line in text.splitlines():
        if not line.startswith('IOMUX!R'):
            continue
        row = int(re.match(r'IOMUX!R(\d+):', line)[1])
        cells = dict(re.findall(r'\b([A-Z]+)\d+=([^|]+)', line))
        cells = {k: v.strip() for k, v in cells.items()}
        if 'K' not in cells or not re.fullmatch(r'P[A-F]\d+(?:-WKUP)?', cells['K']):
            continue
        pin = pin_normalize(cells['K'])
        for n, channel in re.findall(r'COMP([1-6])_VINP([012])', cells.get('AD', '')):
            positive[int(n), int(channel)] = pin
        for n in re.findall(r'COMP([1-6])_VINN\b', cells.get('AD', '')):
            negative[int(n)] = pin
        for af, col in enumerate(['L','M','N','O','P','Q','R','S','T','U','V','W','X','Y','Z','AA']):
            for n in re.findall(r'COMP([1-6])_OUT\b', cells.get(col, '')):
                outputs.append(dict(comp=int(n), pin=pin, af=af, row=row, column=col))
    assert len(positive) == 18 and len(negative) == 6 and len(outputs) == 26
    return positive, negative, outputs


def build():
    positive, negative, outputs = mapping()
    entries, cases = [], []
    old_files = []
    case_ids = {}
    if (ROOT / 'manifest.json').exists():
        old_entries = json.loads((ROOT / 'manifest.json').read_text(encoding='utf-8'))['patterns']
        old_files = [e['file'] for e in old_entries]
        for e in old_entries:
            if 'case_number' in e:
                key = f"{e['comp']}:{e['INPSEL']}:{e['INNSEL']}:{e['OUT']}:{e['AF']}"
                case_ids[key] = e['case_number']
    if (ROOT / 'CASE_IDS.json').exists():
        case_ids.update(json.loads((ROOT / 'CASE_IDS.json').read_text(encoding='utf-8')))
    case_numbers = {n: 0 for n in range(1, 7)}
    for key, number in case_ids.items():
        comp = int(key.split(':')[0])
        case_numbers[comp] = max(case_numbers[comp], number)

    def save(p, **details):
        p.finish(OUT)
        path = OUT / (p.name + '.pat')
        entries.append(dict(name=p.name, file=path.name,
                            sha256=hashlib.sha256(path.read_bytes()).hexdigest(), **details))

    p = connect('PCD102_COMP_EXT_INIT')
    p.lines.append('// Independent POR/default HSI8. CPU stays halted; PE3/PE5 SWD retained.')
    p.memory_write(0x40021074, 0x3F)
    p.memory_write(0x4002108C, 0x01000000)  # COMPEN，非OPAEN。
    p.memory_read(GPIO['F'], value=3, mask=3)
    p.memory_read(GPIO['F'] + 0x0C, value=0, mask=3)
    for port in 'ABCDF':
        base = GPIO[port]
        p.memory_write(base + 0x0C, 0)
        p.memory_write(base, ANALOG.get(port, 0xFFFFFFFF))
        if port != 'A':
            p.memory_write(base + 4, 0)   # 推挽；输入仍模拟。
    for comp in range(1, 7):
        base = 0x40016C00 + (comp - 1) * 16
        p.memory_write(base, 0)
        p.memory_write(base + 4, 0)       # 关闭数字滤波。
    save(p, role='init_once')

    for route in sorted(outputs, key=lambda r: (r['comp'], r['pin'], r['af'])):
        comp = route['comp']
        for channel in range(3):
            pin, af = route['pin'], route['af']
            inp, inm = positive[comp, channel], negative[comp]
            assert len({inp, inm, pin}) == 3
            assert pin not in ['PE3', 'PE5', 'PF0']
            key = f'{comp}:{channel}:0:{pin}:{af}'
            if key not in case_ids:
                case_numbers[comp] += 1
                case_ids[key] = case_numbers[comp]
            case_number = case_ids[key]
            name = f'PCD102_COMP{comp}_CASE{case_number}'
            p = ProductionPattern(name, 'comp_fixed', f'COMP{comp}: INP {inp}, INM {inm}, OUT {pin} AF{af}; INIT required', ARGS)
            # 每条自己包含全部固定选择，先关闭旧模块；支持任意已提供组合之间切换。
            for n in range(6):
                p.memory_write(0x40016C00 + n * 16, 0)
            for port, mode in ANALOG.items():
                p.memory_write(GPIO[port], mode)  # 先解除全部候选OUT的AF。
            port, number = pin[1], int(pin[2:])
            base = GPIO[port]
            p.memory_write(base + (0x20 if number < 8 else 0x24), af << (4 * (number % 8)))
            p.memory_write(base + 8, 3 << (number * 2))  # 高速GPIO，外部负载/延迟由ATE适配。
            mode = (ANALOG[port] & ~(3 << (number * 2))) | (2 << (number * 2))
            p.memory_write(base, mode)
            value = (channel << 8) | 1
            p.memory_write(0x40016C00 + (comp - 1) * 16, value)
            # 高速/非反相/无迟滞/无消隐/窗口关闭/INNSEL00；LOCK保持0。
            mask = 0xA00DFF19 if comp % 2 else 0xA005FF19
            p.memory_read(0x40016C00 + (comp - 1) * 16, value=value, mask=mask)
            save(p, role='fixed_external', comp=comp, case_number=case_number, INPSEL=channel, INNSEL=0,
                 INP=inp, INM=inm, OUT=pin, AF=af, CSR=value,
                 iomux_cell=f"{route['column']}{route['row']}")
            cases.append(f'{name} | CASE{case_number} | {inp} (VINP{channel}, INPSEL={channel}) | {inm} (VINN, INNSEL=0) | {pin} | AF{af}')
    manifest = dict(target='PCD102/PY32F430', configuration=vars(ARGS), period_ns=2000,
                    CPU_program=False, dynamic_SWD_parameter_selection=False,
                    coverage='18 external INP inputs x each same-instance legal OUT, INNSEL00 external VINN',
                    external_mode_count=78, output_routes=26,
                    user_confirmation='2026-11-02 INPSEL0/1/2 maps to current IOMUX VINP0/1/2; fixed SWD patterns',
                    patterns=entries, ATE_compilation='NOT RUN', hardware_test='NOT RUN')
    (ROOT / 'manifest.json').write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    (ROOT / 'CASE_IDS.json').write_text(json.dumps(case_ids, indent=2) + '\n', encoding='utf-8')
    case_table = 'PAT名称 | CASE编号 | INP引脚 | INM引脚 | OUT引脚 | OUT复用\n' + '\n'.join(cases)
    (ROOT / 'PIN_PATTERN_MAP.txt').write_text(case_table + '\n', encoding='utf-8')
    readme = ROOT / 'README.txt'
    if readme.exists():
        text = readme.read_text(encoding='utf-8')
        text = re.sub(r'\n*\[CASE_MAP_BEGIN\].*?\[CASE_MAP_END\]\n*', '', text, flags=re.S)
        readme.write_text(text.rstrip() + '\n\n[CASE_MAP_BEGIN]\n' + case_table + '\n[CASE_MAP_END]\n', encoding='utf-8')
    # 仅清除本包上一份manifest登记、已被改名的PAT；不触碰其他目录/未登记文件。
    active = {e['file'] for e in entries}
    for filename in set(old_files) - active:
        target = (OUT / filename).resolve()
        assert target.parent == OUT.resolve() and target.suffix == '.pat' and target.name.startswith('PCD102_C')
        target.unlink()
    sources = [WORK / 'PCD102/03_芯片资料/pcd102_iomux_v1.7.4.xlsx',
               WORK / 'PCD102/03_芯片资料/PCD102 寄存器列表.xlsx',
               WORK / 'PCD102/03_芯片资料/PCD102 CP 测试SPEC.xlsx']
    (ROOT / 'SOURCES.json').write_text(json.dumps([dict(path=str(f), sha256=hashlib.sha256(f.read_bytes()).hexdigest()) for f in sources], ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    print('Generated INIT + 78 fixed external COMP PATs; 26 legal OUT routes.')


if __name__ == '__main__':
    build()
