// ENABLE_RTG: the hdmi clocks are switched between the native clocks and the
// 800x600 RTG clocks by two DCS clock selectors (see amigaclks.v). The RTG
// clocks are only used for the rtg raster, all transfers between them and the
// system clocks go through synchronizers, dual clock block rams or registers
// that are only written while the rtg pixel side ignores them.
create_clock -name clk_hdmi_rtg -period 4.705 -waveform {0 2.352} [get_nets {clk_pixel_x5}] -add
create_clock -name clk_pix_rtg -period 23.529 -waveform {0 11.764} [get_pins {amigaclks/clk_div_5_rtg/clkdiv_inst/CLKOUT}]
set_clock_groups -asynchronous -group [get_clocks {clk_hdmi_rtg clk_pix_rtg}] -group [get_clocks {clk28 clk85 clk_hdmi clk_audio}]
