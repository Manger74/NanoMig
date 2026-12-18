# RTG for the NanoMig AGA/020 build on the Tang Nano 20K (work in progress)

Picasso96 style graphics for the AGA build. The picture lives in fast RAM and is
scanned out through an additional read port of the SDRAM controller
(`../misc/sdram.sv`, `ENABLE_RTG`). While RTG is enabled the HDMI output runs
800x600@60, otherwise the native Amiga video is shown.

Supported pictures: 8 bit palette, 16 bit RGB565 and RGB555, repeated up to 4x
horizontally and 3x vertically (400x300 is shown doubled), placed by a viewport
inside the 800x600 display. The register layout is the one of the MiSTle MiniMig
RTG core, so its P96 driver (adapted here, see below) works.

Build (from `src/`, Gowin IDE installed in `$HOME/gowin`):

    export PATH=$PATH:$HOME/gowin/IDE/bin
    export QT_QPA_PLATFORM=minimal
    gw_sh scripts/build.tcl nano20k aga rtg

The options `rtg` and `rtglite` of `scripts/build.tcl` (Tang Nano 20K, only
together with `aga`) add `HDMI_VIDEO_MODES`, `ENABLE_RTG` (and `RTG_LITE`), the
scanout source and a tmds clock constraint for 199.5 MHz
(`tang/nano20k/nanomig_hdmi_rtg.sdc`). To make room the RTG builds have no
drive sounds (no buzzer pin) and no virtual AT modem (`ENABLE_AT_MODEM`). The bitstream is
`impl/pnr/nanomig_tang_nano20k_aga_rtg.fs` (`..._rtglite.fs`).

The 800x600 raster is the `ext_mode` of `hdmi/hdmi.sv`: while it is selected
the HDMI output runs free and does not sync to the Amiga raster. The OSD is drawn
over the RTG picture as well (6 bit per colour where the OSD is visible).

`sim/run_vmode.sh` checks the 800x600 sync generator, `sim/run_rtg.sh` the RTG chain.

## Lite variant (`rtglite`)

`gw_sh scripts/build.tcl nano20k aga rtglite` builds the core with
`rtg_video_lite.sv` instead of `rtg_video.sv`: 8 bit palette only, the picture
always fills the whole 800x600 display (no repeat, no viewport, no 16 bit
formats). Same registers; `$104/$106/$114/$118-$120` are ignored. The line buffer
needs one block RAM instead of two (yosys estimate: 175 instead of 318 LUTs,
120 instead of 160 ALUs, 223 instead of 364 FFs, 2 instead of 3 BSRAMs).

Driver: `amiga/cards/minimig_lite.card` (built by `build_card.sh` with `RTG_LITE`,
which writes both cards to `amiga/cards/`),
copied to `LIBS:Picasso96/minimig.card`. It offers only CLUT and only the
800x600 mode, and takes 512 KB video memory (one screen is 480000 bytes). The
tooltype `VIDEOMEMORY=1..7` still selects 1..7 MB; remove it or set
`VIDEOMEMORY=0` for 512 KB. In Picasso96Mode create only 800x600 CLUT.

`sim/run_rtg_lite.sh` checks the lite chain (stride 800 and 1024, with and
without 50 % SDRAM load, switch off with stopped pixel clock).

## Registers (CPU window `$B80000`)

| offset      | function |
|-------------|----------|
| `$100/$102` | framebuffer byte address (long write, high word first, bits 3:0 ignored) |
| `$104`      | bit 15: 8 bit palette mode |
| `$106`      | 1: RGB565, 2: RGB555 |
| `$10c`      | status (read): bit 0 vblank, bit 2 row fetch overrun, bit 3 scanout active |
| `$10e`      | id `$8321` |
| `$110`      | bit 0: show RTG (switches HDMI to 800x600) instead of the native video |
| `$114`      | bits 1:0 horizontal repeat-1, bits 3:2 vertical repeat-1 |
| `$116`      | source stride in 16 byte units |
| `$118/$11a` | viewport horizontal start/stop in 16 pixel units (stop exclusive) |
| `$11c/$11e` | viewport vertical start/stop in 16 line units (stop exclusive) |
| `$120`      | visible source row length in 16 byte units |
| `$400-$7ff` | palette, 256 entries `$00RRGGBB`, written as two words (high first) |

Not implemented: the split screen / second framebuffer registers (`$08/$0A/$12`)
and the vblank interrupt (status bit 1 never gets set).

The framebuffer address is a CPU address in fast RAM (`$200000-$7FFFFF`), which is
the same byte address in the SDRAM. Stride and bytes per row must be multiples of
16. The configuration is taken over at the start of every vblank.

Bandwidth: one source row has to be fetched within one line time (two or three
with vertical repeat). In the simulation (`sim/tb_rtg.sv`, random chipset like load
on port 1) 800x600 16 bit with 3x vertical repeat holds at 50 % load. The overrun bit
in the status register shows lost rows.

## P96 driver

`amiga/minimig.card` is the MiSTle `minimig.card` (A. M. Robinson, LGPL 2.1)
with the NanoMig raster: 800x600, 1056x628 total, 39.9 MHz pixel clock, sync
40/128 and 1/4, and without the vblank interrupt flag. Source:
`amiga/minimig.card.asm`, build: `amiga/build_card.sh` (needs vasm, the NDK
includes and the P96 developer files from `mheyer32/p96drivers`, paths via
`NDK_INC` and `P96_INC`).

Installation (as for MiSTle):

1. Install Picasso96, in `DEVS:Monitors` rename the Picasso96 monitor to `Minimig`
   and set `BOARDTYPE=minimig` in the Picasso96 settings.
2. Copy `minimig.card` to `LIBS:Picasso96/`.
3. In Picasso96Mode create modes that fit into 800x600: 800x600 (the full
   viewport), 400x300 (2x2 repeat, up to 288 rows), 640x480 centered, ... in CLUT,
   RGB565 and RGB555.

`amiga/rtgdemo.asm` is a small test program that needs no Picasso96 (XOR pattern
400x300 in 8 bit, left mouse button ends).

## Simulation

`sim/run_sdram.sh` tests the SDRAM controller with the RTG port (pin level model),
`sim/run_rtg.sh` the whole chain register writes -> rtg_video -> SDRAM -> pixels
for four display configurations. Both need Verilator
(`VERILATOR=verilator-cli bash run_rtg.sh`).
