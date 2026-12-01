"""沿PT104寄存器表的量产写法：短连接、直接配置、必要CPU加载、必要状态比较。"""
import hashlib
import json
from pathlib import Path
from types import SimpleNamespace
from swd_wire import Pattern

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'pat'
ARGS = SimpleNamespace(swclk='PE5', swdio='PE3', timeset='TS2', ap=0, csw=0x03000002)
PLL_WAIT_US = 656
HSE_WAIT_US = 656
CPU_WAIT_US = 1000
HSI_WORDS = [0x68014805, 0x4A05B289, 0x48054311, 0xE7FE6001, 0xE7FEE7FE]
RMW_WORDS = [0x68014805, 0x43914A05, 0x43114A05, 0xE7FE6001, 0xE7FEE7FE]


class ProductionPattern(Pattern):
    def memory_write(self, address, value, settle_clocks=0):
        # 沿原PT104：每笔TAR+DRW，保留每个ACK，不为每个写单独读RDBUFF。
        self.write(1, 4, address, 'TAR')
        self.write(1, 12, value, 'DRW')
        if settle_clocks:
            self.idle(settle_clocks)

    def core_write(self, selector, value):
        # 核心已停住；相邻SWD事务的时间远长于普通核心寄存器传输。
        self.memory_write(0xE000EDF8, value)
        self.memory_write(0xE000EDF4, 0x10000 | selector)

    def finish(self, folder):
        self.read(0, 12)  # 收尾提交AP写；后续CTRL/STAT比较错误位，不把ACK当全部执行成功。
        self.read(0, 4, value=0xA0000000, mask=0xA00000B2)
        self.idle(3)
        self.lines += [' END:*01* STOP;', '}']
        path = folder / (self.name + '.pat')
        path.write_bytes(('\n'.join(self.lines) + '\n').encode('ascii'))


def connect(name):
    p = ProductionPattern(name, 'production_clock', 'PT104-style production clock test', ARGS)
    # 只保留已验证的激活波形，不带完整HSI/MCO成品前缀，不改换向和ACK相位。
    base = (ROOT / 'tools/baseline_hsi8m.reference.txt').read_text(encoding='ascii')
    lines = base.replace('SPM_PATTERN(PCD102_DS_PA8_MCO)', f'SPM_PATTERN({name})').splitlines()
    end = next(i for i, line in enumerate(lines) if line == '// DP R 00 discard')
    p.lines = lines[:end]
    p.lines.append('// Production entry: DPIDR read, debug power, AP setup, core halt. No fixed 4096-clock wait.')
    p.read(0, 0)  # 连接读ID，数据不套用M4的固定ID期望。
    p.write(0, 0, 0x1E)
    p.write(0, 8, 0)
    p.write(0, 4, 0x50000000)
    p.read(0, 4, value=0xA0000000, mask=0xA0000000)
    p.write(1, 0, 0x03000002)
    p.memory_write(0xE000EDF0, 0xA05F0003)
    p.halted_check()
    p.memory_write(0x40021000, 0x100)  # 独立上电默认HSI8；PLL/HSE关闭后再配目标。
    return p


def gpio_output(p, source, divider):
    # 沿例程先配时钟/AF、最后MODER；不会先输出一个不需要的HSI波形。
    pre = 0xE if divider == 128 else 0
    p.memory_write(0x40021014, (pre << 28) | (source << 24))
    for address, value in [(0x40021074, 1), (0x48000004, 0), (0x4800000C, 0),
                           (0x48000008, 0x30000), (0x48000020, 0), (0x48000000, 0xFFFEFFFF)]:
        p.memory_write(address, value)


def prepare_cpu(p, words):
    p.lines.append('// Load only required CPU words, no per-word readback.')
    for i, word in enumerate(words):
        p.memory_write(0x20000000+i*4, word)
    # M33空NM适配：一次准备有效执行环境，程序无栈访问。
    p.core_write(20, 1)
    p.core_write(13, 0x20008000)
    p.core_write(16, 0x01000000)


