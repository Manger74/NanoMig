/*
    hid.v

    hid interface to the IO MCU. The dummy core has no use for keyboard,
    mouse and USB joysticks. Only the DB9 port is reported to the MCU, so
    the OSD can be controlled by a joystick connected to the FPGA.
*/

module hid (
  input            clk,
  input            reset,

  input            data_in_strobe,
  input            data_in_start,
  input [7:0]      data_in,
  output reg [7:0] data_out,

  input [5:0]      db9_port,
  output reg       irq,
  input            iack
);

reg [3:0] state;
reg [7:0] command;
reg       irq_enable;
reg [5:0] db9_portD;
reg [5:0] db9_portD2;

always @(posedge clk) begin
  if(reset) begin
    state <= 4'd0;
    irq <= 1'b0;
    irq_enable <= 1'b0;
  end else begin
    db9_portD <= db9_port;
    db9_portD2 <= db9_portD;

    // irq_enable prevents further interrupts until the db9 state
    // has actually been read by the MCU
    if(irq_enable && db9_portD2 != db9_portD) begin
      irq <= 1'b1;
      irq_enable <= 1'b0;
    end

    if(iack) irq <= 1'b0;

    if(data_in_strobe) begin
      if(data_in_start) begin
        state <= 4'd0;
        command <= data_in;
      end else begin
        if(state != 4'd15) state <= state + 4'd1;

        // CMD 0: status data
        if(command == 8'd0) begin
          if(state == 4'd0) data_out <= 8'h01;   // hid version 1
          if(state == 4'd1) data_out <= 8'h00;   // subversion 0
        end

        // CMD 4: send digital joystick data to MCU
        if(command == 8'd4) begin
          if(state == 4'd0) irq_enable <= 1'b1;  // (re-)enable interrupt
          data_out <= { 2'b00, db9_portD };
        end
      end
    end
  end
end

endmodule
