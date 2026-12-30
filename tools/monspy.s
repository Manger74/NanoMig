; monspy.s - log how an AmigaOS monitor driver adds its modes
;
;   monspy >file [driver]      default SYS:Storage/Monitors/Euro72
;
; Preparation for a SuperPAL monitor driver: the calls that add a monitor to
; the display database are private. monspy hooks them, runs a driver of the
; installed OS, removes the hooks and prints all calls with their data, then
; every MonitorSpec and every mode record. It changes nothing itself; the
; modes added by the driver stay until the next reset.
;
; Build: ./build_ff800x600.sh monspy

NFUNC   equ 8
DLEN    equ 192                         ; data bytes kept per call
ESIZE   equ 32+DLEN                     ; func,a0,a1,d0,d1,d2,len,result,data
NENT    equ 400

        section code

start:  movem.l d2-d7/a2-a6,-(sp)
        lea     cmd,a1                  ; copy the argument, strip newline
        move.l  a1,a2
.arg:   subq.l  #1,d0
        bmi.s   .argend
        move.b  (a0)+,d1
        cmp.b   #' ',d1
        bcs.s   .argend
        cmp.l   #cmd+250,a1
        bcc.s   .argend
        move.b  d1,(a1)+
        bra.s   .arg
.argend:
        cmp.l   a1,a2
        bne.s   .hasarg
        lea     defcmd,a2
.hasarg:
        clr.b   (a1)
        move.l  4.w,a6
        lea     dosname,a1
        moveq   #37,d0
        jsr     -552(a6)                ; OpenLibrary
        move.l  d0,dosbase
        beq     .exit
        lea     gfxname,a1
        moveq   #39,d0
        jsr     -552(a6)
        move.l  d0,gfxbase
        beq     .nogfx
        move.l  #ESIZE*(NENT+1),d0      ; last entry = overflow
        move.l  #$10001,d1              ; MEMF_PUBLIC|MEMF_CLEAR
        jsr     -198(a6)                ; AllocMem
        move.l  d0,logmem
        beq     .nomem

        lea     t_run,a0
        lea     args,a1
        move.l  a2,(a1)
        bsr     printf

        ; ---- hooks in, run the driver, hooks out ----
        move.l  4.w,a6
        jsr     -132(a6)                ; Forbid
        lea     lvos,a3
        lea     stubs,a4
        lea     orig,a5
        moveq   #NFUNC-1,d7
.in:    move.l  gfxbase,a1
        move.w  (a3)+,a0
        move.l  (a4)+,d0
        jsr     -420(a6)                ; SetFunction
        move.l  d0,(a5)+
        dbf     d7,.in
        jsr     -138(a6)                ; Permit

        move.l  dosbase,a6
        move.l  a2,d1
        moveq   #0,d2
        jsr     -606(a6)                ; SystemTagList
        move.l  d0,d6

        move.l  4.w,a6
        jsr     -132(a6)
        lea     lvos,a3
        lea     orig,a5
        moveq   #NFUNC-1,d7
.out:   move.l  gfxbase,a1
        move.w  (a3)+,a0
        move.l  (a5)+,d0
        jsr     -420(a6)
        dbf     d7,.out
        jsr     -138(a6)

        lea     t_rc,a0
        lea     args,a1
        move.l  d6,(a1)
        move.l  nlog,4(a1)
        bsr     printf

        ; ---- logged calls ----
        move.l  nlog,d7
        cmp.l   #NENT,d7
        bls.s   .nok
        move.l  #NENT,d7
.nok:   move.l  logmem,a3
.ent:   subq.l  #1,d7
        bmi.s   .entend
        lea     args,a1
        move.l  (a3),d0
        lea     names,a0
        move.l  0(a0,d0.l),(a1)
        move.l  4(a3),4(a1)
        move.l  8(a3),8(a1)
        move.l  12(a3),12(a1)
        move.l  16(a3),16(a1)
        move.l  20(a3),20(a1)
        move.l  28(a3),24(a1)
        lea     t_call,a0
        bsr     printf
        lea     32(a3),a2
        move.l  24(a3),d4
        moveq   #0,d5                   ; print offsets
        bsr     dump
        lea     ESIZE(a3),a3
        bra.s   .ent
.entend:
        ; ---- MonitorSpecs ----
        move.l  gfxbase,a3
        move.l  384(a3),a3              ; gb_MonitorList
.mon:   tst.l   (a3)
        beq.s   .monend
        lea     args,a1
        move.l  10(a3),(a1)
        bne.s   .mname
        move.l  #t_none,(a1)
