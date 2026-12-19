// nanoport: the TX frame is read out in the clock domain of the MCU SPI clock
// (spi_io_clk in top.sv). That is a LUT multiplexer between the internal
// (spi_sclk) and the external companion (companion_clk), its net has no fixed
// name after synthesis, so both clock pins are constrained instead. Without a
// constraint the analyzer assumes 100 MHz. 20ns leaves margin above the
// 19.2 MHz the Companion uses. The SPI and clk28 domains are asynchronous.
create_clock -name clk_spi_int -period 20 -waveform {0 10} [get_ports {spi_sclk}] -add
create_clock -name clk_spi_ext -period 20 -waveform {0 10} [get_ports {companion_clk}] -add
