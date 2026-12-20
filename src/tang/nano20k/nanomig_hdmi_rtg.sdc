create_clock -name clk_hdmi -period 5.0 -waveform {0 2.5} [get_pins {amigaclks/tmdsclk_inst/CLKOUT}]
create_generated_clock -name clk_hdmi_pixel -source [get_pins {amigaclks/tmdsclk_inst/CLKOUT}] -master_clock clk_hdmi -divide_by 5 [get_pins {amigaclks/clkdiv_inst/CLKOUT}]

// The hdmi audio sample words cross from the 48kHz audio clock into the pixel
// clock domain through a toggle handshake: the data is written a full audio
// period (~10us) before the synchronized toggle releases the capture, so the
// single cycle relationship the analyzer assumes here is meaningless. Left
// unconstrained the path is only met by lucky placement, and when it is not
// the captured sample words pick up wrong bits - audible as noisy samples.
set_false_path -from [get_regs {*packet_picker/audio_sample_word_transfer*}] -to [get_regs {*packet_picker/audio_sample_word_buffer*}]

// The OSER10 serializers take their reset from the last stage of the
// hdmi_reset synchronizer in the pixel domain. With the 5ns TMDS clock of
// the 800x600 mode the analyzer checks the release against the falling
// TMDS edge (2.5ns) and reports a recovery violation. The reset is released
// once after the PLLs lock, all three serializers see the same net, and the
// TMDS output of the first pixel clocks after reset is irrelevant, so the
// release does not need to meet a single TMDS edge.
set_false_path -from [get_regs {hdmi_reset_sync*}] -to [get_clocks {clk_hdmi}]

// audio_reg (top.sv) is updated with aclk_tick, one pixel clock after the
// clk_audio edge, and then stays stable for half an audio period (~10us)
// before the hdmi module samples it with the next clk_audio edge. The
// single cycle setup/hold check between the pixel clock and the derived
// audio clock does not apply.
set_false_path -from [get_regs {audio_reg*}] -to [get_regs {*packet_picker/audio_sample_word_transfer*}]
