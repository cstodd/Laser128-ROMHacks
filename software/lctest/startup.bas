10 D$ = CHR$(4) : H$ = "0123456789ABCDEF" : POKE 49268,0 : PRINT D$;"BLOAD LCTEST.BIN"
20 X = FRE(0) : TEXT : HOME : PRINT "LANGUAGE CARD TEST" : PRINT
30 PRINT "Speed: 1) 1 MHz 2) 2.3 MHz 3) 3.6 MHz"
40 INPUT "Choose (1-3): ";S : IF S < 1 OR S > 3 THEN 40
50 SP = 0 : IF S = 2 THEN SP = 128
60 IF S = 3 THEN SP = 192
70 PRINT : PRINT "1) Bank flip test" : PRINT "2) Full fill and check" : PRINT "3) Quit"
80 INPUT "Choose (1-3): ";C : IF C < 1 OR C > 3 THEN 80
90 IF C = 3 THEN END
100 P = 20 : IF C = 2 THEN INPUT "Passes (1-255, Return = 20): ";P$ : IF P$ <> "" THEN P = VAL(P$)
110 IF P < 1 OR P > 255 THEN 100
120 POKE 768,C : POKE 769,SP : POKE 770,P : PRINT "Testing..." : CALL 24576
130 IF C = 2 THEN 200
140 PRINT "Bank 2 bad reads: ";PEEK(784); : IF PEEK(784) THEN PRINT " (last $"; : V = PEEK(786) : GOSUB 900 : PRINT ")";
150 PRINT : PRINT "Bank 1 bad reads: ";PEEK(785); : IF PEEK(785) THEN PRINT " (last $"; : V = PEEK(787) : GOSUB 900 : PRINT ")";
160 PRINT : PRINT "(of 65536 each; 255 = 255 or more)" : GOTO 300
200 E2 = PEEK(794) + 256 * PEEK(795) : E1 = PEEK(796) + 256 * PEEK(797) : EF = PEEK(798) + 256 * PEEK(799)
210 PRINT "Errors in ";P;" passes:" : PRINT " Bank 2 $D000: ";E2 : PRINT " Bank 1 $D000: ";E1 : PRINT " $E000-$FFFF:  ";EF
220 IF NOT PEEK(793) THEN PRINT "No errors." : GOTO 300
230 PRINT "First: $"; : V = PEEK(789) : GOSUB 900 : V = PEEK(788) : GOSUB 900 : PRINT " in ";MID$("bank 2bank 1$E-$F ",PEEK(800) * 3 + 1,6)
240 PRINT " wrote $"; : V = PEEK(790) : GOSUB 900 : PRINT ", read $"; : V = PEEK(791) : GOSUB 900 : PRINT
250 PRINT "Bad bits: $"; : V = PEEK(792) : GOSUB 900 : PRINT
260 PRINT "Pages with errors:" : FOR I = 208 TO 255 : IF PEEK(28160 + I) THEN V = I : GOSUB 900 : PRINT " ";
270 NEXT I : PRINT : PRINT "Errors found: reboot before disk work."
300 PRINT : PRINT "Press a key."; : GET K$ : PRINT : GOTO 20
900 PRINT MID$(H$,INT(V / 16) + 1,1);MID$(H$,V - INT(V / 16) * 16 + 1,1); : RETURN