.mname: move.l  a3,4(a1)
        lea     t_mon,a0
        bsr     printf
        move.l  a3,a2
        move.l  #160,d4
        bsr     dump
        move.l  44(a3),d0               ; ms_Special
        beq.s   .monnx
        move.l  d0,a2
        lea     args,a1
        move.l  d0,(a1)
        lea     t_spc,a0
        bsr     printf
        moveq   #58,d4
        bsr     dump
.monnx: move.l  (a3),a3
        bra.s   .mon
.monend:
        ; ---- every mode record ----
        moveq   #-1,d3
.mode:  move.l  gfxbase,a6
        move.l  d3,d0
        jsr     -732(a6)                ; NextDisplayInfo
        move.l  d0,d3
        cmp.l   #-1,d3
        beq.s   .modend
        jsr     -726(a6)                ; FindDisplayInfo
        tst.l   d0
        beq.s   .mode
        move.l  d0,a2
        lea     args,a1
        move.l  d3,(a1)
        move.l  d0,4(a1)
        lea     t_mode,a0
        bsr     printf
        moveq   #64,d4
        bsr     dump
        bra.s   .mode
.modend:
        ; ---- root, some modes: follow the pointers one level ----
        move.l  gfxbase,a3
        move.l  406(a3),d0              ; gb_DisplayInfoDataBase
        moveq   #0,d3
        bsr     deep
        lea     deepids,a4
.dp:    move.l  (a4)+,d3
        beq.s   .dpend
        move.l  gfxbase,a6
        move.l  d3,d0
        jsr     -726(a6)
        bsr     deep
        bra.s   .dp
.dpend:
        move.l  4.w,a6
        move.l  logmem,a1
        move.l  #ESIZE*(NENT+1),d0
        jsr     -210(a6)                ; FreeMem
.nomem: move.l  4.w,a6
        move.l  gfxbase,a1
        jsr     -414(a6)                ; CloseLibrary
.nogfx: move.l  4.w,a6
        move.l  dosbase,a1
        jsr     -414(a6)
.exit:  moveq   #0,d0
        movem.l (sp)+,d2-d7/a2-a6
        rts

; ---- hooks: every stub leaves an entry slot and its table offset on the stack
stub0:  subq.l  #4,sp
        pea     0.w
        bra.s   hook
stub1:  subq.l  #4,sp
        pea     4.w
        bra.s   hook
stub2:  subq.l  #4,sp
        pea     8.w
        bra.s   hook
stub3:  subq.l  #4,sp
        pea     12.w
        bra.s   hook
stub4:  subq.l  #4,sp
        pea     16.w
        bra.s   hook
stub5:  subq.l  #4,sp
        pea     20.w
        bra.s   hook
stub6:  subq.l  #4,sp
        pea     24.w
        bra.s   hook
stub7:  subq.l  #4,sp
        pea     28.w
hook:   movem.l d0-d7/a0-a6,-(sp)       ; 60 bytes; 60 = offset, 64 = entry
        move.l  60(sp),d7
        move.l  4.w,a6
        jsr     -132(a6)                ; Forbid (keeps all registers)
        move.l  nlog,d6
        cmp.l   #NENT,d6
        bcs.s   .room
        move.l  #NENT,d6
.room:  addq.l  #1,nlog
        jsr     -138(a6)                ; Permit
        mulu    #ESIZE,d6
        add.l   logmem,d6
        move.l  d6,64(sp)
        move.l  d6,a5
        movem.l (sp),d0-d2              ; arguments again (Permit: d0/d1/a0/a1)
        movem.l 32(sp),a0-a1
        move.l  d7,(a5)+
        move.l  a0,(a5)+
        move.l  a1,(a5)+
        move.l  d0,(a5)+
        move.l  d1,(a5)+
        move.l  d2,(a5)+
        lea     kinds,a2
        move.l  0(a2,d7.l),d3           ; 0 no data, 1 (a1) d0 bytes, else (a0)
        beq.s   .len
        cmp.l   #1,d3
        bne.s   .reca0
        move.l  d0,d3
        move.l  a1,a0
        cmp.l   #DLEN,d3
        bls.s   .reca0
        move.l  #DLEN,d3
.reca0: move.l  a0,d4
        beq.s   .nodat
        btst    #0,d4
        beq.s   .len
.nodat: moveq   #0,d3
.len:   move.l  d3,(a5)+
        clr.l   (a5)+                   ; result
        bra.s   .cpt
.cp:    move.b  (a0)+,(a5)+
.cpt:   dbf     d3,.cp
        lea     orig,a0
        move.l  0(a0,d7.l),60(sp)       ; offset -> original function
        movem.l (sp)+,d0-d7/a0-a6
        pea     .back(pc)
        move.l  4(sp),-(sp)
        rts                             ; call the original
