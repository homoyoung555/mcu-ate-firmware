"""Build staged Chroma SWD debug PATs. Never talks to a probe or an ATE.

Wire-to-vector phase convention matches the user-provided PT104 Chroma examples.
Core and AP policy is explicit here; the PT104 reset/halt/peripheral setup is not copied.
"""
import argparse
import csv
import hashlib
import json
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DHCSR, DCRSR, DCRDR, DEMCR = 0xE000EDF0, 0xE000EDF4, 0xE000EDF8, 0xE000EDFC
HALTED, REGRDY, RESET = 1 << 17, 1 << 16, 1 << 25
RAM_CODE, RAM_MARK, RAM_MAGIC = 0x2000B000, 0x2000B100, 0x33A55A33


class Pattern:
    def __init__(self, name, phase, purpose, args):
        assert len(name) <= 32
        self.name, self.phase, self.purpose, self.args = name, phase, purpose, args
        self.lines = [f'SET_DEC_FILE "pin.dec"\n\nHEADER\n\n{args.swclk},{args.swdio};\n',
                      f'SPM_PATTERN({name}) {{',
                      f'// {purpose}', f'START:*00* {args.timeset};']
        self.packets, self.captures, self.memory_ops = [], [], []
        self.capture_count = 0
        self.idle(8)

    def row(self, symbol, repeat=1):
        assert symbol in '01HLXK' and repeat >= 1
        self.lines.append(f' *1{symbol}*' + (f' RPT {repeat};' if repeat > 1 else ';'))

    def idle(self, clocks):
        self.row('0', clocks)

    def request(self, ap, read, offset):
        bits = [1, ap, read, (offset >> 2) & 1, (offset >> 3) & 1]
        bits += [sum(bits[1:]) & 1, 0, 1]
        for bit in bits:
            self.row(str(bit))
        # Chroma TS sampling convention: same HLL alignment as the verified PT104 PAT.
        self.row('H')
        self.row('L', 2)

    def write(self, ap, offset, value, note=''):
        self.lines.append(f'// {"AP" if ap else "DP"} W {offset:02X} {value:08X} {note}')
        self.request(ap, 0, offset)
        self.row('X')
        self.row('0')
        for i in range(32):
            self.row(str((value >> i) & 1))
        self.row(str(value.bit_count() & 1))
        self.idle(3)
        self.packets.append(dict(ap=ap, read=0, offset=offset, value=value))

    def read(self, ap, offset, name=None, value=0, mask=0, address=None):
        self.lines.append(f'// {"AP" if ap else "DP"} R {offset:02X} {name or "discard"}')
        self.request(ap, 1, offset)
        if name:
            word = len(self.captures)
            self.lines.append(f'cap_{word:02d}:*1K*; // D0; chronological capture is LSB first')
            for i in range(1, 32):
                self.row('K')
            self.row('K')  # Actual returned data parity is captured, not guessed.
            self.captures.append(dict(name=name, address=address, word=word,
                                      start_bit=self.capture_count,
                                      parity_bit=self.capture_count + 32))
            self.capture_count += 33
            symbols = 'K' * 33
        else:
            symbols = ''.join(('H' if value & (1 << i) else 'L') if mask & (1 << i)
                              else 'X' for i in range(32))
            symbols += ('H' if value.bit_count() & 1 else 'L') if mask == 0xFFFFFFFF else 'X'
            for ch in symbols:
                self.row(ch)
        self.row('X')
        self.idle(3)
        self.packets.append(dict(ap=ap, read=1, offset=offset, symbols=symbols,
                                 capture=name, value=value, mask=mask))

    def select(self, bank=0):
        self.write(0, 8, (self.args.ap << 24) | bank)

    def ap_read(self, offset, name=None, value=0, mask=0):
        # ADIv5 posted read. The AP transfer's data is stale; RDBUFF returns the requested word.
        self.read(1, offset)
        self.idle(8)
        self.read(0, 12, name, value, mask)

    def memory_read(self, address, name=None, value=0, mask=0):
        self.write(1, 4, address, 'TAR')
        self.ap_read(12, name, value, mask)
        if name:
            self.captures[-1]['address'] = address
        self.memory_ops.append(dict(op='read', address=address, capture=name, value=value, mask=mask))

    def memory_write(self, address, value, settle_clocks=0):
        self.write(1, 4, address, 'TAR')
        self.write(1, 12, value, 'DRW')
        if settle_clocks:
            self.idle(settle_clocks)
        # Drain/check the posted write; OK ACK on the AP request alone is insufficient.
        self.read(0, 12)
        self.memory_ops.append(dict(op='write', address=address, value=value))

    def halted_check(self, ready=False):
        mask = HALTED | 1 | (REGRDY if ready else 0)
        self.memory_read(DHCSR, value=mask, mask=mask)

    def core_read(self, selector, name=None, value=0, mask=0):
        self.halted_check()
        self.memory_write(DCRSR, selector)
        self.idle(64)
        self.halted_check(ready=True)
        self.memory_read(DCRDR, name, value, mask)

    def core_write(self, selector, value):
        self.halted_check()
        self.memory_write(DCRDR, value)
        self.memory_write(DCRSR, 0x10000 | selector)
        self.idle(64)
        self.halted_check(ready=True)

    def finish(self, folder):
        self.idle(53)
        self.lines += [' END:*01* STOP;', '}']
        data = ('\n'.join(self.lines) + '\n').encode('gb18030')
        path = folder / (self.name + '.pat')
        path.write_bytes(data)
        return dict(name=self.name, file=path.name, phase=self.phase, purpose=self.purpose,
                    pins=[self.args.swclk, self.args.swdio], timeset=self.args.timeset,
                    capture_bits=self.capture_count, captures=self.captures,
                    packets=self.packets, memory_ops=self.memory_ops,
                    sha256=hashlib.sha256(data).hexdigest())


