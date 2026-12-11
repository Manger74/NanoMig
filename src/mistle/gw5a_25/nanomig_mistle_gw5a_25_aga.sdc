// do not edit, auto generated from:
// mistle/gw5a_25/nanomig_common.sdc
// mistle/gw5a_25/nanomig_tg68k.sdc
// mistle/gw5a_25/nanomig_rtg.sdc
// hdmi/video_mode.sdc

create_clock -name clk85 -period 11.764 -waveform {0 5.882} [get_ports {O_sdram_clk}] -add
create_clock -name clk_companion -period 50 -waveform {0 25} [get_ports {companion_clk}] -add
create_clock -name clk_hdmi -period 7 -waveform {0 3} [get_nets {clk_pixel_x5}] -add
create_clock -name clk_osc -period 20 -waveform {0 10} [get_ports {clk}] -add
create_clock -name clk_spi -period 11.764 -waveform {0 5.882} [get_ports {mspi_clk}] -add
create_clock -name clk28 -period 35.71 -waveform {0 17.85} [get_pins {amigaclks/clk_div_5/clkdiv_inst/CLKOUT}]
create_clock -name clk_audio -period 20833 -waveform {0 10416} [get_nets {clk_audio}]

// every multi cycle setup exception needs its hold counterpart, otherwise the
// hold analysis still assumes a single cycle relationship between the two
// domains and reports thousands of meaningless violations
set_multicycle_path -from [get_clocks {clk28}] -to [get_clocks {clk85}] 2
set_multicycle_path -from [get_clocks {clk28}] -to [get_clocks {clk85}] -hold 1
set_multicycle_path -from [get_clocks {clk85}] -to [get_clocks {clk28}] -start 2
set_multicycle_path -from [get_clocks {clk85}] -to [get_clocks {clk28}] -hold -start 1

set_false_path -from [get_cells {sysctrl/system_chipset*}]
set_false_path -from [get_cells {sysctrl/system_video*}]
set_false_path -from [get_cells {sysctrl/system_chipmem*}]
set_false_path -from [get_cells {sysctrl/system_slowmem*}]
set_false_path -from [get_cells {sysctrl/system_fastmem*}]
set_false_path -from [get_cells {sysctrl/system_volume*}]

