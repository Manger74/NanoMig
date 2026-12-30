; ff800x600.s - 800x600 interlaced test screen for the NanoMig 800x600_FF core
;
; Set the OSD to "Screen: 800x600" and "Flicker Fix: On", then run this from
; the CLI. Left mouse button exits.
;
; Picture: white border and a 100 pixel grid (plane 0), a green diagonal and
; a block of 1 pixel stripes in the middle (plane 1). With the flicker fixer
; the stripes are steady, without it they flicker.
;
; Timing (NanoMig only, the beam registers differ on real ECS hardware):
;   PAL 227 CCK x 312.5 lines, hires interlaced, lines 12..311 of each field,
;   FMODE 3 like the Workbench: DDF $18..$D8 fetches 13x64 bits = 832
;   pixels, BPLCON1 $44CC (copied from the Workbench copper list) delays them
;   to DIW 93, the first 800 are shown (DIW 93..492). The core's
;   800x600 timing (hsync lowres 56..90, hblank 52..96, vblank 0..11) puts
;   the whole line between two hsyncs and inside the flicker fixer window.
;
; Assemble: vasmm68k_mot -Fhunkexe -nosym -o ff800x600 ff800x600.s
;       or: ./build_ff800x600.sh (GNU as in MRI mode + elf2hunk.py)

CUSTOM   equ $dff000
DMACONR  equ $002
VPOSR    equ $004
INTENAR  equ $01c
COP1LC   equ $080
COPJMP1  equ $088
DIWSTRT  equ $08e
DIWSTOP  equ $090
DDFSTRT  equ $092
DDFSTOP  equ $094
DMACON   equ $096
INTENA   equ $09a
BPLCON0  equ $100
BPLCON1  equ $102
BPLCON2  equ $104
BPLCON3  equ $106
BPL1MOD  equ $108
BPL2MOD  equ $10a
COLOR00  equ $180
COLOR01  equ $182
COLOR02  equ $184
COLOR03  equ $186
HTOTAL   equ $1c0
HSSTOP   equ $1c2
HBSTRT   equ $1c4
HBSTOP   equ $1c6
VTOTAL   equ $1c8
VBSTOP   equ $1ce
BEAMCON0 equ $1dc
HSSTRT   equ $1de
HCENTER  equ $1e2
FMODE    equ $1fc

BPR      equ 104                ; bytes per row (832 pixels, FMODE 3 fetch)
VIS      equ 100                ; visible bytes per row (800 pixels)
PLANESZ  equ BPR*600
COPOFS   equ 2*PLANESZ          ; two copper lists of 20 bytes each
MEMSIZE  equ COPOFS+40

        section code

start:
        move.l  4.w,a6
        lea     gfxname(pc),a1
        moveq   #0,d0
        jsr     -552(a6)                ; OpenLibrary
        move.l  d0,gfxbase
        beq     .nogfx
        move.l  #MEMSIZE,d0
        move.l  #$10002,d1              ; MEMF_CHIP|MEMF_CLEAR
        jsr     -198(a6)                ; AllocMem
        tst.l   d0
        beq     .nomem
        move.l  d0,a5                   ; plane 0
        move.l  d0,a3
        add.l   #PLANESZ,a3             ; plane 1
        bsr     draw
        bsr     mkcop

        move.l  gfxbase(pc),a6
        move.l  34(a6),oldview          ; gb_ActiView
        sub.l   a1,a1
        jsr     -222(a6)                ; LoadView(NULL)
        jsr     -270(a6)                ; WaitTOF
        jsr     -270(a6)
        move.l  4.w,a6
        jsr     -132(a6)                ; Forbid

        lea     CUSTOM,a4
        move.w  DMACONR(a4),olddma
        move.w  INTENAR(a4),oldint
        move.w  #$7fff,INTENA(a4)
        move.w  #$7fff,DMACON(a4)

        lea     regtab(pc),a0
.reg:   move.w  (a0)+,d0
        bmi.s   .regend
        move.w  (a0)+,0(a4,d0.w)
        bra.s   .reg
.regend:
        move.l  a5,a0
        add.l   #COPOFS,a0
        move.l  a0,COP1LC(a4)
        move.w  d0,COPJMP1(a4)
        move.w  #$8380,DMACON(a4)       ; DMAEN|BPLEN|COPEN

        ; at line 100 of every field select the list for the next field
.loop:  move.l  VPOSR(a4),d0
        and.l   #$1ff00,d0
        cmp.l   #100<<8,d0
        bcs.s   .loop
        move.l  a5,a0
        add.l   #COPOFS,a0              ; even rows (long field)
        tst.w   VPOSR(a4)               ; LOF of the current field
        bpl.s   .setcop                 ; short now -> long next
        lea     20(a0),a0               ; long now -> short next (odd rows)
.setcop:
        move.l  a0,COP1LC(a4)
        btst    #6,$bfe001              ; left mouse button
        beq.s   .exit
.wait:  move.l  VPOSR(a4),d0            ; wait for the next field
        and.l   #$1ff00,d0
        cmp.l   #50<<8,d0
        bcc.s   .wait
        bra.s   .loop

.exit:  move.w  #$7fff,DMACON(a4)
        move.l  gfxbase(pc),a6
        moveq   #0,d0
        btst    #2,207(a6)              ; gb_DisplayFlags & PAL
        beq.s   .ntsc
        moveq   #$20,d0
