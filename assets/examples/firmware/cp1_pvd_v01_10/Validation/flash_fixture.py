"""Execute the newly linked ARM code with modeled registers; not hardware evidence."""
import sys, struct, re, json
from pathlib import Path
from collections import Counter
HERE = Path(__file__).resolve().parent
sys.path.insert(0, r'D:\Codex\KEIL\_codex_build\cp1_430_20261026\_emulator_deps')
from unicorn import Uc, UC_ARCH_ARM, UC_MODE_THUMB, UC_MODE_MCLASS
from unicorn import UC_HOOK_CODE, UC_HOOK_MEM_READ, UC_HOOK_MEM_WRITE
from unicorn.arm_const import *

ROOT = HERE.parent.parent
REPORT = []

class Image:
    def __init__(self, path):
        self.path = path
        self.blob = path.read_bytes()
        h = struct.unpack_from('<16sHHIIIIIHHHHHH', self.blob)
        self.sections = [struct.unpack_from('<10I', self.blob, h[6]+i*h[11]) for i in range(h[12])]
        self.symbols = {}
        for s in self.sections:
            if s[1] != 2: continue
            strings = self.blob[self.sections[s[6]][4]:][:self.sections[s[6]][5]]
            for pos in range(s[4], s[4]+s[5], s[9]):
                name, value, size, info, other, index = struct.unpack_from('<IIIBBH', self.blob, pos)
                if name:
                    text = strings[name:strings.index(b'\0',name)].decode()
                    self.symbols[text] = (value,size,index)
        self.loads = []
        for i in range(h[10]):
            p = struct.unpack_from('<8I',self.blob,h[5]+i*h[9])
            if p[0] == 1: self.loads.append((p[2],self.blob[p[1]:p[1]+p[4]]))
    def addr(self,name): return self.symbols[name][0] & ~1

