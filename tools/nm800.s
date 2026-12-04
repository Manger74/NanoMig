; nm800.s - NanoMig 800x600: show the display data of PAL:High Res Laced and,
; with the argument SET, widen its overscan limits (MaxOScan, VideoOScan) to
; the 800x600 picture of the 800x600_FF core (OSD Screen: 800x600).
;
;   nm800       print pal.monitor and PAL:High Res Laced values
;   nm800 SET   patch, then print again
;
; The 800x600 picture covers DIW $39..$1C9 / lines 12..311, which in the
; coordinates of the mode (nominal 0,0 = DIW $81,$2C) is -144,-64 .. 655,535.
;
; Build: ./build_ff800x600.sh nm800

MODEID     equ $00029004        ; PAL_MONITOR_ID | HIRESLACE_KEY
DTAG_DIMS  equ $80001000
DTAG_MNTR  equ $80002000

        section code

start:
        moveq   #0,d7                   ; d7 = SET given
.skip:  subq.l  #1,d0
        bmi.s   .noarg
        move.b  (a0)+,d1
        cmp.b   #' ',d1
        beq.s   .skip
        bclr    #5,d1                   ; upper case
        cmp.b   #'S',d1
        bne.s   .noarg
        moveq   #1,d7
.noarg: move.l  4.w,a6
        lea     dosname(pc),a1
        moveq   #37,d0
        jsr     -552(a6)                ; OpenLibrary
        move.l  d0,dosbase
        beq     .exit
        lea     gfxname(pc),a1
        moveq   #39,d0
        jsr     -552(a6)
        move.l  d0,gfxbase
        beq.s   .closedos
        bsr     info
        tst.l   d7
        beq.s   .done
        bsr     patch
        lea     t_after(pc),a0
        lea     args,a1
        move.l  d0,(a1)
        bsr     printf
        bsr     info
.done:  move.l  4.w,a6
        move.l  gfxbase(pc),a1
        jsr     -414(a6)                ; CloseLibrary
.closedos:
        move.l  4.w,a6
        move.l  dosbase(pc),a1
        jsr     -414(a6)
.exit:  moveq   #0,d0
        rts

; ---- print the values ----
info:
        movem.l d2-d7/a2-a6,-(sp)
        lea     args,a2
        move.l  gfxbase(pc),a6
        sub.l   a1,a1
        move.l  #MODEID,d0
        jsr     -714(a6)                ; OpenMonitor(NULL, MODEID)
        move.l  d0,a3
        tst.l   d0
        beq.s   .nomon
        move.l  a2,a0
        lea     mstab(pc),a1
        bsr     getw
        lea     t_mon(pc),a0
        move.l  a2,a1
        bsr     printf
        move.l  gfxbase(pc),a6
        move.l  a3,a0
        jsr     -720(a6)                ; CloseMonitor
        bra.s   .dims
.nomon: lea     t_nomon(pc),a0
        move.l  a2,a1
        bsr     printf
.dims:  move.l  gfxbase(pc),a6
        sub.l   a0,a0
        lea     buf,a1
        moveq   #88,d0
        move.l  #DTAG_DIMS,d1
        move.l  #MODEID,d2
        jsr     -756(a6)                ; GetDisplayInfoData
        tst.l   d0
        beq.s   .mntr
        lea     buf,a3
        move.l  a2,a0
        lea     dimtab(pc),a1
        bsr     getw
        lea     t_dims(pc),a0
        move.l  a2,a1
        bsr     printf
.mntr:  move.l  gfxbase(pc),a6
        sub.l   a0,a0
        lea     buf,a1
        moveq   #96,d0
        move.l  #DTAG_MNTR,d1
        move.l  #MODEID,d2
        jsr     -756(a6)
        tst.l   d0
        beq.s   .out
        lea     buf,a3
        move.l  a2,a0
        lea     mitab(pc),a1
        bsr     getw
        lea     t_mntr(pc),a0
        move.l  a2,a1
        bsr     printf
.out:   movem.l (sp)+,d2-d7/a2-a6
        rts

