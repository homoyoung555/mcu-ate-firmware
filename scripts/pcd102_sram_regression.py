"""Execute final ARM images with a real SRAM2 hole and mode-specific retention domains."""
from pathlib import Path
from collections import Counter, defaultdict
import hashlib
import importlib.util
import json
import re
import struct

import argparse
import sys
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('release', help='Isolated extracted V01_08 project/release folder; writes validation/results.json')
parser.add_argument('--deps-root', type=Path, help='Optional existing Python package directory containing unicorn')
args = parser.parse_args()
if args.deps_root:
    sys.path.insert(0, str(args.deps_root.resolve()))
OUT = Path(args.release).resolve()
assert (OUT / 'Project/MDK-ARM/PCD102_SRAM_CP1.uvprojx').is_file()
spec = importlib.util.spec_from_file_location('arm_base', Path(__file__).with_name('_pcd102_arm_model.py'))
m = importlib.util.module_from_spec(spec)
spec.loader.exec_module(m)
UP = list(range(0x20000000, 0x20008000, 4)) + list(range(0x20010000, 0x20014000, 4))
DOWN = UP[::-1]
SRAM3 = list(range(0x20010000, 0x20014000, 4))
PHASES = ('FillZero', 'Forward01', 'Forward10', 'Reverse01', 'Reverse10', 'ReadZero', 'FillChecker', 'InvertChecker', 'CheckInverse')
REPORTS = []

def image(mode):
    folder = OUT / f'Project/Output/{mode}_RTC'
    axf = folder / f'SRAM_{mode}_RTC_PD10_PC1.axf'
    im = m.Image(axf)
    listing = (folder / f'sram_{mode.lower()}_rtc.lst').read_text(errors='replace')
    symbols = dict(re.findall(r'^(\w+)\s+([0-9A-Fa-f]{8})\s*$', listing, re.M))
    start = im.addr('Reset_Handler') - int(symbols['Reset_Handler'], 16)
    for name in (*PHASES, 'PassHold', 'CheckRetentionData', 'CheckRegionReady', 'ResumeEvidence', 'WakeRead8', 'Clock192', 'WaitHigh1'):
        if name in symbols:
            im.symbols[name] = (start + int(symbols[name], 16) | 1, 0, 1)
    dis = (OUT / f'validation/{mode.lower()}_disassembly.txt').read_text(errors='replace')
    assert not re.search(r'\b(?:PUSH|POP|BLX?)\s|\[sp\b', dis, re.I)
    assert not re.search(r'\b(?:ADD|SUB|MOV|LDR|STR)\s+sp\b', dis, re.I)
    assert '__main' not in im.symbols and not any(s[2] & 3 == 3 for s in im.sections), 'writable allocated section'
    memory, base = {}, 0
    hp = axf.with_suffix('.hex')
    for line in hp.read_text().splitlines():
        b = bytes.fromhex(line[1:])
        assert sum(b) % 256 == 0 and len(b) == b[0] + 5
        if b[3] == 4:
            base = int.from_bytes(b[4:6], 'big') << 16
        elif b[3] == 0:
            addr = base + int.from_bytes(b[1:3], 'big')
            assert 0x08000000 <= addr < addr + b[0] <= 0x08020000
            memory.update({addr + i: v for i, v in enumerate(b[4:4 + b[0]])})
    for addr, data in im.loads:
        assert bytes(memory[addr + i] for i in range(len(data))) == data
    sp, reset = struct.unpack('<II', bytes(memory[0x08000000 + i] for i in range(8)))
    assert sp == 0x20008000 and reset == im.addr('Reset_Handler') | 1
    return im, hashlib.sha256(hp.read_bytes()).hexdigest()

