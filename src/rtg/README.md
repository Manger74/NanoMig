# RTG for NanoMig (work in progress)

## MiSTle GW5A-25 (branch GW5A25_RTG)

On the MiSTle GW5A-25 AGA build (`gw_sh scripts/build.tcl gw5a_25 aga`, or the
IDE project `gowin_prj/nanomig_mistle_gw5a_25_aga.gprj`) RTG is enabled with the
define `ENABLE_RTG`. Differences to the Tang Nano 20K version described below:

- The 28MHz system clock is the native HDMI pixel clock on this board and cannot
  be re-tuned. The RTG raster therefore uses a fourth output of the system PLL
  (850MHz / 4 = 212.5MHz, `mistle/gw5a_25/gowin_pll/pll_142m_rtg.v`), divided by 5
  to a 42.5MHz pixel clock. Two DCS clock selectors in
  `mistle/gw5a_25/amigaclks.v` switch the HDMI clocks, the HDMI output is held in
  reset while switching (`top.sv`).
- RTG raster: 800x600 active, 1056x670 total, hsync 40/128, vsync 1/4, positive
  sync polarity, 40.2kHz / 60.1Hz (VESA 800x600@60 is 40MHz / 628 lines).
- The SDRAM is 16 bit wide, a burst delivers 8 instead of 16 bytes. The usable
  bandwidth is about half of the Tang Nano 20K: an unrepeated 800 or 640 pixel row
  needs 100 or 80 of the ~176 SDRAM slots of a line. Modes with vertical repeat
  (400x300, 320x240, 800x300, ...) have plenty of headroom, 640x480 8 bit works with
  moderate chipset load, 800x600 16 bit without repeat does not fit.
- The framebuffer register takes the cpu address. It is translated into the SDRAM
  address of the `ENABLE_RAM32` memory map for every burst, so the framebuffer may
  sit anywhere in the 8MB Zorro II fast ram ($200000-$9FFFFF).
- The OSD is shown on top of the RTG picture (18 bit colour path of the OSD).
- `sim/run_rtg.sh MEM16` simulates the chain with the 16 bit SDRAM and the
  GW5A-25 memory map.

The P96 driver `amiga/minimig.card` is used unchanged. Its built-in timing values
(39.9MHz, 628 lines) only affect the refresh rate Picasso96 reports.

## Tang Nano 20K 020 build

Picasso96 style graphics for the AGA build. The picture lives in fast RAM and is
scanned out through an additional read port of the SDRAM controller
(`../misc/sdram.sv`, `ENABLE_RTG`). While RTG is enabled the HDMI output runs
800x600@60, otherwise the native Amiga video is shown. No OSD over RTG yet.

Supported pictures: 8 bit palette, 16 bit RGB565 and RGB555, repeated up to 4x
horizontally and 3x vertically (400x300 is shown doubled), placed by a viewport
inside the 800x600 display. The register layout is the one of the MiSTle MiniMig
RTG core, so its P96 driver (adapted here, see below) works.

Build (from `src/`, Gowin IDE installed in `$HOME/gowin`):

    export PATH=$PATH:$HOME/gowin/IDE/bin
    export QT_QPA_PLATFORM=minimal
    gw_sh scripts/build_020_video.tcl rtg

Other variants: `vmodes` (video mode logic only, native video), `test800x600`
(test pattern), `rtgled` and `rtgdbg` (bring-up variants, see the
header of `scripts/build_020_video.tcl`).

`sim/run_vmode.sh` checks the sync generator, `sim/run_rtg.sh` the RTG chain.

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
