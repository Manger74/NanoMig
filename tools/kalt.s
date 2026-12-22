; kalt.s - force a cold start of Kickstart without switching the power off
;
; Clears ExecBase->ChkBase and calls ColdReboot. On the reset exec finds no
; valid ExecBase and runs the full cold start (memory sizing, autoconfig)
; as after power-on, while the sdram keeps its contents.
;
; Build: ./build_ff800x600.sh kalt

        section code
start:  move.l  4.w,a6
        jsr     -120(a6)                ; Disable
        clr.l   38(a6)                  ; ChkBase: ExecBase no longer valid
        jsr     -726(a6)                ; ColdReboot (V36), does not return
        rts
