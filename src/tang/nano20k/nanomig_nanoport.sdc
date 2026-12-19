// nanoport: the TX frame is read out in the clock domain of the MCU SPI clock
// (spi_io_clk, behind the internal/external companion multiplexer). Without a
// constraint the analyzer assumes 100 MHz for it. 20ns leaves margin above the
// 19.2 MHz the Companion uses. The SPI and clk28 domains are asynchronous.
create_clock -name clk_spi_int -period 20 -waveform {0 10} [get_nets {spi_io_clk}] -add
