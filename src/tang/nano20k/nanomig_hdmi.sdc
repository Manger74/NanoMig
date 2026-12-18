create_clock -name clk_hdmi -period 7 -waveform {0 3} [get_pins {amigaclks/tmdsclk_inst/CLKOUT}]
create_generated_clock -name clk_hdmi_pixel -source [get_pins {amigaclks/tmdsclk_inst/CLKOUT}] -master_clock clk_hdmi -divide_by 5 [get_pins {amigaclks/clkdiv_inst/CLKOUT}]

// The hdmi audio sample words cross from the 48kHz audio clock into the pixel
// clock domain through a toggle handshake: the data is written a full audio
// period (~10us) before the synchronized toggle releases the capture, so the
// single cycle relationship the analyzer assumes here is meaningless. Left
// unconstrained the path is only met by lucky placement, and when it is not
// the captured sample words pick up wrong bits - audible as noisy samples.
set_false_path -from [get_regs {*packet_picker/audio_sample_word_transfer*}] -to [get_regs {*packet_picker/audio_sample_word_buffer*}]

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