.ntsc:  move.w  d0,BEAMCON0(a4)         ; back to the fixed PAL/NTSC timing
        move.l  38(a6),COP1LC(a4)       ; gb_copinit
        move.w  d0,COPJMP1(a4)
        move.w  olddma(pc),d0
        or.w    #$8000,d0
        move.w  d0,DMACON(a4)
        move.w  oldint(pc),d0
        or.w    #$8000,d0
        move.w  d0,INTENA(a4)
        move.l  oldview(pc),a1
        jsr     -222(a6)                ; LoadView
        jsr     -270(a6)                ; WaitTOF
        jsr     -270(a6)
        move.l  4.w,a6
        jsr     -138(a6)                ; Permit
        move.l  a5,a1
        move.l  #MEMSIZE,d0
        jsr     -210(a6)                ; FreeMem
.nomem: move.l  gfxbase(pc),a1
        jsr     -414(a6)                ; CloseLibrary
.nogfx: moveq   #0,d0
        rts

; ---- test picture, a5 = plane 0, a3 = plane 1, memory is cleared ----
draw:
        moveq   #0,d0                   ; rows 0,100..500
.hl:    move.w  d0,d1
        mulu    #BPR,d1
        lea     0(a5,d1.l),a0
        bsr.s   .fill
        add.w   #100,d0
        cmp.w   #600,d0
        bcs.s   .hl
        move.l  a5,a0                   ; row 599
        add.l   #599*BPR,a0
        bsr.s   .fill

        move.l  a5,a0                   ; columns 0,100..700,799
        move.w  #599,d0
.vr:    lea     vtab(pc),a1
        moveq   #8,d1
.vc:    moveq   #0,d2
        move.b  (a1)+,d2
        move.b  (a1)+,d3
        or.b    d3,0(a0,d2.w)
        dbf     d1,.vc
        lea     BPR(a0),a0
        dbf     d0,.vr

        lea     200*BPR+25(a3),a0       ; stripes: even rows 200..398,
        moveq   #99,d0                  ; columns 200..599
.st:    move.l  a0,a1
        moveq   #49,d1
.stb:   move.b  #$ff,(a1)+
        dbf     d1,.stb
        lea     2*BPR(a0),a0
        dbf     d0,.st

        move.l  a3,a0                   ; diagonal x = 4*y/3
        moveq   #0,d0
.dg:    move.l  d0,d1
        lsl.l   #2,d1
        divu    #3,d1
        move.w  d1,d2
        lsr.w   #3,d2
        not.w   d1
        and.w   #7,d1
        bset    d1,0(a0,d2.w)
        lea     BPR(a0),a0
        addq.w  #1,d0
        cmp.w   #600,d0
        bcs.s   .dg
        rts

.fill:  moveq   #VIS/4-1,d2
.f:     move.l  #-1,(a0)+
        dbf     d2,.f
        rts

; ---- copper lists: long field = even rows, short field = odd rows ----
mkcop:
        move.l  a5,a0
        add.l   #COPOFS,a0
        move.l  a5,d0
        move.l  a3,d1
        bsr.s   .one
        add.l   #BPR,d0
        add.l   #BPR,d1
.one:   move.w  #$0e0,(a0)+             ; BPL1PTH/L
        swap    d0
        move.w  d0,(a0)+
        move.w  #$0e2,(a0)+
        swap    d0
        move.w  d0,(a0)+
        move.w  #$0e4,(a0)+             ; BPL2PTH/L
        swap    d1
        move.w  d1,(a0)+
        move.w  #$0e6,(a0)+
        swap    d1
        move.w  d1,(a0)+
        move.l  #$fffffffe,(a0)+
        rts

regtab:
        ; beam registers first (values in CCK / lines), then enable them
        dc.w    HTOTAL,226              ; 227 CCK per line
        dc.w    VTOTAL,311              ; 312 lines (+1 in the long field)
        dc.w    HSSTRT,28               ; hsync lowres 56..90 (the core uses its
        dc.w    HSSTOP,45               ; fixed values in 800x600 anyway)
        dc.w    HCENTER,141             ; half a line after HSSTRT
        dc.w    HBSTRT,26               ; hblank lowres 52..96
        dc.w    HBSTOP,48
        dc.w    VBSTOP,11               ; first visible line 12
        dc.w    BEAMCON0,$11a0          ; VARVBEN|VARHSYEN|VARBEAMEN|PAL
        dc.w    DIWSTRT,$0c21           ; lines 12..311, horizontally wide open
        dc.w    DIWSTOP,$38ed           ; 493 = 93 + 400
        dc.w    DDFSTRT,$18
        dc.w    DDFSTOP,$d8
        dc.w    BPLCON0,$a204           ; hires, 2 planes, colour, lace
        dc.w    BPLCON1,$44cc           ; scroll to DIW 93 as graphics does
        dc.w    BPLCON2,0
        dc.w    BPLCON3,0
        dc.w    FMODE,3                 ; 64 bit fetch, planes 8 byte aligned
        dc.w    BPL1MOD,BPR             ; skip the other field's row
        dc.w    BPL2MOD,BPR
        dc.w    COLOR00,$000
        dc.w    COLOR01,$fff
        dc.w    COLOR02,$0f0
        dc.w    COLOR03,$ff0
        dc.w    -1

vtab:   dc.b    0,$80,12,$08,25,$80,37,$08,50,$80,62,$08,75,$80,87,$08,99,$01

gfxname:
        dc.b    'graphics.library',0
        even
gfxbase: dc.l   0
oldview: dc.l   0
olddma:  dc.w   0
oldint:  dc.w   0
