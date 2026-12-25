// cfg_watch.v
//
// The cpu type and the ram sizes are latched by the cpu wrapper while the
// Amiga is in reset. If the FPGA Companion delivers these values after the
// reset has been released, the Amiga keeps running with the old ones, e.g.
// without its fast ram. This has been seen after power up. Reset the Amiga
// once if the values in use differ from the requested ones for some time.

module cfg_watch #(
   parameter DELAY_BITS = 23,  // 2^23 clocks at 28 MHz = 0.3 s
   parameter PULSE_BITS = 18   // 2^18 clocks at 28 MHz = 9 ms
) (
   input      clk,
   input      reset,           // power on reset
   input      stale,           // values in use differ from requested ones
   output reg reset_req
);

reg [DELAY_BITS-1:0] cnt;
reg                  done;     // only one attempt per mismatch

always @(posedge clk) begin
   if(reset) begin
      cnt <= 0;
      done <= 1'b0;
      reset_req <= 1'b0;
   end else if(reset_req) begin
      cnt <= cnt + 1'd1;
      if(&cnt[PULSE_BITS-1:0]) begin
	 reset_req <= 1'b0;
	 cnt <= 0;
      end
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
end

endmodule
