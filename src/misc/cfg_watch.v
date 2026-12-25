// cfg_watch.v
//
// The cpu type and the ram sizes are latched by the cpu wrapper while the
// Amiga is in reset. If the FPGA Companion delivers these values after the
// reset has been released, the Amiga keeps running with the old ones, e.g.
// without its fast ram. This has been seen after power up. Reset the Amiga
// once if the values in use differ from the requested ones for some time.
//
// On the Icepi-Zero XL the first start after power up came up without fast
// ram even though the companion delivers the values before it releases the
// reset, while any later reset gives the right configuration. The cause is
// unknown. Therefore the first start is always followed by a second one.

module cfg_watch #(
   parameter DELAY_BITS = 23,  // 2^23 clocks at 28 MHz = 0.3 s
   parameter PULSE_BITS = 18,  // 2^18 clocks at 28 MHz = 9 ms
   parameter FIRST_BITS = 25   // 2^25 clocks at 28 MHz = 1.2 s
) (
   input      clk,
   input      reset,           // power on reset
   input      running,         // Amiga is not in reset
   input      stale,           // values in use differ from requested ones
   output reg reset_req
);

reg [DELAY_BITS-1:0] cnt;
reg                  done;     // only one attempt per mismatch

reg [FIRST_BITS-1:0] first_cnt;
reg                  first;    // second start after power up is still to come

always @(posedge clk) begin
   if(reset) begin
      cnt <= 0;
      done <= 1'b0;
      reset_req <= 1'b0;
      first <= 1'b1;
      first_cnt <= 0;
   end else if(reset_req) begin
      cnt <= cnt + 1'd1;
      if(&cnt[PULSE_BITS-1:0]) begin
	 reset_req <= 1'b0;
	 cnt <= 0;
      end
   end else if(first && &first_cnt) begin
      first <= 1'b0;
      reset_req <= 1'b1;
      cnt <= 0;
   end else if(!stale) begin
      cnt <= 0;
      done <= 1'b0;
   end else if(!done) begin
      cnt <= cnt + 1'd1;
      if(&cnt) begin
	 reset_req <= 1'b1;
	 done <= 1'b1;
	 cnt <= 0;
      end
   end

   if(!reset && first && !(&first_cnt))
      first_cnt <= running ? first_cnt + 1'd1 : {FIRST_BITS{1'b0}};
end

endmodule
