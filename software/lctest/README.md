# LCTEST: language-card test under ProDOS

Written for the 128EX 3.6 MHz investigation (`docs/laser128ex-3.6mhz-fault.md`). Boot `dist/LCTEST.po`
(bootable ProDOS 2.4); the STARTUP program asks for a speed (1 / 2.3 / 3.6 MHz, via `$C074`) and a test:
- **1) Bank flip:** `$11` in bank 2's `$D000`, `$22` in bank 1's, then 65,536 switches between the banks, checking
  each read. Reports bad reads per bank (stops at 255) and the last wrong value.
- **2) Full fill and check:** fills bank 2 `$D000-$DFFF`, bank 1 `$D000-$DFFF` and `$E000-$FFFF` with three
  different address-derived patterns (changing every pass), then checks all three; 20 passes by default.
  Reports errors per area, the first bad address with the values written and read, the OR of the bad bits, and
  the pages with errors.

`LCTEST.BIN` (459 bytes, `$6000`) saves the whole language card to `$2000-$5FFF` at 1 MHz first and restores it
at 1 MHz afterwards, so ProDOS survives; interrupts are off throughout; it leaves the ROM selected and 1 MHz.
If a test finds errors, the restore may be damaged too: reboot before disk work.

The STARTUP program doesn't lower HIMEM (doing so made BASIC.SYSTEM refuse the BLOAD with NO BUFFERS
AVAILABLE); it runs `X = FRE(0)` at the menu instead so strings stay compacted above the code.

`python3 build.py` assembles it, checks it in the 65C02 model with a simulated //e-style language card (clean card:
no errors and the card restored byte for byte; injected wrong-bank reads: reported), and writes `dist/`. Model
only: it says nothing about real timing.

**Hardware (2026-11-29, 128EX S/N 1002869, ProDOS 2.4.2 build of the same binary):** both tests clean at 1, 2.3
and 3.6 MHz.