.back:  move.l  a0,(sp)
        move.l  4(sp),a0
        move.l  d0,28(a0)
        move.l  (sp)+,a0
        addq.l  #4,sp
        tst.l   d0
        rts

; ---- d0 = record, d3 = mode id: dump it and what its first 16 longs point to
deep:   movem.l d2-d7/a2-a6,-(sp)
        move.l  d0,d6
        beq.s   .dout
        move.l  d0,a2
        move.l  d0,a3
        lea     args,a1
        move.l  d3,(a1)
        move.l  d0,4(a1)
        lea     t_deep,a0
        bsr     printf
        moveq   #96,d4
        bsr     dump
        moveq   #0,d7
.dl:    move.l  0(a3,d7.l),d5
        btst    #0,d5
        bne.s   .dnx
        cmp.l   #$1000,d5
        bcs.s   .dnx
        cmp.l   #$f80000,d5             ; Kickstart
        bcs.s   .dram
        cmp.l   #$ffff00,d5
        bcs.s   .dok
        bra.s   .dnx
.dram:  move.l  4.w,a6
        move.l  d5,a1
        jsr     -534(a6)                ; TypeOfMem
        tst.l   d0
        beq.s   .dnx
.dok:   lea     args,a1
        move.l  d7,(a1)
        move.l  d5,4(a1)
        lea     t_ptr,a0
        bsr     printf
        move.l  d5,a2
        moveq   #96,d4
        bsr     dump
.dnx:   addq.l  #4,d7
        cmp.l   #64,d7
        bcs.s   .dl
.dout:  movem.l (sp)+,d2-d7/a2-a6
        rts

; ---- a2 = address, d4 = bytes: hex dump, 16 bytes per line
dump:   movem.l d2-d7/a2-a6,-(sp)
        moveq   #0,d5
.line:  cmp.l   d4,d5
        bcc.s   .dend
        lea     args,a1
        move.l  d5,(a1)+
        moveq   #3,d1
.lw:    move.l  (a2)+,(a1)+
        dbf     d1,.lw
        lea     t_line,a0
        lea     args,a1
        bsr     printf
        moveq   #16,d0
        add.l   d0,d5
        bra.s   .line
.dend:  movem.l (sp)+,d2-d7/a2-a6
        rts

; a0 = format, a1 = arguments
printf: movem.l d2/a6,-(sp)
        move.l  dosbase,a6
        move.l  a0,d1
        move.l  a1,d2
        jsr     -954(a6)                ; VPrintf
        movem.l (sp)+,d2/a6
        rts

        even
; GfxNew, GfxAssociate, OpenMonitor, FindDisplayInfo, AddDisplayInfo,
; AddDisplayInfoData, SetDisplayInfoData, GetDisplayInfoData
lvos:   dc.w    -660,-672,-714,-726,-738,-744,-750,-756
stubs:  dc.l    stub0,stub1,stub2,stub3,stub4,stub5,stub6,stub7
kinds:  dc.l    0,0,0,0,96,1,1,0
names:  dc.l    n0,n1,n2,n3,n4,n5,n6,n7
deepids: dc.l   $00029004,$000a9004,$00069024,0
n0:     dc.b    'GfxNew',0
n1:     dc.b    'GfxAssociate',0
n2:     dc.b    'OpenMonitor',0
n3:     dc.b    'FindDisplayInfo',0
n4:     dc.b    'AddDisplayInfo',0
n5:     dc.b    'AddDisplayInfoData',0
n6:     dc.b    'SetDisplayInfoData',0
n7:     dc.b    'GetDisplayInfoData',0
t_run:  dc.b    'monspy 1: running %s',10,0
t_rc:   dc.b    'rc %ld, %ld calls',10,0
t_call: dc.b    '%s a0 %08lx a1 %08lx d0 %08lx d1 %08lx d2 %08lx = %08lx',10,0
t_mon:  dc.b    'MonitorSpec %s @%08lx',10,0
t_spc:  dc.b    ' SpecialMonitor @%08lx',10,0
t_mode: dc.b    'mode %08lx @%08lx',10,0
t_deep: dc.b    'deep %08lx @%08lx',10,0
t_ptr:  dc.b    ' +%02lx -> %08lx',10,0
t_line: dc.b    '  %02lx: %08lx %08lx %08lx %08lx',10,0
t_none: dc.b    '?',0
defcmd: dc.b    'SYS:Storage/Monitors/Euro72',0
dosname: dc.b   'dos.library',0
gfxname: dc.b   'graphics.library',0
        even
dosbase: dc.l   0
gfxbase: dc.l   0
logmem: dc.l    0
nlog:   dc.l    0
orig:   ds.l    NFUNC
args:   ds.l    8
cmd:    ds.b    256
