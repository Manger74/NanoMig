module amigaclks (
        // System clocks
        input clk_in,
        output clk_7m,
        output clk_28m,
        output clk_85m,
        output clk_sdram,
        output locked,
        // video clocks
        input vidmode,  // 1: 28MHz pixel clock, 0: 42.5MHz pixel clock (RTG, only with ENABLE_RTG)
        output clk_tmds,
        output clk_pixel,
        output video_locked
);

// Clocks are derived from 50Mhz
// HDMI clock:  141.666 MHz
// Pixel clock: 28.333 MHz (HDMI/5)
// SDRAM and flash clock: 85 MHz
// Amiga clock: 7.08333 (Pixel/4)

// -> The resulting effective Amiga clock slightly below NTSC's 7.15909 and
// close to PAL's 7.09379 Mhz

`define PIXEL_CLOCK 28333333

`ifdef ENABLE_RTG
// RTG: the pll additionally generates 212.5MHz, the 5x clock of the 800x600
// RTG raster (42.5MHz pixel clock). Since clk_28m is the native pixel clock
// and must not change, the hdmi clocks are switched by two glitch free clock
// selectors (DCS): vidmode = 1 selects the native clocks (141.67MHz / 28.33MHz),
// vidmode = 0 the RTG clocks (212.5MHz / 42.5MHz). The hdmi output is held in
// reset while switching (see top.sv).
wire clk_tmds_nat;
wire clk_tmds_rtg;
wire clk_pixel_rtg;

pll_142m_rtg pll_hdmi (
    .clkout0(clk_tmds_nat),
    .clkout1(clk_85m),
    .clkout2(clk_sdram),   // 270deg phase shifted
    .clkout3(clk_tmds_rtg),
    .mdclk(clk_in),
    .lock(locked),
    .clkin(clk_in)
);

Gowin_CLKDIV clk_div_5 (
    .hclkin(clk_tmds_nat), // input hclkin
    .resetn(locked),     // input resetn
    .clkout(clk_28m)     // output clkout
);

Gowin_CLKDIV clk_div_5_rtg (
    .hclkin(clk_tmds_rtg),
    .resetn(locked),
    .clkout(clk_pixel_rtg)
);

wire [3:0] dcs_sel = vidmode ? 4'b0001 : 4'b0010;

DCS dcs_tmds (
    .CLKIN0(clk_tmds_nat),
    .CLKIN1(clk_tmds_rtg),
    .CLKIN2(1'b0),
    .CLKIN3(1'b0),
    .CLKSEL(dcs_sel),
    .SELFORCE(1'b0),
    .CLKOUT(clk_tmds)
);
defparam dcs_tmds.DCS_MODE = "RISING";

DCS dcs_pixel (
    .CLKIN0(clk_28m),
    .CLKIN1(clk_pixel_rtg),
    .CLKIN2(1'b0),
    .CLKIN3(1'b0),
    .CLKSEL(dcs_sel),
    .SELFORCE(1'b0),
    .CLKOUT(clk_pixel)
);
defparam dcs_pixel.DCS_MODE = "RISING";

`else
pll_142m pll_hdmi (
    .clkout0(clk_tmds),
    .clkout1(clk_85m),
    .clkout2(clk_sdram),   // 270deg phase shifted
`ifndef PLL_NO_MDCLK
    .mdclk(clk_in),
`endif
    .lock(locked),
    .clkin(clk_in)
);

Gowin_CLKDIV clk_div_5 (
    .hclkin(clk_tmds), // input hclkin
    .resetn(locked),     // input resetn
    .clkout(clk_pixel)     // output clkout
);

assign clk_28m = clk_pixel;   
`endif

// WARNING: the following is unsed and thus untested   
// divide clk28m by 4 to get clk_7m
reg [1:0] clk_div;   
always @(posedge clk_28m)
  clk_div <= clk_div + 2'd1;

assign clk_7m = clk_div[1];      
assign video_locked = locked;   
   
endmodule
