# Deluxe core for the Tang Nano 20K

Experimental AGA core that combines several features which so far lived in
separate branches. Build it from `src/` with

    gw_sh scripts/build.tcl nano20k deluxe

The bitstream is `impl/pnr/nanomig_tang_nano20k_aga_deluxe.bin`, the IDE project
is `gowin_prj/nanomig_tang_nano20k_aga_deluxe.gprj`. The other build variants
are not affected.

| Feature | Define | Source branch |
|---|---|---|
| AGA, 68020 only (no CPU entry in the menu) | `ENABLE_AGA`, `ENABLE_TG68K_020_ONLY` | `ENABLE_TG68K_020_ONLY-newbuild` |
| NanoPort network card | `ENABLE_NANOPORT` | `NANO_PORT_LATEST`, see [NANOPORT.md](NANOPORT.md) |
| Flicker fixer | `ENABLE_FLICKER_FIXER` | `FLICKER_FIXER_FINAL` |
| SuperPAL 800x600 (needs the flicker fixer) | `ENABLE_FLICKER_FIXER` | `SuperPAL_800x600_FF` |
| FlashFloppy style drive sounds | `FF_DRIVE_SOUNDS` | `DRIVE_SOUNDS_FF` |
| CIA, Denise and joystick fixes | always on | `COMPATIBILITY_FIXES` |

Not included, to make room: the virtual AT modem and the sampled (HQ) drive
sounds. RTG and the 68EC030 are not part of this core.

While the flicker fixer is on, it uses SDRAM `$700000-$77FFFF`. Fast RAM is then
limited to 5 MB and Slow RAM to 1 MB. The switch takes effect with the next reset.
NanoPort needs an FPGA Companion firmware with nanoport support.

Taken from other branches as well:

- `cpu_wrapper`: select the nanoport data with its registered ack
  (`RTG_LITE_NANO_PORT`). Without it a core with turbo or Fast RAM did not boot.
- `tang/nano20k/nanomig_deluxe.sdc`: constraints for the Companion SPI clock, the
  HDMI audio clock and the HDMI reset (`68EC030`, constraints only).