class Machine(m.Machine):
    def __init__(self, im, mode, kept=None, fault=None, corrupt=None, cold_corrupt=None):
        super().__init__(im, fault=None, kept=None)
        self.mode = mode
        self.inject = fault
        self.corrupt = corrupt
        self.cold_corrupt = cold_corrupt
        self.injected = False
        self.uc.mem_unmap(0x20008000, 0x4000)  # base allocated48KB; remove the SRAM2 fragment
        self.uc.mem_map(0x20010000, 0x4000)
        # 0x20008000..0x2000FFFF is entirely unmapped; unintended access aborts execution.
        self.uc.mem_write(0x20000000, b'\xA5' * 0x8000)
        self.uc.mem_write(0x20010000, b'\x96' * 0x4000)
        self.uc.reg_write(m.UC_ARM_REG_SP, 0x20008000)
        self.put(0x1FFF1A80, 0x2468)  # deliberately distinct8MHz and16MHz trim samples
        self.put(0x40022020, 0x0C55F3AA)
        self.handshake = iter([0, 1024, 0, 1024, 0])
        self.last_gpio = 0
        self.d_original = 0xAAAAAAAA
        self.put(0x48000C00, self.d_original)
        self.put(0xE0044004, 4)
        self.phase = None
        self.trace = defaultdict(lambda: {'read': [], 'write': []})
        self.visited = []
        self.states = []
        self.c_latch = self.d_latch = 0
        self.warm = kept is not None
        self.cold_snapshot = None
        self.phase_addresses = {im.addr(n): n for n in PHASES}
        if kept is not None:
            assert mode == 'STANDBY'
            # Only SRAM3 survives Standby. SRAM1 remains new garbage, never copied from cold.
            self.uc.mem_write(0x20010000, kept['ram3'])
            for addr, value in kept['registers'].items():
                self.put(addr, value)
            self.put(0x40002800, 0)  # APB-side RTC control resets
            self.put(0x40007010, 0x810000 if fault != 'missing_sbf' else 0x800000)
            self.put(0x400210B8, 0x1C000000 if fault == 'wrong_reset' else 0x0C000000)
            self.put(0x4000281C, 2)
            self.put(0x40002804, 0x2A)
            if corrupt is not None:
                self.put(corrupt, self.get(corrupt) ^ 1)
            if fault == 'bkp_complement':
                self.put(0x40002844, self.get(0x40002844) ^ 1)
            if fault == 'invalid8trim':
                self.put(0x1FFF1A80, 0xFFFFFFFF)
            if fault == 'invalid16trim':
                self.put(0x1FFF1A84, 0xFFFFFFFF)

    @staticmethod
    def is_ram(addr):
        return 0x20000000 <= addr < 0x20008000 or 0x20010000 <= addr < 0x20014000

    def assert_hsi8(self):
        assert self.get(0x40021014) & 0x7F33 == 0
        assert self.get(0x40021008) & 0x3FFFF == 0x2468
        assert self.get(0x40021000) & 0x3001800 == 0

    def read(self, uc, access, address, size, value, data):
        super().read(uc, access, address, size, value, data)
        assert not 0x1FFF1900 <= address < 0x1FFF1930, 'unexpected FT configuration access'
        if self.is_ram(address):
            assert size == 4 and address % 4 == 0
            if address >= 0x20010000:
                self.reads[address] += 1
            self.trace[self.phase]['read'].append(address)
            if self.warm:
                self.assert_hsi8()
                assert self.state() == 'LH'
                if self.mode == 'STANDBY':
                    assert address >= 0x20010000, 'Standby read a non-retained bank'
            else:
                assert self.get(0x40021014) & 0x30 == 0x20
        if self.warm and self.inject == 'rtc_sync' and address == 0x40002804:
            self.put(address, self.get(address) & ~8)
            uc.reg_write(m.UC_ARM_REG_R3, 1)
        if self.warm and self.inject == 'hsi_ready' and address == 0x40021000:
            self.put(address, self.get(address) & ~0x400)
            uc.reg_write(m.UC_ARM_REG_R3, 1)
        if self.warm and self.inject == 'pll_stuck_ready' and address == 0x40021000:
            self.put(address, self.get(address) | 0x2000000)
            uc.reg_write(m.UC_ARM_REG_R3, 1)
        if self.warm and self.inject == 'hsi_fs_stuck' and address == 0x40021008:
            self.put(address, self.get(address) | 0x10000)
            uc.reg_write(m.UC_ARM_REG_R3, 1)
        if self.inject == 'rrs_stuck' and address == 0x40007008:
            self.put(address, self.get(address) & ~0x10000)
            uc.reg_write(m.UC_ARM_REG_R3, 1)

    def write(self, uc, access, address, size, value, data):
        super().write(uc, access, address, size, value, data)
        if self.is_ram(address):
            assert size == 4 and address % 4 == 0
            assert not self.warm, 'write to SRAM after wake'
            if address >= 0x20010000:
                self.writes[address] += 1
            self.trace[self.phase]['write'].append(address)
        if address == 0x48000C00:
            assert value & ~(3 << 20) == self.d_original & ~(3 << 20), 'other GPIO modes touched'
        if address == 0x48000C18:
            assert value == 0x400
            self.d_latch = (self.d_latch | (value & 0xFFFF)) & ~(value >> 16)
        if address == 0x48000818:
            assert value in (2, 0x20000)
            self.c_latch = (self.c_latch | (value & 0xFFFF)) & ~(value >> 16)
        if self.warm and address == 0x40021000:
            assert not value & 0x1000000, 'wake enabled PLL'
        if self.inject == 'rrs_stuck' and address == 0x40007008:
            self.pending = (address, value & ~0x10000)

    def state(self):
        d = self.d_latch & 0x400 and self.get(0x48000C00) & (3 << 20) == 1 << 20
        c = self.c_latch & 2 and self.get(0x48000800) & 12 == 4
        return ('H' if d else 'L') + ('H' if c else 'L')

    def snapshot(self):
        return {'ram1': bytes(self.uc.mem_read(0x20000000, 0x8000)),
                'ram3': bytes(self.uc.mem_read(0x20010000, 0x4000)),
                'registers': {a: self.get(a) for a in list(range(0x40002800, 0x40002854, 4)) + [0x400210B0]},
                'reads': self.reads.copy(), 'writes': self.writes.copy(),
                'trace': {k: {'read': v['read'][:], 'write': v['write'][:]} for k, v in self.trace.items()}}

    def code(self, uc, address, size, data):
        if hasattr(self, 'pending'):
            self.put(*self.pending)
            del self.pending
        if address in self.phase_addresses:
            self.phase = self.phase_addresses[address]
        for label in ('Clock192', 'WakeRead8'):
            if address == self.image.addr(label):
                self.visited.append(label)
        if self.cold_corrupt and not self.injected and address == self.image.addr('InvertChecker'):
            self.put(self.cold_corrupt, self.get(self.cold_corrupt) ^ 1)
            self.injected = True
        state = self.state()
        if not self.states or self.states[-1] != state:
            self.states.append(state)
        instruction = bytes(uc.mem_read(address, size))
        if instruction == b'\x20\xbf' and not self.sev:
            assert not self.warm
            assert self.get(0x40002808) == 0 and self.get(0x4000280C) == 982
            assert self.get(0x40002820) == 0 and self.get(0x40002824) == 1
            assert self.get(0x40002800) == 2 and self.get(0xE0044004) == 0
            if self.mode == 'STANDBY':
                assert self.get(0x40007008) & 0x10000
                assert self.get(0x40002840) == 0x53523338
                assert self.get(0x40002844) == 0xACADCCC7
            self.cold_snapshot = self.snapshot()
            if self.mode == 'STOP1':
                # Stop1 returns through WFE with both valid banks retained.
                self.warm = True
                self.reads.clear()
                self.writes.clear()
                self.trace.clear()
                if self.corrupt is not None:
                    self.put(self.corrupt, self.get(self.corrupt) ^ 1)
                if self.inject == 'invalid8trim':
                    self.put(0x1FFF1A80, 0xFFFFFFFF)
        super().code(uc, address, size, data)

