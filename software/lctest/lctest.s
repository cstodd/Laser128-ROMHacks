; LCTEST - language-card tests that run under ProDOS. BLOAD at $6000, CALL 24576 (STARTUP does this).
; In:  $0300 CMD (1 = bank flip, 2 = full fill/check), $0301 speed for $C074, $0302 passes (CMD 2).
; Saves the whole language card (bank 2 $D000, bank 1 $D000, $E000-$FFFF) to $2000-$5FFF first and puts it
; back at 1 MHz afterwards, so ProDOS survives. Interrupts are off throughout. Leaves the ROM selected, 1 MHz.
; Out: $0310/$0311 bad bank-2 / bank-1 reads (CMD 1, stop at 255), $0312/$0313 last bad value seen there;
;      $0314/$0315 first bad address, $0316 expected, $0317 read, $0318 OR of bad bits, $0319 error seen,
;      $031A/B bank-2 $Dxxx errors, $031C/D bank-1 $Dxxx errors, $031E/F $E000-$FFFF errors (16-bit),
;      $0320 region of the first error (0 = bank 2, 2 = bank 1, 4 = $E000-$FFFF),
;      $6ED0-$6EFF errors per page $D0-$FF (both banks together, wraps at 256).
CMD     = $0300
SPD     = $0301
NPASS   = $0302
RES     = $0310
FADR    = $0314
FEXP    = $0316
FGOT    = $0317
BITS    = $0318
FLAG    = $0319
CNT     = $031A
FREG    = $0320
K       = $0330
PASS    = $0331
NPG     = $0332
EXP     = $0333
PGTAB   = $6E00
SRC     = $FA
DST     = $FC
SPEED   = $C074

START:  PHP
        SEI
        LDX #$10
CLR1:   STZ RES,X               ; $0310-$0320
        DEX
        BPL CLR1
        LDX #$D0
CLR2:   STZ PGTAB,X
        INX
        BNE CLR2
        STZ SPEED               ; save at 1 MHz
        LDA $C080               ; read bank 2
        LDA #$D0
        LDY #$20
        LDX #16
        JSR COPY
        LDA $C088               ; read bank 1
        LDA #$D0
        LDY #$30
        LDX #16
        JSR COPY
        LDA #$E0
        LDY #$40
        LDX #32
        JSR COPY
        LDA SPD
        STA SPEED
        LDA CMD
        CMP #1
        BNE DOFULL
        JSR FLIP
        BRA RESTORE
DOFULL: JSR FULL
RESTORE: STZ SPEED              ; restore at 1 MHz
        LDA $C083               ; bank 2 read/write
        LDA $C083
        LDA #$20
        LDY #$D0
        LDX #16
        JSR COPY
        LDA $C08B               ; bank 1 read/write
        LDA $C08B
        LDA #$30
        LDY #$D0
        LDX #16
        JSR COPY
        LDA #$40
        LDY #$E0
        LDX #32
        JSR COPY
        LDA $C082               ; ROM
        PLP
        RTS

COPY:   STA SRC+1               ; A = source page, Y = destination page, X = pages
        STY DST+1
        LDY #0
        STY SRC
        STY DST
CP1:    LDA (SRC),Y
        STA (DST),Y
        INY
        BNE CP1
        INC SRC+1
        INC DST+1
        DEX
        BNE CP1
        RTS

FLIP:   LDA $C083
        LDA $C083
        LDA #$11
        STA $D000
        LDA $C08B
        LDA $C08B
        LDA #$22
        STA $D000
        LDX #0
        LDY #0
FL:     LDA $C083
        LDA $C083
        LDA $D000
        CMP #$11
        BEQ F2
        STA RES+2
        INC RES
        BNE F2
        DEC RES
F2:     LDA $C08B
        LDA $C08B
        LDA $D000
        CMP #$22
        BEQ F1
        STA RES+3
        INC RES+1
        BNE F1
        DEC RES+1
F1:     DEX
        BNE FL
        DEY
        BNE FL
        RTS

FULL:   STZ PASS
PL:     LDA $C083               ; fill: bank 2 $D000 (key 00), bank 1 $D000 (A5), $E000-$FFFF (5A)
        LDA $C083
        LDA #$00
        LDY #$D0
        LDX #16
        JSR FILL
        LDA $C08B
        LDA $C08B
        LDA #$A5
        LDY #$D0
        LDX #16
        JSR FILL
        LDA #$5A
        LDY #$E0
        LDX #32
        JSR FILL
        LDA $C083               ; check all three
        LDA $C083
        LDA #$00
        LDY #$D0
        LDX #0
        JSR CHECK
        LDA $C08B
        LDA $C08B
        LDA #$A5
        LDY #$D0
        LDX #2
        JSR CHECK
        LDA #$5A
        LDY #$E0
        LDX #4
        JSR CHECK
        INC PASS
        LDA PASS
        CMP NPASS
        BNE PL
        RTS

FILL:   STA K                   ; A = key, Y = first page, X = pages; byte = lo ^ hi ^ pass ^ key
        STY DST+1
        STX NPG
        LDY #0
        STY DST
FI:     TYA
        EOR DST+1
        EOR PASS
        EOR K
        STA (DST),Y
        INY
        BNE FI
        INC DST+1
        DEC NPG
        BNE FI
        RTS

CHECK:  STA K                   ; as FILL; X = counter offset (0/2/4); pages: 16 from $D0, 32 from $E0
        STY DST+1
        LDA #16
        CPY #$E0
        BNE CK0
        LDA #32
CK0:    STA NPG
        LDY #0
        STY DST
CH:     TYA
        EOR DST+1
        EOR PASS
        EOR K
        CMP (DST),Y
        BEQ CK1
        JSR ERR
CK1:    INY
        BNE CH
        INC DST+1
        DEC NPG
        BNE CH
        RTS

ERR:    STA EXP
        EOR (DST),Y
        ORA BITS
        STA BITS
        INC CNT,X
        BNE ER1
        INC CNT+1,X
ER1:    LDA FLAG
        BNE ER2
        INC FLAG
        STY FADR
        LDA DST+1
        STA FADR+1
        LDA EXP
        STA FEXP
        LDA (DST),Y
        STA FGOT
        STX FREG
ER2:    PHX
        LDX DST+1
        INC PGTAB,X
        PLX
        RTS