// The disk length register reaches the blitter through the dma priority logic.
// Both live in the chipset, which advances on the 7MHz (and slower) clock
// enables, so these are multi cycle paths on the 28MHz clock.
set_multicycle_path -from [get_regs {*PAULA1/pf1/dsklen*}] -to [get_regs {*AGNUS1/bl1/*}] -setup -end 4
set_multicycle_path -from [get_regs {*PAULA1/pf1/dsklen*}] -to [get_regs {*AGNUS1/bl1/*}] -hold -end 3

// The hdmi audio sample words cross from the 48kHz audio clock into the pixel
// clock domain through a toggle handshake: the data is written a full audio
// period (~10us) before the synchronized toggle releases the capture, so the
// single cycle relationship the analyzer assumes here is meaningless. Left
// unconstrained the path is only met by lucky placement, and when it is not
// the captured sample words pick up wrong bits - audible as noisy samples.
set_false_path -from [get_regs {*packet_picker/audio_sample_word_transfer*}] -to [get_regs {*packet_picker/audio_sample_word_buffer*}]

// The pll lock (rLockOut of the pll init block, clk_osc domain) is an asynchronous
// reset: it clears the reset synchronizers in rst_sync and the clock dividers.
// Its release is resynchronized by the three stage chains in rst_sync, so the
// recovery/removal checks into the 28/85MHz domains do not apply.
set_false_path -from [get_regs {amigaclks/pll_hdmi/u_pll_init/rLockOut*}]
set_false_path -from [get_cells {sysctrl/system_turbo*}]
set_false_path -from [get_cells {sysctrl/system_cpu*}]
// the TG68K advances at most every second clk28 cycle (CPU_SLOW14 in
// cpu_wrapper.v), so all its internal register to register paths are
// true two cycle paths
set_multicycle_path -from [get_regs {*cpu_inst_p/*}] -to [get_regs {*cpu_inst_p/*}] -setup -end 2
set_multicycle_path -from [get_regs {*cpu_inst_p/*}] -to [get_regs {*cpu_inst_p/*}] -hold -end 1
// ENABLE_RTG: the hdmi clocks are switched between the native clocks and the
// 800x600 RTG clocks by two DCS clock selectors (see amigaclks.v).
//
// 5x clock: 141.67MHz (native, clk_hdmi) or 212.5MHz (rtg)
create_clock -name clk_hdmi_rtg -period 4.705 -waveform {0 2.352} [get_nets {clk_pixel_x5}] -add
// pixel clock behind the DCS: 28.33MHz (native, same clock as clk28) or 42.5MHz (rtg).
// Constrained with the faster rtg period, which covers both.
create_clock -name clk_pix_hdmi -period 23.529 -waveform {0 11.764} [get_pins {amigaclks/dcs_pixel/CLKOUT}]

// rtg_video clock domain crossings. The fetch request (address, length, buffer)
// is written by the pixel side a line before the toggle that starts the fetch
// passes the two stage synchronizer tgl_sync on the 85MHz side, so the payload
// is quasi static when it is used.
set_false_path -from [get_regs {rtg_video/f_toggle*}] -to [get_regs {rtg_video/tgl_sync*}]
set_false_path -from [get_regs {rtg_video/f_bursts*}] -to [get_regs {rtg_video/m_*}]
// f_bursts != 0 also gates the start of the fetch (mem_req, f_busy is merged into it), same quasi static payload
set_false_path -from [get_regs {rtg_video/f_bursts*}] -to [get_regs {rtg_video/mem_req*}]
set_false_path -from [get_regs {rtg_video/f_buf*}] -to [get_regs {rtg_video/m_*}]
set_false_path -from [get_regs {rtg_video/r_addr*}] -to [get_regs {rtg_video/m_*}]
// single bit flags into two stage synchronizers
set_false_path -to [get_regs {rtg_video/en_sync_*}]
set_false_path -to [get_regs {rtg_video/ovr_sync*}]
set_false_path -to [get_regs {rtg_video/vblank_sync*}]
set_false_path -to [get_regs {rtg_video/active_sync*}]
set_false_path -to [get_regs {rtg_mode_pix*}]
// the rtg configuration is copied into the pixel domain in the vertical blank,
// it has been stable for many lines by then
set_false_path -from [get_regs {rtg_video/reg_*}] -to [get_regs {rtg_video/p_*}]

// the hdmi reset is released a long time after the clock switch, the serializer
// reset does not need to meet a single 5x clock cycle
set_false_path -from [get_regs {hdmi_reset_sync*}] -to [get_clocks {clk_hdmi}]
set_false_path -from [get_regs {hdmi_reset_sync*}] -to [get_clocks {clk_hdmi_rtg}]
// Agnus supplies PAL/NTSC, the long-field flag, interlace, and native raster timing to HDMI.
set_false_path -from [get_regs {*minimig/AGNUS1/bc1/display_pal*}] -to [get_regs {hdmi/*}]
set_false_path -from [get_regs {*minimig/AGNUS1/bc1/long_frame*}] -to [get_regs {hdmi/*}]
set_false_path -from [get_regs {*minimig/AGNUS1/bc1/lace*}] -to [get_regs {hdmi/*}]
set_false_path -from [get_regs {*minimig/AGNUS1/bc1/native_timing*}] -to [get_regs {hdmi/*}]

// The companion controller supplies the HDMI screen mode.
set_false_path -from [get_regs {sysctrl/system_video_screen*}] -to [get_regs {hdmi/*}]
