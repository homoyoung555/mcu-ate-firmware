"""Execute decoded SWD operations and real zero-stack M33 helper instructions.

Peripheral behavior is a finite digital model, not silicon/analog evidence.
"""
from pathlib import Path
import hashlib
import json
import struct
import sys

from check_wire import decode, memory_trace
from build import BASE, CHANNELS, SLOTS, HSI_CODE, RMW_CODE, OPA

sys.path.insert(0, str(Path(__file__).resolve().parents[4] /
                       '_codex_build/cp1_430_20261026/_emulator_deps'))
from unicorn import Uc, UC_ARCH_ARM, UC_MODE_THUMB, UC_MODE_MCLASS, UC_HOOK_MEM_WRITE
from unicorn.arm_const import UC_CPU_ARM_CORTEX_M33, UC_ARM_REG_SP, UC_ARM_REG_XPSR, UC_ARM_REG_PC

ROOT = Path(__file__).resolve().parents[1]


class Device:
    def __init__(self, uid=0xBEEF1357, dac_trim=0x2D):
        self.uid, self.dac_trim = uid, dac_trim
        self.mem = {0x40007438: dac_trim << 24, 0x1FFF1A84: uid,
                    0x40021000: 0x500}
        self.core = {}
        self.dcrdr = 0
        self.cpu_runs = []
        self.counts = {a: 0 for a in BASE}
        self.reset_adc()

    def reset_adc(self):
        self.adcs = {a: dict(enabled=False, cal=False, channel=0, cr=0, flags=0,
                             dr=None) for a in BASE}

    def run_cpu(self):
        uc = Uc(UC_ARCH_ARM, UC_MODE_THUMB | UC_MODE_MCLASS)
        uc.ctl_set_cpu_model(UC_CPU_ARM_CORTEX_M33)
        for page in [0x20000000, 0x1FFF1000, 0x40021000, 0x40007000]:
            uc.mem_map(page, 0x1000)
        for address, value in self.mem.items():
            if (0x20000000 <= address < 0x20001000 or
                0x1FFF1000 <= address < 0x1FFF2000 or
                0x40021000 <= address < 0x40022000 or
                0x40007000 <= address < 0x40008000):
                uc.mem_write(address, struct.pack('<I', value))
        assert self.core[20] == 1
        pc = self.core[15] & ~1
        assert pc in (HSI_CODE, RMW_CODE)
        uc.reg_write(UC_ARM_REG_SP, self.core[13])
        uc.reg_write(UC_ARM_REG_XPSR, self.core[16])
        observed = []
        uc.hook_add(UC_HOOK_MEM_WRITE,
                    lambda u, access, address, size, value, data: observed.append((address, size, value)))
        uc.emu_start(pc | 1, 0, count=80)
        assert uc.reg_read(UC_ARM_REG_PC) == pc + 14
        assert len(observed) == 1 and observed[0][1] == 4
        address, size, value = observed[0]
        assert not 0x20000000 <= address < 0x30000000, 'Unexpected stack/SRAM write by CPU'
        if pc == HSI_CODE:
            assert address == 0x40021008 and value == (self.uid & 0xFFFF) | 0x10000
        else:
            assert address in (0x40007438, 0x40007838)
            if address == 0x40007438:
                assert value == (self.dac_trim << 24) | 0x60, 'DAC trim lost'
            else:
                assert value == 0
        self.mem[address] = value
        self.cpu_runs.append(dict(pc=f'0x{pc:08X}', address=f'0x{address:08X}', value=f'0x{value:08X}'))

    def locate(self, address):
        for adc, base in BASE.items():
            if base <= address < base + 0x100:
                return adc, address - base
        return None, None

    def ready_source(self, adc, channel):
        m = self.mem
        assert m[0x40021008] >> 16 & 3 == 1
        assert m[0x40021014] == m[0x40021018] == 0
        assert m[0x4002109C] == 0x6400
        base = BASE[adc]
        assert m[base + 0x0C] == m[base + 0xB0] == 0
        shift = 3 * (channel % 10)
        assert (m[base + (0x14 if channel < 10 else 0x18)] >> shift) & 7 == 6
        assert m[base + 0xC4] & 0x10 == 0, 'ADC reference must remain VCCA'
        common = 0x40013F08 if adc == 3 else 0x40012708
        ccr = m[common]
        assert ccr & 0xF30000 == 0x30000 | (ccr & 0xC00000)
        assert ccr & 0x4000000 == 0, 'Do not select disputed bit26 mode'
        if channel < 4:
            assert m[OPA[channel]] == 0x8101
            assert m[0x4002108C] & 0x100000
        elif adc == 2 and 9 <= channel <= 12:
            assert m[0x4002108C] & 0x30000 == 0x30000
            assert m[0x40007400] == m[0x40007800] == 0x10001
            assert m[0x40007438] & 0x7FF == 0x60
            assert m[0x40007438] >> 24 & 0x3F == self.dac_trim
            assert m[0x40007838] & 8 == 0
            for address, value in [(0x40007408, 1489), (0x40007414, 1365),
                                   (0x40007808, 128), (0x40007814, 159)]:
                assert m[address] == value
        elif adc == 2 and channel == 13:
            assert m[0x4002108C] & 0x100 and m[0x40012000] == 1
        elif adc == 2 and channel == 14:
            assert ccr & (1 << 23)
        elif channel == (14 if adc == 1 else 19):
            assert m[base + 0xC4] & 0x20
        elif channel == 12 and adc == 1:
            assert ccr & (1 << 22)
        else:
            assert ccr & 0x3400000 == 0x3400000, 'BUFOUT must buffer VREFINT, not TS'

    def execute(self, path):
        pins, vectors, packets = decode(path.read_text(encoding='ascii'))
        assert pins == ['PE5', 'PE3']
        trace, _ = memory_trace(packets, 0x03000002)
        bits, conversions = [], []
        for op in trace:
            address = op['address']
            adc, offset = self.locate(address)
            if op['op'] == 'write':
                value = op['value']
                assert not 0x08000000 <= address < 0x20000000
                assert not 0x40022000 <= address < 0x40022400
                assert not 0x48001000 <= address < 0x48001800, 'SWD/NRST port configuration changed'
                if 0x20000000 <= address < 0x30000000:
                    assert HSI_CODE <= address <= HSI_CODE + 0x20 or RMW_CODE <= address <= RMW_CODE + 0x20
                if address in (0x40012708, 0x40013F08):
                    members=(3,) if address==0x40013F08 else (1,2)
                    assert all(not self.adcs[a]['enabled'] and self.adcs[a]['cr']==0 for a in members), 'CKMODE written while ADC enabled'
                if adc is not None and offset in (0x14,0x18,0xB0,0xC4):
                    assert not self.adcs[adc]['enabled'], 'ADC configuration changed while enabled'
                self.mem[address] = value
                if address == 0x40021000:
                    self.mem[address] |= 0x400
                elif address == 0x40021064 and value & 0x3800:
                    self.reset_adc()
                elif address == 0xE000EDF8:
                    self.dcrdr = value
                elif address == 0xE000EDF4 and value & 0x10000:
                    self.core[value & 0xFFFF] = self.dcrdr
                elif address == 0xE000EDF0 and value == 0xA05F0001:
                    self.run_cpu()
                if adc is None:
                    continue
                state = self.adcs[adc]
                if offset == 0:
                    state['flags'] &= ~value
                elif offset == 0x30:
                    assert value & 15 == 0
                    state['channel'] = value >> 6 & 31
                elif offset == 8:
                    if value == 0x80000000:
                        state.update(cal=True, cr=0)
                        state['flags'] |= 0x800
                    elif value == 1:
                        assert state['cal']
                        state.update(enabled=True, cr=1)
                        state['flags'] |= 1
                    elif value == 2:
                        assert state['enabled'] and state['cr']==1, 'ADDIS without idle enabled ADC'
                        state.update(enabled=False, cr=0)
                    elif value == 5:
                        assert state['enabled'] and state['cal']
                        channel = state['channel']
                        assert channel in CHANNELS[adc], 'External channel was triggered'
                        self.ready_source(adc, channel)
                        assert not state['flags'] & 0x10
                        self.counts[adc] += 1
                        state['dr'] = (adc * 2539 + channel * 619 + self.counts[adc] * 37) & 0x3FFF
                        state['flags'] |= 0xC
                        state['cr'] = 1
                        conversions.append((adc, channel, state['dr']))
                    else:
                        raise AssertionError(('Unexpected CR', hex(value)))
            else:
                if address == 0xE000EDF0:
                    value = 0x30003
                elif adc is not None:
                    state = self.adcs[adc]
                    if offset == 0:
                        value = state['flags']
                    elif offset == 8:
                        value = state['cr']
                    elif offset == 0x40:
                        assert state['dr'] is not None
                        value = state['dr']
                        state['flags'] &= ~4
                    else:
                        value = self.mem.get(address, 0)
                else:
                    value = self.mem.get(address, 0)
                for bit, symbol in enumerate(op['symbols']):
                    actual = (value >> bit) & 1 if bit < 32 else value.bit_count() & 1
                    if symbol in 'HL':
                        assert actual == int(symbol == 'H'), (path.name, hex(address), bit, symbol, hex(value))
                    elif symbol == 'K':
                        bits.append(actual)
        assert len(bits) % 16 == 0
        return [sum(bit << i for i, bit in enumerate(bits[j:j + 16])) for j in range(0, len(bits), 16)], conversions


