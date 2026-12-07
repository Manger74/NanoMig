/*
    sysctrl.v

    generic system control interface from/via the MCU, reduced to
    what the FPGA Companion needs: no core specific settings
*/

module sysctrl (
  input             clk,
  input             reset,

  input             data_in_strobe,
  input             data_in_start,
  input [7:0]       data_in,
  output reg [7:0]  data_out,

  // interrupt interface
  output            int_out_n,
  input [7:0]       int_in,
  output reg [7:0]  int_ack,

  input [1:0]       buttons, // S0 and S1 buttons on Tang Nano 20k

  output reg [23:0] color    // a 24bit color to drive the ws2812
);

reg [3:0] state;
reg [7:0] command;

// reverse data byte for rgb
wire [7:0] data_in_rev = { data_in[0], data_in[1], data_in[2], data_in[3],
                           data_in[4], data_in[5], data_in[6], data_in[7] };

reg coldboot = 1'b1;
reg sys_int = 1'b1;

// registers to report button interrupts
reg [1:0] buttonsD, buttonsD2;
reg       buttons_irq_enable;

// any interrupt activates the interrupt line to the MCU by pulling it low
assign int_out_n = !(int_in != 8'h00 || sys_int);

// the gzip'd menu derived from dummy.xml
reg [8:0] menu_rom_addr;
reg [7:0] menu_rom_data;
reg [7:0] menu_rom [0:511];
initial $readmemh("dummy_xml.hex", menu_rom);

always @(posedge clk)
  menu_rom_data <= menu_rom[menu_rom_addr];

always @(posedge clk) begin
  if(reset) begin
    state <= 4'd0;
    color <= 24'h000000;         // rgb led off
    buttons_irq_enable <= 1'b1;  // allow buttons irq
    int_ack <= 8'h00;
    coldboot <= 1'b1;            // reset is actually the power-on-reset
    sys_int <= 1'b1;             // coldboot interrupt
  end else begin
    buttonsD <= buttons;
    buttonsD2 <= buttonsD;

    int_ack <= 8'h00;

    // iack bit 0 acknowledges the coldboot notification
    if(int_ack[0]) sys_int <= 1'b0;

    // irq_enable prevents further interrupts until the button
    // state has actually been read by the MCU
    if(buttons_irq_enable && buttonsD2 != buttonsD) begin
      sys_int <= 1'b1;
      buttons_irq_enable <= 1'b0;
    end

    if(data_in_strobe) begin
      if(data_in_start) begin
        state <= 4'd0;
        command <= data_in;
        menu_rom_addr <= 9'd0;
        data_out <= 8'h00;
      end else begin
        if(state != 4'd15) state <= state + 4'd1;

        // CMD 0: status data, magic marker to identify a valid core
        if(command == 8'd0) begin
          if(state == 4'd0) data_out <= 8'h5c;
          if(state == 4'd1) data_out <= 8'h42;
          if(state == 4'd2) data_out <= 8'h00;   // core id 0 = Generic core
        end

        // CMD 2: 24 bit color for the ws2812
        if(command == 8'd2) begin
          if(state == 4'd0) color[15: 8] <= data_in_rev;
          if(state == 4'd1) color[ 7: 0] <= data_in_rev;
          if(state == 4'd2) color[23:16] <= data_in_rev;
        end

        // CMD 3: return button state, re-enables the interrupt
        if(command == 8'd3) begin
          data_out <= { 6'b000000, buttons };
          buttons_irq_enable <= 1'b1;
        end

        // CMD 5: interrupt control
        if(command == 8'd5) begin
          if(state == 4'd0) int_ack <= data_in;
          data_out <= { int_in[7:1], sys_int };
        end

        // CMD 6: read system interrupt source
        // bit[0]: coldboot flag, bit[2]: button state has changed
        if(command == 8'd6) begin
          data_out <= { 5'b00000, !buttons_irq_enable, 1'b0, coldboot };
          if(state == 4'd0) coldboot <= 1'b0;
        end

        // CMD 8: read (menu) config
        if(command == 8'd8) begin
          data_out <= menu_rom_data;
          menu_rom_addr <= menu_rom_addr + 9'd1;
        end
      end
    end
  end
end

endmodule
