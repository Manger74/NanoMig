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
