"""与当前时钟量产包相同的短连接/直接写，仅封装SWD事务，不运行CPU代码。"""
from pathlib import Path
from types import SimpleNamespace
from swd_wire import Pattern

ROOT = Path(__file__).resolve().parents[1]
ARGS = SimpleNamespace(swclk='PE5', swdio='PE3', timeset='TS2', ap=0, csw=0x03000002)


class ProductionPattern(Pattern):
    def memory_write(self, address, value, settle_clocks=0):
        self.write(1, 4, address, 'TAR')
        self.write(1, 12, value, 'DRW')
        if settle_clocks:
            self.idle(settle_clocks)

    def finish(self, folder):
        self.read(0, 12)
        self.read(0, 4, value=0xA0000000, mask=0xA00000B2)
        self.idle(3)
        self.lines += [' END:*01* STOP;', '}']
        (folder / (self.name + '.pat')).write_text('\n'.join(self.lines)+'\n', encoding='ascii')


def connect(name):
    p = ProductionPattern(name, 'comp_init', 'COMP fixed-route initialization, keep PE3/PE5 SWD', ARGS)
    base = (ROOT / 'tools/baseline_hsi8m.reference.txt').read_text(encoding='ascii')
    lines = base.replace('SPM_PATTERN(PCD102_DS_PA8_MCO)', f'SPM_PATTERN({name})').splitlines()
    end = next(i for i, line in enumerate(lines) if line == '// DP R 00 discard')
    p.lines = lines[:end]
    p.lines.append('// Production entry: same activation, short DP/AP setup, halt CPU without SRAM code.')
    p.read(0, 0)
    p.write(0, 0, 0x1E)
    p.write(0, 8, 0)
    p.write(0, 4, 0x50000000)
    p.read(0, 4, value=0xA0000000, mask=0xA0000000)
    p.write(1, 0, 0x03000002)
    p.memory_write(0xE000EDF0, 0xA05F0003)
    p.halted_check()
    p.memory_write(0x40021000, 0x100)  # 默认HSI8，关闭HSE/PLL，避免晶体模式占用F1/F2。
    return p