def validate():
    manifest = json.loads((ROOT / 'manifest.json').read_text(encoding='utf-8'))
    for item in manifest['patterns']:
        path = ROOT / 'pat' / item['file']
        assert hashlib.sha256(path.read_bytes()).hexdigest() == item['sha256']
        _, rows, packets = decode(path.read_text(encoding='ascii'))
        assert len(rows) == item['expanded_vectors']
        assert packets[-1]['symbols'][1] == packets[-1]['symbols'][4] == packets[-1]['symbols'][5] == 'L'
    cases = []
    for uid in [0, 0x8200, 0xBEEF1357]:
        for trim in [0, 0x1F, 0x3F]:
            device = Device(uid, trim)
            for adc in (1, 2, 3):
                cfg = ROOT / 'pat' / f'PCD102_SWD_ADC{adc}_INT.pat'
                cap = ROOT / 'pat' / f'PCD102_ADC{adc}_INT_capture.pat'
                words, conversions = device.execute(cfg)
                assert words == conversions == []
                for repeat in range(3):
                    words, conversions = device.execute(cap)
                    assert [channel for a, channel, value in conversions] == CHANNELS[adc]
                    assert len(words) == SLOTS[adc]
                    samples = {channel: value for a, channel, value in conversions}
                    previous = None
                    for slot, word in enumerate(words):
                        if slot in CHANNELS[adc]:
                            previous = samples[slot]
                        assert word == previous
                    cases.append(dict(ADC=adc, UID=uid, DAC_trim=trim, repeat=repeat + 1,
                                      conversions=len(conversions), captured_words=len(words)))
                assert len(device.cpu_runs) == {1: 1, 2: 4, 3: 5}[adc]
    negative = []
    for adc, address, replacement, label in [
        (1, 0x40012708, 0x1430000, 'BUFOUT wrong source'),
        (1, BASE[1] + 0xC4, 0, 'VCC3 disabled'),
        (2, OPA[0], 0x8201, 'PGA internal output disabled'),
        (2, 0x40012000, 0, 'VREFBUF disabled'),
        (2, 0x40007438, 0x60, 'DAC trim overwritten'),
        (2, 0x40007814, 0x9F0, '8bit DAC value shifted'),
        (2, 0x40012708, 0x430000, 'TS disabled'),
        (3, BASE[3] + 0x14, 0, 'wrong internal sampling time'),
    ]:
        device = Device()
        device.execute(ROOT / 'pat' / f'PCD102_SWD_ADC{adc}_INT.pat')
        device.mem[address] = replacement
        try:
            device.execute(ROOT / 'pat' / f'PCD102_ADC{adc}_INT_capture.pat')
        except AssertionError:
            negative.append(label)
        else:
            raise AssertionError(('Fault was not detected', label))
    for adc in (1, 2, 3):
        try:
            Device().execute(ROOT / 'pat' / f'PCD102_ADC{adc}_INT_capture.pat')
        except AssertionError:
            pass
        else:
            raise AssertionError('Capture without configuration accepted')
    report = dict(status='PASS', patterns=6, batch_replays=len(cases), cases=cases,
                  negative_cases=negative, config_required=True,
                  M33_actual_bytes='executed at relocated HSI/RMW addresses; one peripheral write and zero stack/SRAM writes per run',
                  capture='16 raw bits per slot; AP posted/read and write parity decoded',
                  read_parity='not judged', hardware_verified=False)
    (ROOT / 'DIGITAL_VALIDATION.json').write_text(json.dumps(report, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    print(json.dumps({k: v for k, v in report.items() if k != 'cases'}, ensure_ascii=False))


if __name__ == '__main__':
    validate()
