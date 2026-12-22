// nanomig_deluxe.sdc - constraints of the deluxe variant, taken from 71a5bc8 (68EC030 branch)

// SPI clock from the companion (onboard BL616 or external, muxed in top.sv,
// spi_io_clk is kept in synthesis for this). The mcu_spi module hands every
// received byte to the 28MHz domain through a synchronizer, so this clock is
// asynchronous to all PLL clocks. Without it the analyzer invents a 100MHz
// clock on the mux output and cannot relate it to clk28.
create_clock -name clk_spi -period 50 -waveform {0 25} [get_nets {spi_io_clk}] -add
set_clock_groups -asynchronous -group [get_clocks {clk_spi}] -group [get_clocks {clk28 clk85 clk_mem}]

// 48kHz hdmi audio clock, the msb of a phase accumulator in the pixel clock
// domain (see top.sv). audio_reg is updated one pixel clock after each
// clk_audio edge and then held for a full audio half period, so the pixel ->
// audio crossing has no meaningful single cycle relationship. Without this
// the analyzer assumes a 100MHz clock and reports random hold violations
// depending on placement.
create_clock -name clk_audio -period 20833 -waveform {0 10416} [get_nets {clk_audio}]
set_clock_groups -asynchronous -group [get_clocks {clk_audio}] -group [get_clocks {clk_hdmi_pixel}]

// hdmi_reset_sync is released synchronously to the pixel clock, but the
// OSER10 serializer reset is asynchronous and only held during PLL / video
// lock loss, so it has no timing relation to the fast TMDS clock.
set_false_path -from [get_regs {hdmi_reset_sync*}] -to [get_pins {hdmi/serializer/gwSer*/RESET}]
