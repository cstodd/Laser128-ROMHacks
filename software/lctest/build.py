#!/usr/bin/env python3
"""Assemble LCTEST, check it in the 65C02 model with a simulated language card, write dist/.

Model only: this checks the program's logic and that it puts the language card (where ProDOS lives) back
exactly; it says nothing about real timing."""
import os, random, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..'))
import asm65, prodisk
from sim65 import Sim
ORG = 0x6000

class LCSim(Sim):
    """Apple //e-style language card: $C080-$C08F switches (two reads of an odd address enable writing),
    bank 1 / bank 2 at $D000-$DFFF, common $E000-$FFFF. ROM reads return $66. Optional fault: a read in bank 2
    sometimes returns bank 1's byte."""
    def __init__(s, code, fault=0.0):
        super().__init__(code, ORG)
        rnd = random.Random(7)
        s.b1, s.b2, s.hi = (bytearray(rnd.randrange(256) for _ in range(n)) for n in (0x1000, 0x1000, 0x2000))
        s.bank2, s.rdram, s.wrram, s.pre = True, False, False, False
        s.fault, s.frnd = fault, random.Random(1)
    def sw(s, a, read):
        a &= 0xF; s.bank2 = not a & 8; s.rdram = (a & 3) in (0, 3)
        if a & 1 and read: s.wrram = s.wrram or s.pre; s.pre = True
        else: s.wrram = s.pre = s.wrram if a & 1 else False
    def lc(s, a):
        if a >= 0xE000: return s.hi, a - 0xE000
        return (s.b2 if s.bank2 else s.b1), a - 0xD000
    def rd(s, a):
        if 0xC080 <= a <= 0xC08F: s.sw(a, True); return 0
        if a >= 0xD000:
            if not s.rdram: return 0x66
            if s.fault and a < 0xE000 and s.bank2 and s.frnd.random() < s.fault: return s.b1[a - 0xD000]
            m, i = s.lc(a); return m[i]
        return super().rd(a)
    def wr(s, a, v):
        if 0xC080 <= a <= 0xC08F: s.sw(a, False); return
        if a >= 0xD000:
            if s.wrram: m, i = s.lc(a); m[i] = v & 0xFF
            return
        super().wr(a, v)

def run(code, cmd, fault=0.0):
    m = LCSim(code, fault)
    before = (bytes(m.b1), bytes(m.b2), bytes(m.hi))
    m.main[0x300], m.main[0x301], m.main[0x302] = cmd, 0xC0, 3
    m.run(limit=40_000_000)
    after = (bytes(m.b1), bytes(m.b2), bytes(m.hi))
    return m, before == after

def main():
    code, sym = asm65.assemble(open(os.path.join(HERE, 'lctest.s')).read(), ORG)
    assert ORG + len(code) <= 0x6E00, 'LCTEST runs into its page table at $6E00'
    for cmd in (1, 2):                                   # clean card: no errors, card restored, ROM + 1 MHz left
        m, same = run(code, cmd)
        assert same and not m.rdram and m.main[0x310:0x321] == bytes(17), cmd
        assert ('W', 0xC074, 0) in m.io and m.io[-2:] != []      # speed back to 1 MHz before the restore
    m, _ = run(code, 1, fault=0.01); assert m.main[0x310] > 0 and m.main[0x311] == 0
    m, _ = run(code, 2, fault=0.01); assert m.main[0x319] == 1 and m.main[0x31A] | m.main[0x31B] << 8 > 0
    d = os.path.join(HERE, 'dist'); os.makedirs(d, exist_ok=True)
    open(os.path.join(d, 'LCTEST.BIN'), 'wb').write(code)
    img = prodisk.boot_image('LCTEST', [('LCTEST.BIN', 0x06, ORG, code)],
                             startup=open(os.path.join(HERE, 'startup.bas')).read())
    open(os.path.join(d, 'LCTEST.po'), 'wb').write(img)
    print('LCTEST: %d bytes, model checks passed; wrote dist/' % len(code))

if __name__ == '__main__':
    main()
