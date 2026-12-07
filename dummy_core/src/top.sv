// top.sv - MiSTle dummy core for the Tang Nano 20k (HDMI)
//
// Shows a static logo. Only the framework is left: FPGA Companion
// interface, OSD, SD card access for the Companion and core loading.

module top(
  input        clk,
  input        reset,          // button S2
  input        user,           // button S1, opens the OSD

  output [5:0] leds_n,
  output       ws2812,
  output       buzzer,         // driven low to keep a connected buzzer silent

  input  [5:0] joya,           // DB9 joystick, controls the OSD

  // external FPGA Companion
  input        companion_din,
  output       companion_dout,
  input        companion_clk,
  input        companion_ss,
  output       companion_intn,

  // on-board BL616
  input        spi_sclk,
  input        spi_csn,
  output       spi_dir,
  input        spi_dat,
  output       spi_irqn,

  // SD card slot
  output       sd_clk,
  inout        sd_cmd,
  inout  [3:0] sd_dat,

  // HDMI
  output       tmds_clk_n,
  output       tmds_clk_p,
  output [2:0] tmds_d_n,
  output [2:0] tmds_d_p
);

assign leds_n = ~6'b000001;    // power led only
assign buzzer = 1'b0;

// ------------------------- clock and reset -------------------------

// same clocks as NanoMig, but everything runs on the 28.5 MHz pixel clock
wire clk_pixel, clk_pixel_x5;
wire pll_lock, video_lock;

