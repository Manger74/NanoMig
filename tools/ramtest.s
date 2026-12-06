; ramtest.s - test the largest free chip and fast ram block with patterns
;
; For chip and fast ram: allocate the largest free block (minus 32k), then
; PASSES rounds of four patterns: address, inverted address, $5555/$AAAA
; checkerboard and a pseudo random sequence. Each pattern is written over
; the whole block and then read back. Prints the first errors and a summary.
; Ctrl-C stops between patterns.

PASSES  equ 8
MAXERR  equ 10

        section code
start:  move.l  4.w,a6
        lea     dosname(pc),a1
        moveq   #36,d0
        jsr     -552(a6)                ; OpenLibrary
        move.l  d0,dosbase
        beq     .end
        moveq   #2,d7                   ; MEMF_CHIP
        bsr     testtype
        moveq   #4,d7                   ; MEMF_FAST
        bsr     testtype
        move.l  4.w,a6
        move.l  dosbase(pc),a1
        jsr     -414(a6)                ; CloseLibrary
.end:   moveq   #0,d0
        rts

; d7 = memory type
testtype:
        movem.l d2-d7/a2-a6,-(sp)
        move.l  4.w,a6
        move.l  d7,d1
        or.l    #$20000,d1              ; MEMF_LARGEST
        jsr     -216(a6)                ; AvailMem
        sub.l   #32768,d0
        and.w   #$fff0,d0
        cmp.l   #65536,d0
        blt     .none
        move.l  d0,d6                   ; d6 = size
        move.l  d7,d1
        jsr     -198(a6)                ; AllocMem
        tst.l   d0
        beq     .none
        move.l  d0,a5                   ; a5 = block
        clr.l   errors
        move.l  a5,args
        move.l  d6,args+4
        move.l  d7,args+8
        lea     t_blk(pc),a0
        bsr     print
        moveq   #PASSES-1,d5
.pass:  moveq   #0,d4                   ; pattern 0..3
.pat:   bsr     fill
        bsr     check
        move.l  4.w,a6
        moveq   #0,d0
        move.l  #$1000,d1
        jsr     -306(a6)                ; SetSignal: Ctrl-C?
        btst    #12,d0
        bne     .stop
        addq.w  #1,d4
        cmp.w   #4,d4
        bne     .pat
        dbf     d5,.pass
.stop:  move.l  errors(pc),args
        lea     t_sum(pc),a0
        bsr     print
        move.l  4.w,a6
        move.l  a5,a1
        move.l  d6,d0
        jsr     -210(a6)                ; FreeMem
        bra     .out
.none:  move.l  d7,args
        lea     t_none(pc),a0
        bsr     print
.out:   movem.l (sp)+,d2-d7/a2-a6
        rts

; value of long at a0 for pattern d4 into d0, d3 = random state
value:  cmp.w   #1,d4
        bhi     .v23
        move.l  a0,d0
        tst.w   d4
        beq     .vr
        not.l   d0
.vr:    rts
.v23:   cmp.w   #2,d4
        bne     .v3
        move.l  a0,d0
        btst    #2,d0
        sne     d0
        ext.w   d0
        ext.l   d0
        eor.l   #$55555555,d0
        rts
.v3:    move.l  d3,d0                   ; xorshift32
        lsl.l   #8,d0
        lsl.l   #5,d0
        eor.l   d0,d3
        move.l  d3,d0
        lsr.l   #8,d0
        lsr.l   #8,d0
        lsr.l   #1,d0
        eor.l   d0,d3
        move.l  d3,d0
        lsl.l   #5,d0
        eor.l   d0,d3
        move.l  d3,d0
        rts

fill:   move.l  a5,a0
        move.l  d6,d2
        lsr.l   #2,d2
        move.l  #$12345678,d3
        add.l   d5,d3
.f:     bsr     value
        move.l  d0,(a0)+
        subq.l  #1,d2
        bne     .f
        rts

check:  move.l  a5,a0
        move.l  d6,d2
        lsr.l   #2,d2
        move.l  #$12345678,d3
        add.l   d5,d3
.c:     bsr     value
        move.l  (a0)+,d1
        cmp.l   d1,d0
        bne     .err
.cn:    subq.l  #1,d2
        bne     .c
        rts
.err:   addq.l  #1,errors
        cmp.l   #MAXERR,errors
        bhi     .cn
        movem.l d0-d3/a0,-(sp)
        lea     -4(a0),a1
        move.l  a1,args
        move.l  d0,args+4
        move.l  d1,args+8
        move.l  d4,args+12
        lea     t_err(pc),a0
        bsr     print
        movem.l (sp)+,d0-d3/a0
        bra     .cn

print:  movem.l d0-d3/a0-a1/a6,-(sp)
        move.l  dosbase(pc),a6
        move.l  a0,d1
        move.l  #args,d2
        jsr     -954(a6)                ; VPrintf
        movem.l (sp)+,d0-d3/a0-a1/a6
        rts

dosbase: dc.l   0
errors: dc.l    0
args:   dc.l    0,0,0,0
dosname: dc.b   'dos.library',0
t_blk:  dc.b    'testing %lx size %lx (type %ld)',10,0
t_err:  dc.b    '  error at %lx: wrote %08lx read %08lx (pattern %ld)',10,0
t_sum:  dc.b    '  %ld errors',10,0
t_none: dc.b    'no block of type %ld',10,0
        even