def run_cpu(p, constants):
    for offset, value in zip([0x18, 0x1C, 0x20], constants):
        p.memory_write(0x20000000+offset, value)
    p.core_write(15, 0x20000001)
    p.memory_write(0xE000EDF0, 0xA05F0001)
    p.idle(CPU_WAIT_US // 2)  # PT104原短程序等待1000us。
    p.memory_write(0xE000EDF0, 0xA05F0003)
    p.halted_check()


def hsi(p, mhz):
    if mhz == 8:
        return  # 保留上电Trim，不搬UID8。
    fs, uid = {16:(1,0x1FFF1A84), 24:(2,0x1FFF1A8C), 48:(3,0x1FFF1A90)}[mhz]
    prepare_cpu(p, HSI_WORDS)
    run_cpu(p, [uid, fs << 16, 0x40021008])
    p.memory_read(0x40021008, value=fs << 16, mask=0x30000)


def build():
    OUT.mkdir(exist_ok=True)
    entries = []

    def finish(p, family, target, divider, **extra):
        p.finish(OUT)
        path = OUT / (p.name + '.pat')
        entries.append(dict(name=p.name, file=path.name, family=family, output='PA8 AF0 MCO2',
                            divider=divider, target_Hz=target,
                            sha256=hashlib.sha256(path.read_bytes()).hexdigest(), **extra))

    for mhz in [8, 16, 24, 48]:
        p = connect(f'PCD102_HSI{mhz}M_PA8_AUTO')
        hsi(p, mhz)
        gpio_output(p, 2, 128)
        p.memory_read(0x40021000, value=0x500, mask=0x500)
        finish(p, 'HSI', mhz*1_000_000/128, 128, source_MHz=mhz)

    for bypass, suffix in [(1, 'BYPASS'), (0, 'XTAL')]:
        p = connect(f'PCD102_HSE_{suffix}_PA8')
        # 与PT104一样，关闭态后直接写BYP及ON，固定WAIT656us。
        cr = 0x10100 | (bypass << 18)
        p.memory_write(0x40021000, cr)
        p.idle(HSE_WAIT_US // 2)
        gpio_output(p, 3, 128)
        p.memory_read(0x40021000, value=cr | 0x20000, mask=0x70100)
        finish(p, 'HSE', None, 128, HSEBYP=bypass, target_formula='actual HSE Hz /128')

    p = connect('PCD102_LSI_PA8')
    p.memory_write(0x4002108C, 0x200)
    p.memory_write(0x40007000, 0x02000100)  # POR已知配置：保留HSION_CTRL=1，开DBP。
    prepare_cpu(p, RMW_WORDS)
    run_cpu(p, [0x400210B0, 0, 0x04000000])  # 只置LSION，保留每颗已加载的LSI Trim。
    gpio_output(p, 5, 1)
    p.memory_read(0x400210B0, value=0x0C000000, mask=0x0C010000)
    finish(p, 'LSI', 32768, 1)

    for bypass, suffix in [(1, 'BYPASS'), (0, 'XTAL')]:
        p = connect(f'PCD102_LSE_{suffix}_PA8')
        p.memory_write(0x4002108C, 0x200)
        p.memory_write(0x40007000, 0x02000100)
        prepare_cpu(p, RMW_WORDS)
        run_cpu(p, [0x400210B0, 1, 0])
        p.memory_read(0x400210B0, value=0, mask=3)  # BYP更改前ON/RDY都为0。
        selected = 0x30000019 | (bypass << 2)      # PT104：RDYSEL=11、DRV=11、ON=1。
        run_cpu(p, [0x400210B0, 0x3000001D, selected])
        gpio_output(p, 6, 1)
        p.memory_read(0x400210B0, value=selected, mask=0x3001001D)
        finish(p, 'LSE', 32768, 1, LSEBYP=bypass)

    choices = [('HSI4_X10', 'HSI', 8, 2, 10), ('HSI8_X3', 'HSI', 8, 1, 3),
               ('HSI16_X12', 'HSI', 16, 1, 12), ('HSE15_X2', 'HSE', 15, 1, 2),
               ('HSE12_X16', 'HSE', 12, 1, 16)]
    for suffix, source, mhz, prediv, mul in choices:
        p = connect(f'PCD102_PLL_{suffix}_PA8')
        out_mhz = mhz/prediv*mul
        boost = out_mhz == 192
        if boost:
            p.memory_write(0x4002108C, 0x200)
            # 独立上电的已知配置直接写；不是对任意运行PWR状态做读改写。
            p.memory_write(0x40007000, 0x02010000)
            p.memory_read(0x40007000, value=0x02010000, mask=0x02010000)
        if source == 'HSI':
            hsi(p, mhz)
        cfg = ((prediv == 2) << 16) | ((mul-2) << 2) | (source == 'HSE')
        p.memory_write(0x40021024, cfg)
        cr = 0x01000100 | (0x50000 if source == 'HSE' else 0)
        # PT104 HSE PLL块即一次开HSEBYP/HSEON/PLLON，共用656us等待。
        p.memory_write(0x40021000, cr)
        p.idle(PLL_WAIT_US // 2)
        ready_mask = 0x03070500 if source == 'HSE' else 0x03000500
        ready = 0x03000500 | (0x70000 if source == 'HSE' else 0)
        p.memory_read(0x40021000, value=ready, mask=ready_mask)
        gpio_output(p, 4, 128)
        p.memory_read(0x40021000, value=ready, mask=ready_mask)
        finish(p, 'PLL', out_mhz*1_000_000/128, 128, source=source, source_MHz=mhz,
               predivider=prediv, multiplier=mul, PLL_output_MHz=out_mhz, PLLCFGR1=cfg,
               boost=boost, HSEBYP=1 if source == 'HSE' else None)

    (ROOT / 'manifest.json').write_text(json.dumps(dict(
        production_priority='PT104 reference write flow; remove agent-added debug readbacks and long waits',
        configuration=vars(ARGS), period_ns=2000, requires_independent_POR_HSI8=True,
        power_default='PWR_CR1 writable POR bits: HSION_CTRL bit25=1, MR_VSEL bit16=0, other writable fields=0',
        PLL_wait_us=PLL_WAIT_US, HSE_wait_us=HSE_WAIT_US, CPU_helper_wait_us=CPU_WAIT_US,
        LSI_extra_wait_us=0, LSE_extra_wait_us=0, patterns=entries,
        ATE_compilation='NOT RUN', hardware_test='NOT RUN'), indent=2) + '\n')
    print(f'Generated {len(entries)} production clock PATs.')


if __name__ == '__main__':
    build()
