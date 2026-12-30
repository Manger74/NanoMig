// tb_flash.v - flash_dspi.v against a simple dual IO flash model with pad and
// routing delays, reads words like the kickstart copy state machine in top.sv
// parameters: CLK28 1: 28.5MHz, inverted flash clock, 0: 85.5MHz, shifted clock
//             TOUT  delay FPGA register -> flash pin (data, not clock) in ns
//             TIN   delay flash pin -> FPGA register in ns, on top of TV
`timescale 1ns/1ps
module tb_flash;
parameter CLK28 = 1;
parameter real TOUT = 5;
parameter real TIN  = 5;
parameter real TV   = 6;       // W25Q64 clock low to output valid
real per;
reg clk = 0, sck = 0;
initial begin
  per = CLK28 ? 35.088 : 11.696;
  forever #(per/2) clk = ~clk;
end
// clk_85m_shifted: PSDA 1100 = 270 degrees
always @(clk) if (CLK28) sck <= ~clk; else sck <= #(per*0.75) clk;

reg resetn = 0, cs = 0;
reg [22:0] a = 23'h200000;
wire [15:0] dout; wire ready, busy, csn, di, dq1;
pullup(di); pullup(dq1);
flash dut(.clk(clk), .resetn(resetn), .ready(ready), .address(a), .cs(cs), .dout(dout),
  .mspi_cs(csn), .mspi_di(di), .mspi_hold(), .mspi_wp(), .mspi_do(dq1), .busy(busy));

// ---- flash model ----
function [15:0] rom(input [22:0] w); rom = {w[7:0],8'h5a} ^ (w * 16'h9e37) ^ {w[22:8],1'b1}; endfunction
wire f_cs, f_d0, f_d1;
assign #(TOUT) f_cs = csn;
assign #(TOUT) f_d0 = di;
assign #(TOUT) f_d1 = dq1;
reg        cont = 0;           // continuous read mode, no command byte
integer    n = 0;              // flash clocks since select
reg  [7:0] cmd;
reg [31:0] am;                 // 24 bit byte address, 8 mode bits
reg [15:0] w = 0;
reg  [1:0] q;
reg        oe = 0, act = 0;

always @(negedge f_cs) begin n = cont ? 8 : 0; act = cont; end
always @(posedge f_cs) begin act = 0; oe <= #(TV) 1'b0; end

always @(posedge sck) if (!f_cs) begin
  if (n < 8)               cmd = {cmd[6:0], f_d0};
  if (n >= 8 && n < 24)    am  = {am[29:0], f_d1, f_d0};
  n = n + 1;
  if (n == 8 && !cont)     act = cmd === 8'hbb;
  if (n == 24 && act) begin
    cont = am[5:4] === 2'b10;
    w = rom(am[31:9]);
  end
end
always @(negedge sck) if (!f_cs && act && n >= 24 && n < 32) begin
  oe <= #(TV) 1'b1;
  q  <= #(TV) w >> (14 - 2*(n-24));
end

wire o0, o1;
assign #(TIN) o0 = oe ? q[0] : 1'bz;
assign #(TIN) o1 = oe ? q[1] : 1'bz;
assign di  = o0;
assign dq1 = o1;

// ---- copy like top.sv ----
integer i, bad = 0;
initial begin
  #500 resetn = 1;
  wait (ready);
  #1000;
  for (i = 0; i < 200; i = i + 1) begin
    @(posedge clk) cs <= 1;
    wait (busy); @(posedge clk) cs <= 0;
    wait (!busy); repeat (8) @(posedge clk);
    if (dout !== rom(a)) bad = bad + 1;
    a = a + 23'd1 + (i * 23'd977);
  end
  $display("CLK28=%0d TOUT=%0.1f TIN=%0.1f: %0d of 200 words wrong", CLK28, TOUT, TIN, bad);
  $finish;
end
initial #2000000 begin $display("CLK28=%0d TOUT=%0.1f TIN=%0.1f: timeout", CLK28, TOUT, TIN); $finish; end
endmodule