class Machine:
    def __init__(self, image, fault=None, kept=None):
        self.image, self.fault = image, fault
        self.uc = Uc(UC_ARCH_ARM, UC_MODE_THUMB | UC_MODE_MCLASS)
        self.uc.ctl_set_cpu_model(UC_CPU_ARM_CORTEX_M33)
        for addr, size in [(0x08000000,0x40000),(0x20000000,0xC000),
                           (0x40000000,0x30000),(0x48000000,0x20000),
                           (0x1FFF1000,0x1000),(0xE000E000,0x2000),(0xE0044000,0x1000)]:
            self.uc.mem_map(addr,size)
        for addr,data in image.loads: self.uc.mem_write(addr,data)
        self.uc.mem_write(0x20000000, b'\x69' * 0xC000)
        self.reads, self.writes = Counter(),Counter()
        self.sleep = False
        self.sev = False
        self.handshake = iter([0,1024,0,1024])
        self.last_gpio = 1024
        self.result = None
        self.busy = 0
        self.key = 0
        self.operations = []
        self.params = []
        self.power_wake = None
        self.receive_count = 0
        self.put(0x1FFF1900,0x31455441)
        self.put(0x1FFF1904,0x48000C0A)
        self.put(0x1FFF1A80,0x1234)
        self.put(0x1FFF1A84,0x1234)
        self.put(0x1FFF1A90,0x1234)
        self.put(0x40022020,0xF3AA)
        self.put(0x40022014,0x80000000)
        self.put(0x40002804,0x28)
        self.put(0x40007010,0x800000)
        if kept:
            ram, registers = kept
            self.uc.mem_write(0x20000000, ram)
            for address,value in registers.items(): self.put(address,value)
            self.put(0x40007010,0x810000)
            self.put(0x400210B8, 0x0C000000 if fault != 'wrong_reset' else 0x1C000000)
            self.put(0x4000281C,1)
            self.put(0x40002804,0x28)
        self.uc.hook_add(UC_HOOK_MEM_READ,self.read)
        self.uc.hook_add(UC_HOOK_MEM_WRITE,self.write)
        self.uc.hook_add(UC_HOOK_CODE,self.code)
        self.uc.reg_write(UC_ARM_REG_SP,0x2000C000)
        self.uc.reg_write(UC_ARM_REG_XPSR,0x01000000)
    def put(self,a,v): self.uc.mem_write(a,struct.pack('<I',v & 0xFFFFFFFF))
    def get(self,a): return struct.unpack('<I',self.uc.mem_read(a,4))[0]
    def global_write(self,name,value):
        address,size,_=self.image.symbols[name]
        self.uc.mem_write(address,value.to_bytes(size,'little'))
    def global_read(self,name):
        address,size,_=self.image.symbols[name]
        return int.from_bytes(self.uc.mem_read(address,size),'little')
    def read(self, uc, access, address, size, value, data):
        if 0x20000000 <= address < 0x2000C000:
            self.reads[address] += 1
        if address == 0x48000C10 and not self.params:
            self.last_gpio = next(self.handshake,self.last_gpio)
            self.put(address,self.last_gpio)
        if address == 0x40022010 and self.busy:
            self.busy -= 1
            if self.busy == 0:
                self.put(address,1 | (self.get(address)&0xF810))
            elif self.fault == 'flash_error':
                self.put(address,0x21000)
        if self.busy and self.image.symbols.get('flash_data'):
            table = self.image.addr('flash_data')
            if table <= address < table+512:
                if self.fault == 'rww_mismatch': self.put(address,self.get(address)^1)
                if self.fault == 'boundary_only':
                    self.busy = 0
                    self.put(0x40022010,1)
    def write(self, uc, access, address, size, value, data):
        if 0x20000000 <= address < 0x2000C000:
            self.writes[address] += 1
            if self.fault == 'stuck_bit' and address == 0x2000BFFC:
                self.pending_corrupt = address
        if address == 0x40021000:
            self.pending = (address, value | (0x400 if value & 0x100 else 0) |
                            (0x2000000 if value & 0x1000000 else 0))
            if not value & 0x1000000: self.pending = (address,self.pending[1]&~0x2000000)
        elif address == 0x40021014:
            self.pending = (address, (value & ~0x30) | ((value & 3)<<4))
        elif address == 0x400210B0:
            self.pending = (address, value | (0x8000000 if value & 0x4000000 else 0))
            if value & 0x10000:
                self.uc.mem_write(0x40002800,b'\0'*0x54)
                self.put(0x40002804,0x28)
        elif address == 0x40002804:
            old=self.get(address)
            self.pending=(address, (old & value & 7) | (value & 0x10) | 0x28)
        elif address == 0x40007014:
            self.put(0x40007010,self.get(0x40007010)&~value)
        elif address == 0x400210B8 and value & 0x100:
            self.pending=(address,0)
        elif address == 0x40022008:
            if value == 0x45670123: self.key=1
            elif value == 0xCDEF89AB and self.key:
                self.put(0x40022014,self.get(0x40022014)&~0x80000000)
                self.key=0
        elif address == 0x40022010:
            self.pending=(address,self.get(address)&~value)
        elif address == 0x48015004 and self.fault == 'cache_stuck':
            self.pending=(address,value|1)
        elif 0x0803E000 <= address < 0x08040000:
            control=self.get(0x40022014)
            if control & 0x800:
                self.uc.mem_write(0x0803E000,b'\xFF'*8192)
                self.start_busy('erase',address)
            elif control & 0x80000 and address % 256 == 252:
                self.start_busy('page',address-252)
    def start_busy(self,kind,address):
        self.operations.append((kind,address))
        self.busy=0 if self.fault == 'no_busy' else 40
        self.put(0x40022010,0x20000 if self.busy else 1)
    def code(self,uc,address,size,data):
        if hasattr(self,'pending'):
            self.put(*self.pending); del self.pending
        if hasattr(self,'pending_corrupt'):
            a=self.pending_corrupt;self.put(a,self.get(a)|1);del self.pending_corrupt
        if address == 0x0801FF00:
            self.result='return';uc.emu_stop();return
        for name,label in [('Fail','fail'),('PassHold','pass')]:
            if name in self.image.symbols and address == self.image.addr(name):
                self.result=label;uc.emu_stop();return
        if 'SystemCoreClock' not in self.image.symbols and self.get(0x48000C00)&0xF0000 == 0x50000:
            assert self.get(0x48000C18)==0x300
            self.result='pass';uc.emu_stop();return
        if 'ATE_ReceiveByte' in self.image.symbols and address==self.image.addr('ATE_ReceiveByte'):
            assert self.receive_count < len(self.params),'unexpected parameter receive'
            uc.reg_write(UC_ARM_REG_R0,self.params[self.receive_count]);self.receive_count+=1
            uc.reg_write(UC_ARM_REG_PC,uc.reg_read(UC_ARM_REG_LR));return
        instruction=bytes(uc.mem_read(address,size))
        if instruction == b'\x40\xbf':
            self.sev=True
        elif instruction == b'\x30\xbf' and self.power_wake=='iwdg':
            self.result='iwdg';uc.emu_stop();return
        elif instruction == b'\x20\xbf':
            if self.sev:
                self.sev=False;uc.reg_write(UC_ARM_REG_PC,address+size|1);return
            self.sleep=True
            if self.fault == 'sleep_return':
                uc.reg_write(UC_ARM_REG_PC,address+size|1);return
            assert self.get(0xE000ED10)&4
            assert self.get(0x40010404)==(2 if self.power_wake=='gpio' else 0x20000)
            if self.get(0x40007000)&2:
                if self.power_wake is None: assert self.get(0x40007008)&0x10000
                self.result='standby';uc.emu_stop()
            else:
                if self.power_wake is None: assert self.get(0x40007000)&0x10
                if self.power_wake=='gpio': self.put(0x48000810,2)
                else:
                    self.put(0x40002804,self.get(0x40002804)|2)
                    self.put(0x4000281C,1)
                uc.reg_write(UC_ARM_REG_PC,address+size|1)
    def run(self,start='Reset_Handler'):
        self.uc.reg_write(UC_ARM_REG_LR,0x0801FF01)
        self.uc.emu_start(self.image.addr(start)|1,0,count=4000000)
        assert self.result is not None, f'execution limit: PC={self.uc.reg_read(UC_ARM_REG_PC):#x}'
        return self.result
    def retained(self):
        return bytes(self.uc.mem_read(0x20000000,0xC000)), {
            a:self.get(a) for a in list(range(0x40002800,0x40002854,4))+[0x400210B0]}