amigaclks amigaclks (
  .clk_in(clk),
  .clk_7m(),
  .clk_28m(),
  .clk_85m(),
  .clk_sdram(),
  .locked(pll_lock),
  .vidmode(1'b1),
  .clk_tmds(clk_pixel_x5),
  .clk_pixel(clk_pixel),
  .video_locked(video_lock)
);

wire locked = pll_lock && video_lock;
reg [2:0] rst_sr = 3'b111;
wire rst = rst_sr[2];
always @(posedge clk_pixel or negedge locked)
  if(!locked) rst_sr <= 3'b111;
  else        rst_sr <= { rst_sr[1:0], 1'b0 };

// ------------------------- FPGA Companion --------------------------

// use the on-board BL616 until an external Companion shows up
reg spi_ext;
always @(posedge clk_pixel or posedge rst)
  if(rst)                spi_ext <= 1'b0;
  else if(!companion_ss) spi_ext <= 1'b1;

wire spi_io_dout, spi_io_intn;
assign companion_dout = spi_io_dout;
assign companion_intn = spi_io_intn;
assign spi_dir  = spi_io_dout;
assign spi_irqn = spi_io_intn;

wire       mcu_sys_strobe, mcu_hid_strobe, mcu_osd_strobe, mcu_sdc_strobe;
wire       mcu_start;
wire [7:0] mcu_data, sys_data_out, hid_data_out, sdc_data_out;

mcu_spi mcu (
  .clk(clk_pixel),
  .reset(rst),

  .spi_io_ss (spi_ext?companion_ss:spi_csn),
  .spi_io_clk(spi_ext?companion_clk:spi_sclk),
  .spi_io_din(spi_ext?companion_din:spi_dat),
  .spi_io_dout(spi_io_dout),

  .mcu_sys_strobe(mcu_sys_strobe),
  .mcu_hid_strobe(mcu_hid_strobe),
  .mcu_osd_strobe(mcu_osd_strobe),
  .mcu_sdc_strobe(mcu_sdc_strobe),
  .mcu_start(mcu_start),
  .mcu_dout(mcu_data),
  .mcu_sys_din(sys_data_out),
  .mcu_hid_din(hid_data_out),
  .mcu_osd_din(8'h55),
  .mcu_sdc_din(sdc_data_out)
);

wire [7:0]  int_ack;
wire        hid_int, sdc_int;
wire [23:0] ws2812_color;

sysctrl sysctrl (
  .clk(clk_pixel),
  .reset(rst),
  .data_in_strobe(mcu_sys_strobe),
  .data_in_start(mcu_start),
  .data_in(mcu_data),
  .data_out(sys_data_out),
  .int_out_n(spi_io_intn),
  .int_in({ 4'b0000, sdc_int, 1'b0, hid_int, 1'b0 }),
  .int_ack(int_ack),
  .buttons({ user, reset }),
  .color(ws2812_color)
);

hid hid (
  .clk(clk_pixel),
  .reset(rst),
  .data_in_strobe(mcu_hid_strobe),
  .data_in_start(mcu_start),
  .data_out(hid_data_out),
  .data_in(mcu_data),
  .db9_port({ !joya[5], !joya[0], !joya[2], !joya[1], !joya[4], !joya[3] }),
  .irq(hid_int),
  .iack(int_ack[1])
);

ws2812 ws2812_inst (
  .clk(clk_pixel),
  .reset(rst),
  .clk7_en(1'b0),
  .color(ws2812_color),
  .data(ws2812)
);

// the core itself never accesses the card, only the Companion does
sd_card #(.CLK_DIV(3'd0)) sd_card (
  .rstn(!rst),
  .clk(clk_pixel),
  .sdclk(sd_clk),
  .sdcmd(sd_cmd),
  .sddat(sd_dat),
  .data_strobe(mcu_sdc_strobe),
  .data_start(mcu_start),
  .data_in(mcu_data),
  .data_out(sdc_data_out),
  .irq(sdc_int),
  .iack(int_ack[3]),
  .image_size(),
  .image_mounted(),
  .rstart(8'h00),
  .wstart(8'h00),
  .rsector(32'd0),
  .rsrc(),
  .rbusy(),
  .rdone(),
  .inbyte(8'h00),
  .outen(),
  .outaddr(),
  .outbyte()
);

// ------------------------------ video ------------------------------

wire       hs_n, vs_n;
wire [5:0] r, g, b, osd_r, osd_g, osd_b;

logo logo (
  .clk(clk_pixel),
  .reset(rst),
  .hs_n(hs_n),
  .vs_n(vs_n),
  .rgb({ r, g, b })
);

osd_u8g2 osd_u8g2 (
  .clk(clk_pixel),
  .reset(rst),
  .data_in_strobe(mcu_osd_strobe),
  .data_in_start(mcu_start),
  .data_in(mcu_data),
  .hs(hs_n),
  .vs(vs_n),
  .r_in(r),
  .g_in(g),
  .b_in(b),
  .r_out(osd_r),
  .g_out(osd_g),
  .b_out(osd_b)
);

// ~48 kHz audio clock, the audio itself is silent
reg [8:0] aclk_cnt;
reg       clk_audio;
always @(posedge clk_pixel)
  if(rst || aclk_cnt == 9'd296) begin
    aclk_cnt  <= 9'd0;
    clk_audio <= rst?1'b0:!clk_audio;
  end else
    aclk_cnt  <= aclk_cnt + 9'd1;

wire [15:0] silence [2];
assign silence[0] = 16'd0;
assign silence[1] = 16'd0;

wire [2:0] tmds;
wire       tmds_clock;

// logo and hdmi leave reset together and thus stay in sync
hdmi #(
  .AUDIO_RATE(48000),
  .AUDIO_BIT_WIDTH(16),
  .VENDOR_NAME({ "MiSTle", 16'd0 }),
  .PRODUCT_DESCRIPTION({ "Dummy", 88'd0 })
) hdmi (
  .clk_pixel_x5(clk_pixel_x5),
  .clk_pixel(clk_pixel),
  .clk_audio(clk_audio),
  .audio_sample_word(silence),
  .tmds(tmds),
  .tmds_clock(tmds_clock),

  .pal_mode(1'b1),
  .short_frame(1'b0),
  .screen(2'd0),
  .interlace(1'b0),
  .reset(rst),

  .rgb({ osd_r, 2'b00, osd_g, 2'b00, osd_b, 2'b00 })
);

ELVDS_OBUF tmds_bufds [3:0] (
  .I({ tmds_clock, tmds }),
  .O({ tmds_clk_p, tmds_d_p }),
  .OB({ tmds_clk_n, tmds_d_n })
);

endmodule