def assert_cold(snapshot):
    assert set(snapshot['writes']) == set(UP) and set(snapshot['writes'].values()) == {7}
    assert set(snapshot['reads']) == set(UP) and set(snapshot['reads'].values()) == {7}
    trace = snapshot['trace']
    for phase in PHASES:
        expected = DOWN if phase.startswith('Reverse') else UP
        assert trace[phase]['read'] == ([] if phase in ('FillZero', 'FillChecker') else expected), phase
        assert trace[phase]['write'] == ([] if phase in ('ReadZero', 'CheckInverse') else expected), phase
    for key, words in (('ram1', 8192), ('ram3', 4096)):
        expected = b''.join(struct.pack('<I', 0x55555555 if (i ^ (i >> 3)) & 1 else 0xAAAAAAAA) for i in range(words))
        assert snapshot[key] == expected

def assert_warm(machine, addresses):
    assert machine.state() == 'HH' and not machine.writes
    assert set(machine.reads) == set(addresses) and set(machine.reads.values()) == {1}
    assert machine.trace['CheckInverse']['read'] == addresses

identities = {}
for mode in ('STANDBY', 'STOP1'):
    im, identities[mode] = image(mode)
    cold = Machine(im, mode)
    assert cold.run() == ('standby' if mode == 'STANDBY' else 'pass')
    assert_cold(cold.cold_snapshot)
    REPORTS.append(f'{mode}: Run all nine phases preserve exact access order over SRAM1+SRAM3,48KB,7 writes and7 reads/word; SRAM2 unmapped; SP=0x20008000; RTC983/ALR1')
    print(REPORTS[-1], flush=True)
    if mode == 'STANDBY':
        kept = cold.cold_snapshot
        normal = Machine(im, mode, kept=kept)
        assert normal.run() == 'pass'
        assert_warm(normal, SRAM3)
        assert normal.visited == ['WakeRead8']
        assert normal.get(0x20000000) == 0xA5A5A5A5, 'fresh lost SRAM1 was overwritten'
        REPORTS.append('STANDBY: discard SRAM1, preserve SRAM3 only -> HH; exactly4096 warm read-only words atHSI8 /1, PLL off; no SRAM1/2 access')
        for addr in (0x20010000, 0x20010004, 0x20011FFC, 0x20012000, 0x20013FFC):
            bad = Machine(im, mode, kept=kept, corrupt=addr)
            assert bad.run() == 'fail' and bad.state() == 'LH' and not bad.writes
            assert bad.uc.reg_read(m.UC_ARM_REG_R6) - 4 == addr
        for fault, state in (('wrong_reset', 'LL'), ('missing_sbf', 'LL'), ('bkp_complement', 'LL'), ('rtc_sync', 'LL'), ('hsi_ready', 'HL'), ('pll_stuck_ready', 'HL'), ('hsi_fs_stuck', 'HL'), ('invalid8trim', 'HL')):
            bad = Machine(im, mode, kept=kept, fault=fault)
            assert bad.run() == 'fail' and bad.state() == state and not bad.writes, (fault, bad.state())
        bad = Machine(im, mode, fault='rrs_stuck')
        assert bad.run() == 'fail' and bad.cold_snapshot is None, 'RRS not latched but entered sleep'
        good = Machine(im, mode, kept=kept, fault='invalid16trim')
        assert good.run() == 'pass'
        REPORTS.append('STANDBY: SRAM3 first/middle/last corruptions rejected; bad reset/SBF/BKP/RTC/clock/trim rejected; RRS readback failure blocks sleep; warm does not depend on16MHz trim')
    else:
        assert_warm(cold, UP)
        for addr in (0x20000000, 0x20007FFC, 0x20010000, 0x20013FFC):
            bad = Machine(im, mode, corrupt=addr)
            assert bad.run() == 'fail' and bad.state() == 'LH' and not bad.writes
            assert bad.uc.reg_read(m.UC_ARM_REG_R6) - 4 == addr
        REPORTS.append('STOP1: both banks retained -> HH; all12288 warm words read once atHSI8, no warm writes; first/last words of either bank corrupted -> LH')
    for addr in (0x20000000, 0x20013FFC):
        bad = Machine(im, mode, cold_corrupt=addr)
        assert bad.run() == 'fail' and bad.cold_snapshot is None and bad.injected
    REPORTS.append(f'{mode}: cold checker readback corruption blocks low-power entry')
    print(REPORTS[-1], flush=True)

report = {'result': 'PASS', 'checks': REPORTS, 'zero_software_stack': True, 'RW_ZI_bytes': 0,
          'HEX_AXF_vectors': 'PASS', 'SRAM2_window': 'Unmapped in model, never accessed',
          'rtc_nominal_ms': 983 * 2 / 32768 * 1000, 'hex_sha256': identities,
          'hardware_ATE': 'PENDING for new images',
          'model_limits': 'Executes final ARM code with substitute peripheral readiness/reset/RTC events. Does not prove silicon retention, physical clock frequency/current/RTC elapsed time.'}
(OUT / 'validation/results.json').write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding='utf-8')
print(json.dumps(report, ensure_ascii=False, indent=2), flush=True)
