"""将冻结 V01_03 的慢时序转换为 TS2 低电平延长，不改 SWD 数据与判定。

PE5 必须继续使用现有 RZ。RPT 的是无时钟低电平，而不是出脉冲向量。
运行：python -B -X utf8 tools/build_check.py
"""
import hashlib
import importlib.util
import itertools
import json
import re
import shutil
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BASE = ROOT.parent / 'SWD_RCC_CONT_V01_03_20261102'
PAT = ROOT / 'pat'
BUILD = Path('D:/Codex/KEIL/_codex_build/rcc_ts2_rpt_20261124')
ROW = re.compile(r'\s*(?:(\w+):)?\*([01HLXK]{2})\*([^;]*);.*')
sys.path.insert(0, str(BASE / 'tools'))
from check_wire import decode, expand, memory_trace
from timing import expand_timed, PERIOD_NS
from check import EXPECTED, frequency, replay


def convert(text):
    """慢区每个脉冲前低电平 9×2us，再发原来的 1×2us RZ 脉冲。"""
    output = []
    active = None
    for line in text.splitlines():
        match = ROW.fullmatch(line)
        if not match:
            if line.lstrip().startswith('//') and ('TS3' in line or 'slow' in line.lower()):
                output.append('// V01_04: TS2 only; low-hold RPT 9 before each slow RZ pulse.')
            else:
                output.append(line)
            continue
        label, symbols, suffix = match.groups()
        timeset = re.search(r'\bTS\d+\b', suffix)
        if timeset:
            active = timeset[0]
        if active != 'TS3':
            output.append(line)
            continue
        repeat = re.search(r'\bRPT\s+(\d+)\b', suffix)
        count = int(repeat[1]) if repeat else 1
        if symbols[0] == '0':
            # START/STOP 无有效 SWCLK，保持原来的总时长和唯一标签。
            if label == 'START':
                output += ['START:*00* TS2;', ' *00* RPT 9;']
            elif label == 'END':
                output += [f' *{symbols}* RPT 9;', f'END:*{symbols}* STOP;']
            else:
                assert not label
                output.append(f' *{symbols}* RPT {count * 10};')
            continue
        assert not label, 'Unexpected labelled pulse; review before converting'
        # 输入阶段只释放 SWDIO，不在没有时钟的保持向量上重复比较 ACK/数据。
        hold = symbols[1] if symbols[1] in '01' else 'X'
        for _ in range(count):
            output += [f' *0{hold}* RPT 9;', f' *{symbols}*;']
    result = '\n'.join(output) + '\n'
    assert 'TS3' not in result
    return result


def prove_waveform(old_text, new_text):
    """独立从实际向量提取 RZ 脉冲，核对所有位/比较及慢区脉冲间隔。"""
    old_timed = expand_timed(old_text)
    _, new_rows = expand(new_text)
    old_pulses = [(s, ts) for s, ts in old_timed if s[0] == '1']
    new_pulses = [(s, index) for index, s in enumerate(new_rows) if s[0] == '1']
    assert [s for s, _ in old_pulses] == [s for s, _ in new_pulses]
    # 输入低保持向量禁止 H/L 比较；不能插入额外有效 SWCLK。
    assert all(s in {'00', '01', '0X'} for s in new_rows if s[0] == '0')
    for index, ((symbols, ts), (_, pos)) in enumerate(zip(old_pulses, new_pulses)):
        if ts == 'TS3':
            hold = symbols[1] if symbols[1] in '01' else 'X'
            assert new_rows[pos - 9:pos] == ['0' + hold] * 9
            if index:
                assert pos - new_pulses[index - 1][1] >= 10
    assert len(new_rows) * 2000 == sum(PERIOD_NS[ts] for _, ts in old_timed)
    # 无时钟行不会让 SWD 状态机前进，交给既有解码器解出实际时钟上的事务。
    edge_text = 'HEADER\nPE5,PE3;\nSPM_PATTERN(edge) {\n*00* TS2;\n'
    edge_text += ''.join(f'*{s}*;\n' for s, _ in new_pulses)
    edge_text += '*01* STOP;\n}\n'
    _, _, old_packets = decode(old_text)
    _, _, new_packets = decode(edge_text)
    assert new_packets == old_packets, 'Request, write parity, ACK or read comparison changed'
    return new_rows, new_packets