; ---- SET: new MaxOScan and VideoOScan, d0 = result of SetDisplayInfoData ----
patch:
        movem.l d2-d7/a2-a6,-(sp)
        moveq   #0,d7
        move.l  gfxbase(pc),a6
        sub.l   a0,a0
        lea     buf,a1
        moveq   #88,d0
        move.l  #DTAG_DIMS,d1
        move.l  #MODEID,d2
        jsr     -756(a6)                ; GetDisplayInfoData
        tst.l   d0
        beq.s   .pout
        lea     buf,a1
        lea     newrect(pc),a0
        move.l  (a0),34(a1)             ; MaxOScan
        move.l  4(a0),38(a1)
        move.l  (a0),42(a1)             ; VideoOScan
        move.l  4(a0),46(a1)
        move.l  #MODEID,d0
        jsr     -726(a6)                ; FindDisplayInfo
        tst.l   d0
        beq.s   .pout
        move.l  d0,a0
        lea     buf,a1
        moveq   #88,d0
        move.l  #DTAG_DIMS,d1
        move.l  #MODEID,d2
        jsr     -750(a6)                ; SetDisplayInfoData (private, V36)
        move.l  d0,d7
.pout:   move.l  d7,d0
        movem.l (sp)+,d2-d7/a2-a6
        rts

; a0 = long array, a1 = word offsets (-1 ends), a3 = base: sign extended words
getw:   move.w  (a1)+,d1
        bmi.s   .gend
        move.w  0(a3,d1.w),d0
        ext.l   d0
        move.l  d0,(a0)+
        bra.s   getw
.gend:  rts

; a0 = format, a1 = arguments
printf: move.l  dosbase(pc),a6
        move.l  a0,d1
        move.l  a1,d2
        jsr     -954(a6)                ; VPrintf
        rts

newrect: dc.w   -144,-64,655,535

; MonitorSpec: total_rows, total_colorclocks, DeniseMaxDisplayColumn,
; BeamCon0, min_row, ms_xoffset, ms_yoffset, ms_LegalView, DeniseMinDisplayColumn
mstab:  dc.w    34,36,38,40,42,62,64,66,68,70,72,82,-1
; DimensionInfo: MaxRaster, Nominal, MaxOScan, VideoOScan, TxtOScan, StdOScan
dimtab: dc.w    22,24,26,28,30,32,34,36,38,40,42,44,46,48,50,52,54,56,58,60,62,64,-1
; MonitorInfo: ViewPosition, ViewPositionRange, TotalRows, TotalColorClocks,
; MinRow, DefaultViewPosition
mitab:  dc.w    20,22,28,30,32,34,36,38,40,80,82,-1

t_mon:  dc.b    'pal.monitor: rows %ld clocks %ld DeniseMax %ld BeamCon0 %lx min_row %ld',10
        dc.b    '  offset %ld,%ld LegalView %ld,%ld-%ld,%ld DeniseMin %ld',10,0
t_nomon: dc.b   'no monitor for PAL:High Res Laced',10,0
t_dims: dc.b    'PAL:High Res Laced MaxRaster %ldx%ld',10
        dc.b    '  Nominal    %ld,%ld-%ld,%ld',10
        dc.b    '  MaxOScan   %ld,%ld-%ld,%ld',10
        dc.b    '  VideoOScan %ld,%ld-%ld,%ld',10
        dc.b    '  TxtOScan   %ld,%ld-%ld,%ld',10
        dc.b    '  StdOScan   %ld,%ld-%ld,%ld',10,0
t_mntr: dc.b    '  ViewPos %ld,%ld Range %ld,%ld-%ld,%ld rows %ld clocks %ld MinRow %ld',10
        dc.b    '  DefaultViewPos %ld,%ld',10,0
t_after: dc.b   'SetDisplayInfoData: %ld',10,0
dosname: dc.b   'dos.library',0
gfxname: dc.b   'graphics.library',0
        even
dosbase: dc.l   0
gfxbase: dc.l   0
args:   ds.l    24
buf:    ds.b    100
