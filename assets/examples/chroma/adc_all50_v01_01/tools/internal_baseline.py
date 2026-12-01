"""PCD102 internal ADC sources, real SWD vectors and fixed 16-K slot layout.

PGA input stimulus belongs to ATE. These PATs never synthesize that stimulus or
claim that a successful register write establishes analog accuracy.
"""
from pathlib import Path
import csv
import hashlib
import json

from production_wire import ARGS, ProductionPattern, connect
from check_wire import decode, memory_trace

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'pat'
BASE = {1: 0x40012400, 2: 0x40012800, 3: 0x40013C00}
CHANNELS = {1: [0, 1, 2, 3, 12, 13, 14],
            2: [0, 1, 2, 3, 9, 10, 11, 12, 13, 14],
            3: [0, 1, 2, 3, 18, 19]}
SLOTS = {1: 15, 2: 15, 3: 20}
PGA_PINS = ['PB0', 'PB5', 'PC1', 'PC11']
OPA = [0x40017000, 0x40017004, 0x40017008, 0x4001700C]
SOURCES = {
    1: {12: 'VREFINT', 13: 'BUFOUT_VREFINT', 14: 'VCC_DIV3'},
    2: {9: 'DAC1_CH1', 10: 'DAC1_CH2', 11: 'DAC2_CH1',
        12: 'DAC2_CH2', 13: 'VREFBUF', 14: 'TS'},
    3: {18: 'BUFOUT_VREFINT', 19: 'VCC_DIV3'},
}
W1C = 0x81F
HSI_CODE = 0x20000100
RMW_CODE = 0x20000140
HSI_WORDS = [0x68014805, 0x4A05B289, 0x48054311, 0xE7FE6001, 0xE7FEE7FE]
RMW_WORDS = [0x68014805, 0x43914A05, 0x43114A05, 0xE7FE6001, 0xE7FEE7FE]


class InternalPattern(ProductionPattern):
    def core_set(self, selector, value):
        self.memory_write(0xE000EDF8, value)
        self.memory_write(0xE000EDF4, 0x10000 | selector)

    def load_helper(self, address, words):
        # Two different instruction sequences occupy distinct addresses. No stack
        # accesses; constants are exactly the PC-relative layout of the baseline.
        for i, word in enumerate(words):
            self.memory_write(address + 4 * i, word)

    def run_helper(self, address, values):
        for offset, value in zip((0x18, 0x1C, 0x20), values):
            self.memory_write(address + offset, value)
        self.core_set(15, address | 1)
        self.memory_write(0xE000EDF0, 0xA05F0001)
        self.idle(500)  # Same 1000 us as the provided/validated short CPU helper.
        self.memory_write(0xE000EDF0, 0xA05F0003)
        self.halted_check()

    def capture_dr16(self, adc, slot, actual_channel, padding):
        self.write(1, 4, BASE[adc] + 0x40, 'TAR')
        self.read(1, 12)  # Discard AP posted data.
        self.idle(8)
        description = 'UNJUDGED external padding' if padding else 'INTERNAL measurement'
        self.lines.append(f'// slot CH{slot}: {description}; DR from CH{actual_channel}.')
        self.request(0, 1, 12)
        self.lines.append(f'cap_{slot:02d}:*1K*; // D0, low16 LSB first')
        self.row('K', 15)
        self.row('L', 16)
        self.row('X')  # Returned parity is not judged under the fixed 16K contract.
        self.row('X')
        self.idle(3)
        self.capture_count += 16


def source_name(adc, channel):
    return f'PGA{channel + 1}' if channel < 4 else SOURCES[adc][channel]


