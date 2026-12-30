; kaltnext.s - make the next start a Kickstart cold start
;
; Clears ExecBase->ChkBase and returns. The running system goes on as usual,
; but the next reset (or the next core loaded into the FPGA, the sdram keeps
; its contents) finds no valid ExecBase and runs the full cold start.
;
; Build: ./build_ff800x600.sh kaltnext

        section code
start:  move.l  4.w,a6
        clr.l   38(a6)                  ; ChkBase: ExecBase no longer valid
        moveq   #0,d0
        rts