def main():
    PAT.mkdir(exist_ok=True)
    reports, traces = [], {}
    for old in sorted((BASE / 'pat').glob('*.pat')):
        old_text = old.read_text(encoding='ascii')
        if old.stem == 'PCD102_RCC_INIT':
            data = old.read_bytes()
        else:
            data = convert(old_text).encode('ascii')
        path = PAT / old.name
        path.write_bytes(data)
        new_text = data.decode('ascii')
        rows, packets = prove_waveform(old_text, new_text)
        trace, captures = memory_trace(packets, 0x03000002)
        assert not captures
        if old.stem != 'PCD102_RCC_INIT':
            cfg1, cfg2, hz = EXPECTED[old.stem]
            assert [(o['address'], o['value']) for o in trace if o['op'] == 'write'] == [
                (0x40021014, 0), (0x40021018, cfg2), (0x40021014, cfg1)]
        else:
            assert data == old.read_bytes()
            hz = None
        traces[old.stem] = trace
        reports.append(dict(name=old.stem, file=old.name,
                            sha256=hashlib.sha256(data).hexdigest(),
                            expanded_TS2_vectors=len(rows), nominal_ms=len(rows) * .002,
                            SWCLK_pulses=sum(s[0] == '1' for s in rows),
                            instructions=sum(bool(ROW.fullmatch(line)) for line in new_text.splitlines()),
                            target_Hz=hz))
    assert len(reports) == 7
    initial = {o['address']:o['value'] for o in traces['PCD102_RCC_INIT'] if o['op'] == 'write'}
    initial.update({0x40021000:0x500, 0x40021008:0x31357, 0xE000EDF0:0x20001})
    names = list(EXPECTED)
    for first, second in itertools.product(names, repeat=2):
        state = dict(initial)
        replay(state, traces[first])
        replay(state, traces[second])
        assert frequency(state) == EXPECTED[second][2]
    for order in itertools.permutations(names):
        state = dict(initial)
        for name in order:
            replay(state, traces[name])
            assert frequency(state) == EXPECTED[name][2]
    for name in names:
        state = dict(initial)
        for _ in range(10):
            replay(state, traces[name])
            assert frequency(state) == EXPECTED[name][2]

    summary = dict(version='V01_04_TS2_RPT_20261124', source=str(BASE),
                   patterns=reports, timeset_period_ns={'TS2':2000},
                   slow_waveform='9 TS2 periods with PE5=0, then 1 original RZ pulse; no TS3',
                   total_ms=sum(r['nominal_ms'] for r in reports),
                   status='SOFTWARE_CHECK_PASS', hardware_test='NOT_RUN',
                   pulse_stream_and_protocol_unchanged=True, INIT_byte_identical=True,
                   directed_transitions=36, permutations=720, repeats_per_case=10,
                   limits='Digital replay does not model real AP WAIT, device clock synchronizers or ATE waveform')
    (ROOT / 'VALIDATION.json').write_text(json.dumps(summary, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')

    # 原生编译在独立构建目录执行，不把其他产品 pin.dec 交付为当前机台配置。
    craft_pat = BUILD / 'PAT'
    craft_pat.mkdir(parents=True, exist_ok=True)
    for path in PAT.glob('*.pat'):
        shutil.copy2(path, craft_pat / path.name)
    shutil.copy2('D:/Codex/KEIL/_codex_build/adc_all50_gen_20261103/craft_validation/PAT/pin.dec', craft_pat / 'pin.dec')
    compiler_path = 'D:/Codex/MCU/MCU_Workbench/tools/chroma_compiler.py'
    spec = importlib.util.spec_from_file_location('chroma_readonly_compiler', compiler_path)
    compiler = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(compiler)
    env = compiler.build_env('D:/Codex/MCU/MCU_Workbench/toolchains/chroma/craft')
    stages = [compiler.compile_dec(str(craft_pat), env),
              compiler.compile_pat(str(BUILD), str(craft_pat), env)]
    native = dict(status='PASS' if all(s['ok'] for s in stages) else 'FAIL', stages=stages,
                  PLN_compiled=False, hardware_tested=False,
                  pin_dec='Existing local CP_5S declaration, compile fixture only; use actual station pin.dec')
    (ROOT / 'CRAFT_VALIDATION.json').write_text(json.dumps(native, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    assert native['status'] == 'PASS', native

    runtime_lines = '\n'.join(f"  {r['name']}: {r['expanded_TS2_vectors']} 周期，{r['nominal_ms']:.3f} ms" for r in reports)
    readme = f'''PCD102 RCC V01_04 — 只用现有 TS2，通过低电平 RPT 实现慢速访问
日期：2026-11-24；状态：实际位流检查、连续切换数字回放、CRAFT DEC/PAT 编译通过；机台待验证。

本次来源
  用户报告 V01_03 现场再次不能连续跑，输出一直保持其所述的 PCLK1 DIV8 值。
  实际当前文件/首错 offset 未取得，不能认定已证实是 TS3 配置或某个 ACK 原因。
  用户要求不新增 TS3、直接使用现有 TS2，故另发本包，旧版不覆盖。

直接使用
  1. 将本包 pat 目录全部 7 份同名 PAT 替换到机台程序并重新编译/加载。
  2. 保留已有 TS2=2us、PE5=SWCLK/RZ、PE3=SWDIO/NRZ 及已通过的 marker。
     不需要 TS3，不需要改变 TS2 周期。pin.dec 继续使用实际机台版本。
  3. 首次上电按原条件 HSI8，执行 PCD102_RCC_INIT 一次。
  4. 六份模式 PAT 任意次序连续调用、重复调用；每次 PAT 结束后测量 PA8。
     中间不复位、不上下电、不再次 INIT。保留 SWD 的数字通路。
  5. 运行失败后不要把后续维持的旧频率判为新档位结果；保留首个 FAIL PAT/offset。

RPT 怎样起作用
  不能把 *10* RPT 10 当成降速：RZ 下这是连续 10 个时钟。
  本版把原 TS3 慢区的每个时钟改为：
     *00* RPT 9;   // 先保持 SWCLK=0 共18us，SWDIO按需要驱动0/1或释放X
     *10*;         // 再用原 TS2 发1个RZ脉冲；此行仍2us
  因此慢区有效时钟间隔20us，即约50kHz，脉冲高宽仍沿用现有TS2。
  ACK/读数据的保持行使用 *0X* RPT 9，比较只留在原有效脉冲行。
  这是同一TS2上的脉冲间隔延长，波形与原TS3的50%高宽不同，不能继承原版机台PASS。

连续切换
  每条模式从慢速入口写 CFGR1=0，恢复 HCLK/1，随后明确写本项 CFGR2/CFGR1。
  HCLK/512 配置后，后续读回和DP状态检查同样使用低电平延长。
  其他部分保留原500kHz。INIT逐字节保持V01_03，只有INIT运行CPU搬HSI48 Trim。
  测量期间保持实际被测分频；下一条自身恢复，不能提前恢复后再测量。

目标与判限
  HCLK_DIV512：93750Hz，沿原±1%。其余五档：187500Hz，沿原±1%。
  PAT名称/寄存器值/ACK/写奇偶/读回比较/AP posted-read含义不变。
  名称没有 PCLK1_DIV8 的独立项；用户描述的状态暂按现场原话记录，不擅自解释。

运行时间（实际RPT展开，每周期TS2=2us）
{runtime_lines}
  一次INIT加六档合计：{summary['total_ms']:.3f} ms。
  不含上下电、继电器切换、ATE测频窗口和机台调用开销。

证据与边界
  VALIDATION.json：实际脉冲位流与V01_03一致、ACK/Parity/读回保留、慢区低保持逐脉冲检查；
  36种有向切换、720种六档排列、每档10次重复的寄存器/测频数字回放通过。
  CRAFT_VALIDATION.json：7份原生PAT及本地编译用DEC通过；未编完整机台PLN。
  未模拟真实AHB同步器或WAIT，尚未获得本版机台结果，不能保证现场一定通过。
'''
    (ROOT / 'README.txt').write_text(readme, encoding='utf-8')
    files = sorted(p for p in ROOT.rglob('*') if p.is_file() and '__pycache__' not in p.parts and p.name != 'SHA256SUMS.txt')
    (ROOT / 'SHA256SUMS.txt').write_text(''.join(hashlib.sha256(p.read_bytes()).hexdigest() + '  ' + p.relative_to(ROOT).as_posix() + '\n' for p in files), encoding='utf-8')
    files.append(ROOT / 'SHA256SUMS.txt')
    archive = ROOT.with_suffix('.zip')
    with zipfile.ZipFile(archive, 'w', zipfile.ZIP_DEFLATED) as zipped:
        for path in files:
            zipped.write(path, ROOT.name + '/' + path.relative_to(ROOT).as_posix())
    with zipfile.ZipFile(archive) as zipped:
        assert zipped.testzip() is None
        for path in files:
            assert zipped.read(ROOT.name + '/' + path.relative_to(ROOT).as_posix()) == path.read_bytes()
    print(json.dumps(dict(result='PASS', native_compile=native['status'], patterns=reports,
                          total_ms=summary['total_ms'], zip=str(archive)), ensure_ascii=False, indent=2))


if __name__ == '__main__':
    main()