def configure(adc, pattern_class=InternalPattern, name=None):
    name = name or f'PCD102_SWD_ADC{adc}_INT'
    initial = connect(name)
    p = pattern_class(name, 'config_internal', 'Internal source setup; ATE follows paired IOMUX/ADC table', ARGS)
    p.lines = initial.lines
    p.lines.append('// Entry: known HSI SYSCLK (POR or matched ADC phase); keep PE3/PE5 native SWD.')
    p.memory_write(0x40021014, 0)  # SYSCLK HSI, HCLK/PCLK undivided.
    p.memory_write(0x40021018, 0)
    p.load_helper(HSI_CODE, HSI_WORDS)
    p.core_set(20, 1)             # Mask interrupts before running the zero-stack helper.
    p.core_set(13, 0x20001000)
    p.core_set(16, 0x01000000)
    p.run_helper(HSI_CODE, (0x1FFF1A84, 0x10000, 0x40021008))
    p.memory_read(0x40021008, value=0x10000, mask=0x30000)
    p.memory_read(0x40021000, value=0x500, mask=0x500)
    p.memory_write(0x40021074, 0xF)
    # SYSCFG, three ADC clocks, OPA; ADC2 also needs both DAC blocks/VREFBUF.
    clocks = 0x103801 | (0x30100 if adc == 2 else 0)
    p.memory_write(0x4002108C, clocks)
    p.memory_write(0x4002109C, 0x6400)
    for gpio in (0x48000000, 0x48000400, 0x48000800, 0x48000C00):
        p.memory_write(gpio + 0x0C, 0)
        p.memory_write(gpio, 0xFFFFFFFF)
    # ADC-only reset. Do not reset or overwrite unrelated analog trim storage.
    p.memory_write(0x40021064, 0x3800)
    p.memory_write(0x40021064, 0)
    # BUFFER_SEL bit25=1 selects VREFINT (0 would select VTS).
    ccr = 0x30000 | (0xC00000 if adc == 2 else 0x3400000)
    p.memory_write(0x40012708, ccr if adc in (1, 2) else 0x30000)
    p.memory_write(0x40013F08, ccr if adc == 3 else 0x30000)
    for address in OPA:
        p.memory_write(address, 0)
    for address in OPA:
        # MODE10 follower, INTOEN=1, EXTOEN=0, VPSEL=0, EN=1. No output PAD drive.
        p.memory_write(address, 0x8101)
    if adc == 2:
        p.memory_write(0x40012000, 1)  # Enable 2.048V VREFBUF; ADC reference remains VCCA.
        p.memory_write(0x40007400, 0)
        p.memory_write(0x40007800, 0)
        p.load_helper(RMW_CODE, RMW_WORDS)
        # DAC1 OC high bits contain per-device buffer trim. Preserve them.
        p.run_helper(RMW_CODE, (0x40007438, 0x7FF, 0x60))
        # DAC2 is an 8-bit block. Its OC only defines VREFSEL, not DAC1 INTER bits.
        p.run_helper(RMW_CODE, (0x40007838, 0x8, 0))
        p.memory_write(0x40007408, 1489)  # 12-bit DAC1 CH1 ~=1.2V, VCC reference.
        p.memory_write(0x40007414, 1365)  # 12-bit DAC1 CH2 ~=1.1V.
        p.memory_write(0x40007808, 128)   # 8-bit DAC2 CH1 =1.65V.
        p.memory_write(0x40007814, 159)   # 8-bit DAC2 CH2 ~=2.048V.
        p.memory_write(0x40007400, 0x10001)
        p.memory_write(0x40007800, 0x10001)
    base = BASE[adc]
    p.memory_write(base + 0xC4, 0x20 if adc in (1, 3) else 0)
    p.memory_write(base + 0x0C, 0)  # RES00=14-bit, right aligned, independent, no DMA/CONT.
    p.memory_write(base + 0x14, 0x36DB6DB6)  # All channels sample-code6 =247.5T.
    p.memory_write(base + 0x18, 0x36DB6DB6)
    p.memory_write(base + 0xB0, 0)
    p.memory_write(base, W1C)
    p.memory_write(base + 8, 0x80000000)
    p.idle(250)  # Calibration wait500us; sources were enabled before calibration.
    p.memory_read(base, value=0x800, mask=0x800)
    p.memory_read(base + 8, value=0, mask=0x80000001)
    p.memory_write(base, W1C)
    p.memory_write(base + 8, 1)
    p.memory_read(base, value=1, mask=1)
    return p


