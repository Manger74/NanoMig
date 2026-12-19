// nanoport: the TX frame is read out in the clock domain of the MCU SPI clock
// (spi_io_clk in top.sv), a LUT multiplexer between the internal (spi_sclk) and
// the external companion (companion_clk). Clocks on the two pins do not
// propagate through it, so the clock is set on the mux output, which synthesis
// names mcu/n23_s1 (checked with Gowin 1.9.11.03, the analyzer otherwise
// derives "n23_38" at 100 MHz). 20ns leaves margin above the 19.2 MHz the
// Companion uses. The SPI and clk28 domains are asynchronous.
create_clock -name clk_spi -period 20 -waveform {0 10} [get_pins {mcu/n23_s1/F}] -add
