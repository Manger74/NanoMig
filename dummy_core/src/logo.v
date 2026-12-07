// logo.v - static picture, 720x576 visible inside 908x626 (NanoMig PAL timing)
//
// The picture is a plain background with two bitmap windows, symbol and
// text. Both are stored one after the other in logo.hex, so a simple
// counter is sufficient to address them. The LOGO_xxx defines are in logo.vh.
// tools/gen_hex.py creates all these files.

module logo (
  input             clk,
  input             reset,
  output reg        hs_n,
  output reg        vs_n,
  output     [17:0] rgb
);

// these counters run in parallel to cx/cy in hdmi.sv
reg [9:0] x, y;
always @(posedge clk) begin
  if(reset) begin
    x <= 10'd0;
    y <= 10'd0;
  end else if(x == 10'd907) begin
    x <= 10'd0;
    y <= (y == 10'd625)?10'd0:y + 10'd1;
  end else
    x <= x + 10'd1;

  // only used by the OSD, placed to center it on the visible area
  hs_n <= !(x >= 10'd742 && x < 10'd814);
  vs_n <= !(y >= 10'd601 && y < 10'd606);
end

// hdmi.sv expects pixel n at cx = n+1, rom and palette take two cycles
wire visible =
  (x >= `LOGO_SYM_X-1 && x < `LOGO_SYM_X+`LOGO_SYM_W-1 && y >= `LOGO_SYM_Y && y < `LOGO_SYM_Y+`LOGO_SYM_H) ||
  (x >= `LOGO_TXT_X-1 && x < `LOGO_TXT_X+`LOGO_TXT_W-1 && y >= `LOGO_TXT_Y && y < `LOGO_TXT_Y+`LOGO_TXT_H);

reg [7:0]  pixels [0:`LOGO_PIXELS-1];
reg [17:0] palette [0:255];
initial begin
  $readmemh("logo.hex", pixels);
  $readmemb("logo_palette.mem", palette);
end

reg [15:0] addr;
reg [7:0]  index;
reg [17:0] color;
reg [1:0]  visibleD;
always @(posedge clk) begin
  if(y == 10'd625) addr <= 16'd0;
  else if(visible) addr <= addr + 16'd1;

  index    <= pixels[addr];
  color    <= palette[index];
  visibleD <= { visibleD[0], visible };
end

assign rgb = visibleD[1]?color:`LOGO_BACKGROUND;

endmodule