def write_csv(filename, rows):
    with (ROOT / filename).open('w', encoding='utf-8-sig', newline='') as stream:
        writer = csv.DictWriter(stream, fieldnames=list(rows[0]))
        writer.writeheader()
        writer.writerows(rows)


def build():
    OUT.mkdir(exist_ok=True)
    manifest, captures, registers = [], [], []

    def save(p, adc, role):
        p.finish(OUT)
        path = OUT / (p.name + '.pat')
        pins, rows, packets = decode(path.read_text(encoding='ascii'))
        trace, _ = memory_trace(packets, 0x03000002)
        assert pins == ['PE5', 'PE3']
        assert sum(row[1] == 'K' for row in rows) == p.capture_count
        manifest.append(dict(name=p.name, file=path.name, ADC=adc, role=role,
                             capture_K=p.capture_count, expanded_vectors=len(rows),
                             timeset='TS2', period_ns=2000, nominal_ms=len(rows) * .002,
                             sha256=hashlib.sha256(path.read_bytes()).hexdigest()))
        for index, op in enumerate(trace, 1):
            registers.append(dict(pattern=p.name, index=index, op=op['op'],
                                  address=f"0x{op['address']:08X}",
                                  value=f"0x{op['value']:08X}" if op['op'] == 'write' else '',
                                  response_symbols=op.get('symbols', '')))

    for adc in (1, 2, 3):
        save(configure(adc), adc, 'config_internal')
        p = InternalPattern(f'PCD102_ADC{adc}_INT_capture', 'capture_internal',
                            'Real internal samples; external slots repeat prior real DR, UNJUDGED', ARGS)
        base = BASE[adc]
        current = None
        for slot in range(SLOTS[adc]):
            padding = slot not in CHANNELS[adc]
            if not padding:
                p.memory_read(base + 8, value=1, mask=0x80000015)
                p.memory_write(base + 0x30, slot << 6)
                p.memory_write(base, W1C)
                p.memory_write(base + 8, 5)
                p.memory_read(base, value=0xC, mask=0x1C)
                current = slot
            assert current is not None
            p.capture_dr16(adc, slot, current, padding)
            captures.append(dict(pattern=p.name, ADC=adc, slot=slot, start_K=slot * 16,
                                 width_K=16, hardware_CH=current, source=source_name(adc, current),
                                 PGA_input=PGA_PINS[current] if current < 4 else '',
                                 judge='NO_EXTERNAL_PADDING' if padding else 'YES_INTERNAL',
                                 raw_resolution_bits=14, parity_captured=False))
        save(p, adc, 'capture_internal')

    result = dict(version='V01_00', date='2026-11-03', resolution_bits=14,
                  scope='23 internal channels; independent 16MHz/247.5T phase',
                  ADC_clock_MHz=16, sample_code=6, sample_cycles=247.5,
                  entry='Known HSI SYSCLK, native SWD; POR or prior matched external/internal ADC phase. Not an arbitrary PLL-system recovery entry.',
                  word_K=16, hardware_verified=False, patterns=manifest,
                  SRAM_helper_ranges=['0x20000100..0x20000123', '0x20000140..0x20000163'],
                  SRAM_ADC_results=False, OTP_write=False, Flash_write=False,
                  PGA=dict(mode='follower', input='VINP0', pins=PGA_PINS,
                           force_V=1.65, internal_output=True, external_output=False),
                  limitations=['Requires separately scheduled ATE PGA stimulus',
                               'Read parity X under fixed16K contract',
                               'One sample per channel per capture; statistics belong to ATE',
                               'Generator integration pending its phase/stimulus interface'])
    (ROOT / 'manifest.json').write_text(json.dumps(result, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    write_csv('CAP_MAP.csv', captures)
    write_csv('REGISTER_FLOW.csv', registers)
    print(json.dumps({'patterns': len(manifest), 'internal_conversions': 23,
                      'nominal_ms': {m['name']: m['nominal_ms'] for m in manifest}}, ensure_ascii=False))


if __name__ == '__main__':
    build()
