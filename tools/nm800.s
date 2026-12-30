; nm800.s - NanoMig 800x600: show the display data of the PAL monitor and,
; with the argument SET, open the PAL modes up to the 800x600 picture of the
; 800x600_FF core (OSD Screen: 800x600).
;
;   nm800       print pal.monitor, PAL:High Res and PAL:High Res Laced values
;   nm800 SET   patch, then print again. Run it before IPrefs.
;   nm800 VAR   like SET, plus pal.monitor BeamCon0 $11A0 (programmable timing)
;   nm800 REC   dump the private DisplayInfo records of PAL Hires (laced)
;   nm800 COP   print the display registers in the active copper list
;
; The picture covers lowres DIW 93..492 and lines 12..311. 93 is the AGA
; limit of graphics.library: with FMODE 3 the first pixel of DDF $18 is at
; 93 (Workbench), so the core places its 800x600 window there (DIW 57 left a
; 72 pixel strip). SET keeps DeniseMinDisplayColumn 93, raises
; DeniseMaxDisplayColumn 455 -> 493 and GfxBase MaxDisplayColumn, lowers
; min_row and LegalView top 29 -> 12 in every PAL MonitorSpec, gives
; pal.monitor a SpecialMonitor (hblank CCK 26-46, vblank 0-12 lines), lowers
; TopLine/MonitorVBlank in GfxBase, sets MinRow/ViewPositionRange in the
; MonitorInfo record of each PAL mode and MaxOScan/VideoOScan/TxtOScan/
; StdOScan to the whole 800x600 area. Overscan rectangles are relative to the
; view position, so SET moves it (and Intuition's ViewLord) to 93,12 and
; writes the clip into graphics' private mode record (graphics clamps it).

; Build: ./build_ff800x600.sh nm800

XMIN       equ 93                ; left DIW column: DDF $18 with FMODE 3
XMAX       equ 493               ; XMIN + 400 lowres (800 hires)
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
        cmp.b   #'C',d1
        bne.s   .nocop
        moveq   #2,d7
        bra.s   .noarg
.nocop: cmp.b   #'R',d1
        bne.s   .norec
        moveq   #4,d7
        bra.s   .noarg
.norec: cmp.b   #'V',d1
        bne.s   .novar
        move.b  #1,varflag
        moveq   #1,d7
        bra.s   .noarg
.novar: cmp.b   #'S',d1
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
        lea     intname(pc),a1
        moveq   #39,d0
        jsr     -552(a6)
        move.l  d0,intbase
        cmp.l   #4,d7
        bne.s   .norec2
        move.l  #MODEID,d4
        bsr     rec
        move.l  #$00029000,d4
        bsr     rec
        bra     .done
.norec2:
        cmp.l   #2,d7
        bne.s   .nocop2
        moveq   #50,d4                  ; gb_LOFlist
        bsr     cop
        moveq   #54,d4                  ; gb_SHFlist (interlace: short field)
        bsr     cop
        bra.s   .done
.nocop2:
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
        move.l  intbase(pc),a1
        move.l  a1,d0
        beq.s   .noint
        jsr     -414(a6)
.noint: move.l  gfxbase(pc),a1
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
        move.l  gfxbase(pc),a3
        move.l  a2,a0
        lea     gbtab(pc),a1
        bsr     getw
        move.l  380(a3),(a0)            ; gb_current_monitor
        lea     t_gb(pc),a0
        move.l  a2,a1
        bsr     printf
        move.l  intbase(pc),a3          ; Intuition's View
        move.l  a3,d0
        beq.s   .novl
        moveq   #0,d0
        move.w  48(a3),d0               ; ViewLord.DxOffset
        move.l  d0,(a2)
        move.w  46(a3),d0               ; ViewLord.DyOffset
        move.l  d0,4(a2)
        lea     t_vl(pc),a0
        move.l  a2,a1
        bsr     printf
.novl:  move.l  gfxbase(pc),a3          ; all MonitorSpecs
        move.l  384(a3),a3
.iml:   tst.l   (a3)
        beq     .imlend
        move.l  10(a3),d0               ; ln_Name
        bne.s   .imln
        lea     t_noname(pc),a0
        move.l  a0,d0
.imln:  move.l  d0,(a2)
        move.l  a3,4(a2)
        lea     8(a2),a0
        lea     mltab(pc),a1
        bsr     getw
        lea     t_ml(pc),a0
        move.l  a2,a1
        bsr     printf
        moveq   #0,d0                   ; flags, BeamCon0, clocks, vectors
        move.w  24(a3),d0
        move.l  d0,(a2)
        move.w  40(a3),d0
        move.l  d0,4(a2)
        move.w  36(a3),d0
        move.l  d0,8(a2)
        move.l  44(a3),12(a2)           ; ms_Special
        move.l  50(a3),16(a2)           ; ms_transform
        move.l  54(a3),20(a2)           ; ms_translate
        move.l  58(a3),24(a2)           ; ms_scale
        move.l  74(a3),28(a2)           ; ms_maxoscan
        move.l  78(a3),32(a2)           ; ms_videoscan
        lea     t_ml2(pc),a0
        move.l  a2,a1
        bsr     printf
        move.l  44(a3),d0               ; SpecialMonitor
        beq     .imlnx
        move.l  d0,a0
        move.l  26(a0),(a2)             ; do_monitor
        move.l  30(a0),4(a2)            ; reserved1..3
        move.l  34(a0),8(a2)
        move.l  38(a0),12(a2)
        lea     42(a0),a0               ; hblank, vblank, hsync, vsync
        lea     16(a2),a1
        moveq   #7,d1
.ispm:  moveq   #0,d0
        move.w  (a0)+,d0
        move.l  d0,(a1)+
        dbf     d1,.ispm
        lea     t_spm(pc),a0
        move.l  a2,a1
        bsr     printf
.imlnx: move.l  (a3),a3
        bra     .iml
.imlend:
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
        beq.s   .dims2
        lea     buf,a3
        move.l  a2,a0
        lea     dimtab(pc),a1
        bsr     getw
        lea     t_dims(pc),a0
        move.l  a2,a1
        bsr     printf
.dims2: move.l  gfxbase(pc),a6          ; PAL:High Res, used by Overscan prefs
        sub.l   a0,a0
        lea     buf,a1
        moveq   #88,d0
        move.l  #DTAG_DIMS,d1
        move.l  #$00029000,d2
        jsr     -756(a6)
        tst.l   d0
        beq.s   .mntr
        lea     buf,a3
        move.l  a2,a0
        lea     dimtab2(pc),a1
        bsr     getw
        lea     t_dims2(pc),a0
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

; ---- SET: patch pal.monitor and the PAL modes, d0 = number of modes set ----
patch:
        movem.l d2-d7/a2-a6,-(sp)
        moveq   #0,d6
        move.l  d6,count
        sub.l   a4,a4
        move.l  4.w,a6
        jsr     -132(a6)                ; Forbid
        move.l  gfxbase(pc),a6
        sub.l   a1,a1
        move.l  #MODEID,d0
        jsr     -714(a6)                ; OpenMonitor
        tst.l   d0
        beq     .pnomon
        move.l  d0,a0
        move.w  #XMIN,82(a0)            ; DeniseMinDisplayColumn
        move.w  #XMAX,38(a0)             ; DeniseMaxDisplayColumn
        move.w  #12,42(a0)              ; min_row
        move.w  #XMIN,66(a0)            ; ms_LegalView MinX
        move.w  #12,68(a0)              ; ms_LegalView MinY
        move.l  a0,a4                   ; a4 = pal.monitor
        jsr     -720(a6)                ; CloseMonitor(a0)
        ; Without a SpecialMonitor graphics clips DIWSTRT to the fixed PAL
        ; blanking ($5D/$1D). DblPAL has one: DeniseMin/min_row follow its
        ; hblank/vblank (CCK, lines*clocks). Give pal.monitor one with our
        ; timing and DblPAL's do_monitor. BeamCon0 stays $20, so the core's
        ; fixed 800x600 timing is used, not the beam registers.
        tst.l   44(a4)                  ; ms_Special already set?
        bne     .pnomon
        move.l  384(a6),a1              ; find do_monitor in gb_MonitorList
.pfs:   tst.l   (a1)
        beq     .pnomon
        move.l  44(a1),d0
        bne.s   .pfsok
        move.l  (a1),a1
        bra.s   .pfs
.pfsok: move.l  d0,a1
        move.l  26(a1),d6               ; d6 = do_monitor
        moveq   #3,d0                   ; SPECIAL_MONITOR_TYPE
        jsr     -660(a6)                ; GfxNew
        tst.l   d0
        beq     .pnomon
        move.l  d0,a0
        move.l  d6,26(a0)               ; do_monitor
        move.w  #26,42(a0)              ; hblank CCK 26..46 (lowres 52..92)
        move.w  #46,44(a0)
        move.w  #0,46(a0)               ; vblank lines 0..12 (*226)
        move.w  #12*226,48(a0)
        move.w  #28,50(a0)              ; hsync CCK 28..45 (lowres 56..90)
        move.w  #45,52(a0)
        move.w  #2*226,54(a0)           ; vsync lines 2..5 (*226)
        move.w  #5*226,56(a0)
        move.l  a0,44(a4)               ; ms_Special (inside Forbid)
.pnomon:
        ; VAR: also switch pal.monitor to programmable timing like DblPAL
        ; (BeamCon0 VARVBEN|VARHSYEN|VARBEAMEN|PAL = the ff800x600 value),
        ; graphics then loads the beam registers through do_monitor
        tst.b   varflag
        beq.s   .pnovar
        move.l  a4,d0
        beq.s   .pnovar
        move.w  #$11a0,40(a4)           ; ms BeamCon0
.pnovar:
        ; COP showed DIWSTRT $1D5D: graphics still clips at 93/29, maybe
        ; from another MonitorSpec - patch every PAL one in gb_MonitorList
        move.l  gfxbase(pc),a0
        move.l  384(a0),a1              ; gb_MonitorList.lh_Head
.pml:   tst.l   (a1)
        beq.s   .pmlend
        cmp.w   #312,34(a1)             ; total_rows: PAL
        bne.s   .pmlnext
        cmp.w   #XMIN,82(a1)            ; DeniseMinDisplayColumn 93 (stock)
        bne.s   .pmlnext
        move.w  #XMAX,38(a1)
        move.w  #12,42(a1)
        move.w  #12,68(a1)
.pmlnext:
        move.l  (a1),a1
        bra.s   .pml
.pmlend:
        ; graphics keeps copies of the limits in GfxBase (first test: the
        ; picture was still cut at column 93 and line 29)
        move.l  gfxbase(pc),a0
        cmp.w   #XMIN,234(a0)           ; gb_MinDisplayColumn
        bls.s   .pg0
        move.w  #XMIN,234(a0)
.pg0:   cmp.w   #XMAX,214(a0)           ; gb_MaxDisplayColumn
        bcc.s   .pg1
        move.w  #XMAX,214(a0)
.pg1:   cmp.w   #29,410(a0)             ; gb_TopLine, only the old min_row
        bne.s   .pg2
        move.w  #12,410(a0)
.pg2:   cmp.w   #11,486(a0)             ; gb_MonitorVBlank.asi_Stop
        bls.s   .pg3
        cmp.w   #40,486(a0)
        bhi.s   .pg3
        move.w  #11,486(a0)
.pg3: move.l  4.w,a6
        jsr     -138(a6)                ; Permit
        ; COP: DIWSTRT stayed $1D5D = the view position 93,29, so graphics
        ; does not open the window before the view origin. Move the view
        ; position itself to the top left of the 800x600 area.
        move.l  gfxbase(pc),a6
        move.w  #XMIN,d4                ; d4 = new view x (lowres)
        moveq   #12,d5                  ; d5 = new view y (lines)
        lea     modes(pc),a2
.mode:  move.l  (a2)+,d7                ; d7 = mode id, 0 ends
        beq     .pout
        move.w  (a2)+,d6                ; d6 = x shift (0 lores, 1 hires, 2 shres)
        move.w  (a2)+,d3                ; d3 = y shift (1 laced)
        ; MonitorInfo of the mode keeps its own MinRow and ViewPositionRange
        ; (still 29 and 93,29 after patching pal.monitor)
        sub.l   a0,a0
        lea     buf,a1
        moveq   #96,d0
        move.l  #DTAG_MNTR,d1
        move.l  d7,d2
        jsr     -756(a6)                ; GetDisplayInfoData
        tst.l   d0
        beq     .mdims
        lea     buf,a1
        move.w  d4,20(a1)               ; ViewPosition 93,12
        move.w  d5,22(a1)
        move.w  #XMIN,28(a1)            ; ViewPositionRange MinX
        move.w  #12,30(a1)              ; ViewPositionRange MinY
        move.w  #12,40(a1)              ; MinRow
        move.l  d7,d0
        jsr     -726(a6)                ; FindDisplayInfo
        tst.l   d0
        beq     .mdims
        move.l  d0,a0
        lea     buf,a1
        moveq   #96,d0
        move.l  #DTAG_MNTR,d1
        move.l  d7,d2
        jsr     -750(a6)                ; SetDisplayInfoData
        ; REC: the mode record converts VideoOScan with the view position of
        ; MonitorInfo at the time of the call - so set that first
.mdims:
        sub.l   a0,a0
        lea     buf,a1
        moveq   #88,d0
        move.l  #DTAG_DIMS,d1
        move.l  d7,d2
        jsr     -756(a6)                ; GetDisplayInfoData
        tst.l   d0
        beq     .mode
        lea     buf,a1
        move.w  #XMIN,d0                ; MinX
        sub.w   d4,d0
        asl.w   d6,d0
        move.w  d0,34(a1)
        move.w  d0,42(a1)
        move.w  d0,50(a1)               ; TxtOScan
        move.w  d0,58(a1)               ; StdOScan
        move.w  #12,d0                  ; MinY
        sub.w   d5,d0
        asl.w   d3,d0
        move.w  d0,36(a1)
        move.w  d0,44(a1)
        move.w  d0,52(a1)
        move.w  d0,60(a1)
        move.w  #XMAX,d0                ; MaxX
        sub.w   d4,d0
        asl.w   d6,d0
        subq.w  #1,d0
        move.w  d0,38(a1)
        move.w  d0,46(a1)
        move.w  d0,54(a1)
        move.w  d0,62(a1)
        move.w  #312,d0                 ; MaxY
        sub.w   d5,d0
        asl.w   d3,d0
        subq.w  #1,d0
        move.w  d0,40(a1)
        move.w  d0,48(a1)
        move.w  d0,56(a1)
        move.w  d0,64(a1)
        move.l  d7,d0
        jsr     -726(a6)                ; FindDisplayInfo
        tst.l   d0
        beq     .mode
        move.l  d0,a0
        lea     buf,a1
        moveq   #88,d0
        move.l  #DTAG_DIMS,d1
        move.l  d7,d2
        jsr     -750(a6)                ; SetDisplayInfoData (private, V36)
        tst.l   d0
        beq     .mode
        addq.l  #1,count
        ; REC: the private mode record keeps a clip rectangle at +$28 that
        ; graphics clamps to the old hardware limit (72,34 = 93/29 from the
        ; view) and uses for DIWSTRT. Write our MaxOScan there.
        move.l  d7,d0
        jsr     -726(a6)                ; FindDisplayInfo
        tst.l   d0
        beq     .mode
        move.l  d0,a3
        cmp.l   16(a3),d7               ; record holds its mode id at +$10
        bne     .mode
        lea     buf,a4
        move.l  4.w,a6
        jsr     -132(a6)                ; Forbid
        move.l  34(a4),40(a3)           ; clip MinX,MinY
        move.l  38(a4),44(a3)           ; clip MaxX,MaxY
        jsr     -138(a6)                ; Permit
        move.l  gfxbase(pc),a6
        bra     .mode
.pout:  ; graphics opens the window at the View origin: Intuition's ViewLord
        ; still had 93,29 after the MonitorInfo patch (COP: DIWSTRT $1D5D)
        move.l  intbase(pc),a3
        move.l  a3,d0
        beq.s   .pnoint
        move.l  4.w,a6
        jsr     -132(a6)                ; Forbid
        move.w  #XMIN,48(a3)            ; ViewLord.DxOffset
        move.w  #12,46(a3)              ; ViewLord.DyOffset
        jsr     -138(a6)                ; Permit
        move.l  a3,a6
        jsr     -384(a6)                ; RemakeDisplay
.pnoint:
        move.l  count(pc),d0
        movem.l (sp)+,d2-d7/a2-a6
        rts

; PAL modes: id, x shift, y shift
modes:  dc.l    $00021000
        dc.w    0,0
        dc.l    $00021004
        dc.w    0,1
        dc.l    $00029000
        dc.w    1,0
        dc.l    $00029004
        dc.w    1,1
        dc.l    $00029020
        dc.w    2,0
        dc.l    $00029024
        dc.w    2,1
        dc.l    0

; ---- REC: raw words of the DisplayInfo record (handle) of mode d4 ----
; VAR and the SpecialMonitor did not move DIWSTRT either, so look for the
; clip (93/29 = $5D/$1D) in graphics' private mode record
rec:
        movem.l d2-d7/a2-a6,-(sp)
        move.l  gfxbase(pc),a6
        move.l  d4,d0
        jsr     -726(a6)                ; FindDisplayInfo
        lea     args,a2
        move.l  d4,(a2)
        move.l  d0,4(a2)
        move.l  d0,a3
        lea     t_rec(pc),a0
        move.l  a2,a1
        bsr     printf
        move.l  a3,d0
        beq.s   .rout
        moveq   #11,d5                  ; 12 lines of 8 words = 192 bytes
.rln:   move.l  a3,(a2)
        lea     4(a2),a1
        moveq   #7,d1
.rw:    moveq   #0,d0
        move.w  (a3)+,d0
        move.l  d0,(a1)+
        dbf     d1,.rw
        lea     t_recl(pc),a0
        move.l  a2,a1
        bsr     printf
        dbf     d5,.rln
.rout:  movem.l (sp)+,d2-d7/a2-a6
        rts

; ---- COP: display registers written by the copper list on display ----
cop:
        movem.l d2-d7/a2-a6,-(sp)
        lea     args,a1
        move.l  d4,(a1)
        lea     t_lst(pc),a0
        bsr     printf
        move.l  4.w,a6
        jsr     -132(a6)                ; Forbid
        move.l  gfxbase(pc),a0
        move.l  0(a0,d4.w),a0           ; gb_LOFlist / gb_SHFlist
        lea     cbuf,a1
        move.l  a0,d0
        beq.s   .cempty
        move.w  #799,d0
.ccp:   move.w  (a0)+,(a1)+
        dbf     d0,.ccp
        bra.s   .ccopied
.cempty:
        move.l  #$fffffffe,(a1)
.ccopied:
        move.l  4.w,a6
        jsr     -138(a6)                ; Permit
        lea     cbuf,a3
        lea     args,a2
        move.w  #399,d5
        moveq   #0,d6                   ; last WAIT
.clp:   moveq   #0,d0
        moveq   #0,d1
        move.w  (a3)+,d0
        move.w  (a3)+,d1
        cmp.w   #$ffff,d0
        bne.s   .cnz
        cmp.w   #$fffe,d1
        beq.s   .cdone
.cnz:   btst    #0,d0
        beq.s   .cmove
        move.l  d0,d6
        bra.s   .cnext
.cmove: and.w   #$1fe,d0
        lea     copregs(pc),a0
.cfind: move.w  (a0)+,d2
        bmi.s   .cnext
        cmp.w   d2,d0
        bne.s   .cfind
        move.l  d6,(a2)
        move.l  d0,4(a2)
        move.l  d1,8(a2)
        lea     t_cop(pc),a0
        move.l  a2,a1
        bsr     printf
.cnext: dbf     d5,.clp
.cdone: movem.l (sp)+,d2-d7/a2-a6
        rts

copregs: dc.w   $08e,$090,$092,$094,$0e0,$100,$102,$104,$106,$108,$10a,$1dc,$1e4,$1fc
        dc.w    $1c0,$1c2,$1c4,$1c6,$1c8,$1ca,$1cc,$1ce,$1de,$1e0,$1e2,-1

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

; MonitorSpec: total_rows, total_colorclocks, DeniseMaxDisplayColumn,
; BeamCon0, min_row, ms_xoffset, ms_yoffset, ms_LegalView, DeniseMinDisplayColumn
mstab:  dc.w    34,36,38,40,42,62,64,66,68,70,72,82,-1
; DimensionInfo: MaxRaster, Nominal, MaxOScan, VideoOScan, TxtOScan, StdOScan
dimtab: dc.w    22,24,26,28,30,32,34,36,38,40,42,44,46,48,50,52,54,56,58,60,62,64,-1
; MonitorSpec list: total_rows, DeniseMin, min_row, LegalView MinX/MinY
mltab:  dc.w    34,82,42,66,68,-1
; GfxBase: MaxDisplayRow, MaxDisplayColumn, MinDisplayColumn, TopLine,
; MonitorVBlank
gbtab:  dc.w    212,214,234,410,484,486,-1
; PAL:High Res: MaxOScan, TxtOScan
dimtab2: dc.w   34,36,38,40,50,52,54,56,-1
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
t_gb:   dc.b    'GfxBase: MaxDisplayRow %ld MaxDisplayColumn %ld MinDisplayColumn %ld',10
        dc.b    '  TopLine %ld MonitorVBlank %ld-%ld current_monitor %lx',10,0
t_ml:   dc.b    '  %s @%lx rows %ld DeniseMin %ld min_row %ld LegalView %ld,%ld',10,0
t_ml2:  dc.b    '    flags %lx BeamCon0 %lx clocks %ld Special %lx',10
        dc.b    '    transform %lx translate %lx scale %lx maxoscan %lx videoscan %lx',10,0
t_spm:  dc.b    '    do_monitor %lx res %lx %lx %lx',10
        dc.b    '    hblank %ld-%ld vblank %ld-%ld hsync %ld-%ld vsync %ld-%ld',10,0
t_noname: dc.b  '?',0
t_vl:   dc.b    '  Intuition ViewLord DxOffset %ld DyOffset %ld',10,0
t_dims2: dc.b   'PAL:High Res MaxOScan %ld,%ld-%ld,%ld TxtOScan %ld,%ld-%ld,%ld',10,0
t_mntr: dc.b    '  ViewPos %ld,%ld Range %ld,%ld-%ld,%ld rows %ld clocks %ld MinRow %ld',10
        dc.b    '  DefaultViewPos %ld,%ld',10,0
t_rec:  dc.b    'mode %08lx record @%lx',10,0
t_recl: dc.b    '%06lx: %04lx %04lx %04lx %04lx %04lx %04lx %04lx %04lx',10,0
t_lst:  dc.b    'copper list at GfxBase+%ld',10,0
t_cop:  dc.b    'wait %04lx  %03lx = %04lx',10,0
t_after: dc.b   'SET: %ld PAL modes opened up',10,0
dosname: dc.b   'dos.library',0
gfxname: dc.b   'graphics.library',0
intname: dc.b   'intuition.library',0
        even
dosbase: dc.l   0
gfxbase: dc.l   0
count:  dc.l    0
varflag: dc.b   0
        even
intbase: dc.l   0
args:   ds.l    24
buf:    ds.b    100
cbuf:   ds.b    1604