def build(args):
    folder = Path(args.out)
    folder.mkdir(parents=True, exist_ok=True)
    patterns = []

    def make(name, phase, purpose):
        p = Pattern(name, phase, purpose, args)
        patterns.append(p)
        return p

    p = make('M33_00_LINK_CAP', 'attach', 'SWJ line reset / DPIDR capture; no target reset or CPU halt')
    p.row('1', 60)
    for i in range(16):
        p.row(str((0xE79E >> i) & 1))
    p.row('1', 60)
    p.idle(8)
    p.read(0, 0, 'DPIDR')

    p = make('M33_01_DP_POWER', 'attach', 'Capture old CTRL/STAT, clear DP sticky errors, request debug/system power')
    p.write(0, 8, 0, 'SELECT: force DPBANKSEL=0 before accessing CTRL/STAT')
    p.read(0, 4, 'CTRL_STAT_BEFORE')
    p.write(0, 0, 0x1E, 'ABORT: clear sticky flags only; no target reset')
    p.write(0, 4, 0x50000000)
    p.idle(4096)
    p.read(0, 4, 'CTRL_STAT_AFTER')
    p.read(0, 4, value=0xA0000000, mask=0xA0000000)

    p = make('M33_02_AP_INFO', 'attach', 'Read selected AP IDR/BASE/original CSW before choosing memory access settings')
    p.select(0xF0)
    p.ap_read(12, 'AP_IDR')
    p.ap_read(8, 'AP_BASE')
    p.select()
    p.ap_read(0, 'AP_CSW_ORIGINAL')

    p = make('M33_03_MEM32_CFG', 'attach', 'AHB5-AP 32-bit privileged data, no increment; inspect AP info before use')
    p.select()
    p.write(1, 0, args.csw, 'CSW; does NOT copy M4-only MSTRTYPE bit29')
    p.ap_read(0, 'AP_CSW_APPLIED')
    p.ap_read(0, value=(args.csw & 0x4F000037) | 0x40, mask=0x4F000077)

    p = make('M33_04_SCENE_CAP', 'snapshot', 'CPU continues in its existing state; no halt/reset/target memory writes')
    p.select()
    snapshot = [
        ('DHCSR_FIRST', DHCSR), ('CPUID', 0xE000ED00), ('DIAG_4B', 0x20000000),
        ('ICSR', 0xE000ED04), ('VTOR', 0xE000ED08), ('AIRCR', 0xE000ED0C),
        ('CFSR', 0xE000ED28), ('HFSR', 0xE000ED2C), ('DFSR', 0xE000ED30),
        ('MMFAR', 0xE000ED34), ('BFAR', 0xE000ED38), ('DEMCR', DEMCR),
        ('BOOT_ALIAS_SP', 0), ('BOOT_ALIAS_PC', 4),
        ('FLASH_VECTOR_SP', 0x08000000), ('FLASH_VECTOR_PC', 0x08000004),
        ('RCC_CR', 0x40021000), ('RCC_ICSCR', 0x40021008),
        ('RCC_CFGR1', 0x40021014), ('RCC_CSR', 0x400210B8),
        ('FLASH_ACR', 0x40022000), ('FLASH_SR', 0x40022010), ('FLASH_OPTR1', 0x40022020)]
    for name, address in snapshot:
        p.memory_read(address, name)

    p = make('M33_05_HALT', 'core', 'Request halt; require DHCSR.S_HALT and C_DEBUGEN')
    p.select()
    p.memory_write(DHCSR, 0xA05F0003)
    p.idle(512)
    p.memory_read(DHCSR, 'DHCSR_AFTER_HALT')
    p.halted_check()

    p = make('M33_06_CORE_CAP', 'core', 'Halted current-view core registers; verify S_HALT and S_REGRDY per transfer')
    p.select()
    p.memory_read(DHCSR, 'DHCSR_BEFORE_CORE_READ')
    for selector, name in [(i, f'R{i}') for i in range(13)] + [
            (13, 'SP_CURRENT'), (14, 'LR'), (15, 'PC'), (16, 'XPSR'),
            (17, 'MSP_CURRENT_VIEW'), (18, 'PSP_CURRENT_VIEW'), (20, 'CFBP_CURRENT_VIEW')]:
        p.core_read(selector, name)

    p = make('M33_07_RESUME', 'core', 'Release C_HALT; no PC/MSP change, no reset; not proof that application works')
    p.select()
    p.memory_write(DHCSR, 0xA05F0001)
    p.idle(512)
    p.memory_read(DHCSR, 'DHCSR_AFTER_RESUME')
    p.memory_read(DHCSR, value=1, mask=HALTED | 1)

    p = make('M33_10_RESET_CATCH', 'experiment', 'DESTRUCTIVE TO CONTEXT: software SYSRESETREQ with reset vector catch')
    p.select()
    p.halted_check()
    p.memory_read(DHCSR)  # Consume the old sticky RESET_ST before requesting this reset.
    p.memory_write(DEMCR, args.demcr | 1)
    p.memory_write(0xE000ED0C, args.aircr, settle_clocks=4096)
    # This MUST be the first DHCSR read after reset: RESET_ST is read-to-clear.
    p.memory_read(DHCSR, value=RESET | HALTED | 1, mask=RESET | HALTED | 1)
    p.memory_read(DHCSR, 'DHCSR_AFTER_RESET_CHECK')
    p.core_read(15, 'PC_RESET_CATCH')
    p.core_read(16, 'XPSR_RESET_CATCH')

    blob = (ROOT / 'evidence/ram_probe.bin').read_bytes()
    assert len(blob) % 4 == 0 and len(blob) <= 0x100
    code = list(struct.unpack('<' + 'I' * (len(blob) // 4), blob))
    p = make('M33_11_RAM_LOAD', 'experiment', 'Overwrite SRAM B000..code_end and B100..B107; no Flash/OTP writes')
    p.select()
    p.halted_check()
    for i, word in enumerate(code):
        p.memory_write(RAM_CODE + i * 4, word)
    for address in [RAM_MARK, RAM_MARK + 4]:
        p.memory_write(address, 0)
    for i, word in enumerate(code):
        p.memory_read(RAM_CODE + i * 4, value=word, mask=0xFFFFFFFF)
    p.memory_read(RAM_MARK, value=0, mask=0xFFFFFFFF)
    p.memory_read(RAM_MARK + 4, value=0, mask=0xFFFFFFFF)

    p = make('M33_12_RAM_ARM', 'experiment', 'Require clean Thread-mode reset catch, then set current-view core state for RAM probe')
    p.select()
    p.halted_check()
    p.core_read(16, value=0, mask=0x1FF)  # Cannot convert a live exception into Thread mode by writing PC.
    p.core_write(20, 1)  # PRIMASK=1; CONTROL/BASEPRI/FAULTMASK=0 in current view.
    p.core_write(17, 0x2000C000)
    p.core_write(16, 0x01000000)
    p.core_write(15, RAM_CODE)
    p.core_read(17, value=0x2000C000, mask=0xFFFFFFFF)
    p.core_read(16, value=0x01000000, mask=0x010001FF)
    p.core_read(15, value=RAM_CODE, mask=0xFFFFFFFE)
    p.core_read(15, 'PC_ARMED')
    p.core_read(17, 'MSP_ARMED')

    p = make('M33_13_RAM_RUN', 'experiment', 'Release and require CPU-written SRAM magic; capture changing counter and fault/status')
    p.select()
    p.halted_check()
    p.memory_write(DHCSR, 0xA05F0001)
    p.idle(2048)
    p.memory_read(RAM_MARK, value=RAM_MAGIC, mask=0xFFFFFFFF)
    for name, address in [('RAM_MAGIC', RAM_MARK), ('RAM_COUNTER', RAM_MARK + 4),
                          ('DHCSR_RUNNING', DHCSR), ('CFSR_AFTER_RAM', 0xE000ED28),
                          ('HFSR_AFTER_RAM', 0xE000ED2C)]:
        p.memory_read(address, name)

    for name, addresses in [
        ('M33_20_TZ_CAP', [('DAUTHSTATUS', 0xE000EFB8), ('DSCSR', 0xE000EE08),
                           ('SFSR', 0xE000EDE4), ('SFAR', 0xE000EDE8)]),
        ('M33_21_DBG4200_CAP', [('DBG_ID_RM_ADDR', 0xE0042000), ('DBG_CR1_RM_ADDR', 0xE0042004)]),
        ('M33_22_DBG4400_CAP', [('DBG_ID_HEADER_ADDR', 0xE0044000), ('DBG_CR1_HEADER_ADDR', 0xE0044004)])]:
        p = make(name, 'optional', 'Optional separately gated reads: absent/protected registers can cause AP FAULT')
        p.select()
        for label, address in addresses:
            p.memory_read(address, label)

    results = [p.finish(folder) for p in patterns]
    configuration = vars(args).copy()
    manifest = dict(format='Chroma SPM_PATTERN', configuration=configuration,
                    target='PCD102/PY32F430 Cortex-M33, ADIv5 APv1 AHB5 candidate',
                    compiled_by_ATE=False, tested_on_hardware=False,
                    ram_probe_words=code, patterns=results)
    (folder / 'manifest.json').write_text(json.dumps(manifest, indent=2) + '\n')
    with (folder / 'capture_map.csv').open('w', newline='', encoding='utf-8-sig') as f:
        writer = csv.writer(f)
        writer.writerow(['pattern', 'word', 'name', 'address', 'data_start_bit', 'data_end_bit', 'parity_bit'])
        for result in results:
            for cap in result['captures']:
                writer.writerow([result['name'], cap['word'], cap['name'],
                                 '' if cap['address'] is None else f"0x{cap['address']:08X}",
                                 cap['start_bit'], cap['start_bit'] + 31, cap['parity_bit']])
    print(f'Generated {len(results)} staged PATs: {folder}')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--out', default=str(ROOT / 'pat'))
    parser.add_argument('--swclk', choices=['PE5', 'PE7'], default='PE5', help='PCD102 native SWCLK; PE7 requires matching loaded chip routing')
    parser.add_argument('--swdio', choices=['PE3'], default='PE3', help='PCD102 CP3 native SWDIO, not CP1 FBIST data')
    parser.add_argument('--timeset', default='TS2')
    parser.add_argument('--ap', type=int, default=0)
    parser.add_argument('--csw', type=lambda s: int(s, 0), default=0x03000002)
    parser.add_argument('--demcr', type=lambda s: int(s, 0), default=0)
    parser.add_argument('--aircr', type=lambda s: int(s, 0), default=0x05FA0004)
    args = parser.parse_args()
    assert 0 <= args.ap <= 255 and args.swclk != args.swdio
    assert args.csw & 0x37 == 2, 'only 32-bit no-increment CSW is supported'
    assert args.aircr >> 16 == 0x05FA and args.aircr & 4
    build(args)
