module sdr16(input clk, inout [15:0] dq, input [12:0] addr, input [1:0] dqm, ba, input cs_n, ras_n, cas_n, we_n);
 reg [15:0] mem [0:(1<<24)-1] /*verilator public_flat_rw*/;
 reg [12:0] row [0:3]; reg [3:0] blen; reg v0,v1; reg [15:0] d0,d1; reg [3:0] bleft; reg [1:0] bidx; reg [23:0] base;
 wire [23:0] ca={ba,row[ba],addr[8:0]};
 always @(posedge clk) begin v1<=v0;d1<=d0;v0<=0;
  if(bleft!=0) begin d0<=mem[{base[23:2],base[1:0]+bidx}];v0<=1;bidx<=bidx+1;bleft<=bleft-1;end
  if(!cs_n) case({ras_n,cas_n,we_n})
   3'b000: blen<=4'd1<<addr[2:0];
   3'b011: row[ba]<=addr;
   3'b101: begin d0<=mem[ca];v0<=1;base<=ca;bidx<=1;bleft<=blen-1;end
   3'b100: begin if(!dqm[1])mem[ca][15:8]<=dq[15:8]; if(!dqm[0])mem[ca][7:0]<=dq[7:0];bleft<=0;end
   default:; endcase end
 assign dq=v1?d1:16'hzzzz;
endmodule
module tb(input clk85, input clk28, input reset, input por, input rst_n, input [2:0] turbo, input cpu32, input [1:0] fast, input [1:0] cpu, output ready, output running, output reg [3:0] resets, output reg [3:0] edges);
 wire clk7_en; wire [23:1] ra; wire [15:0] rd,rq; wire bhe,ble,we_n,oe_n,refr; wire [47:0] c48;
`ifdef ENABLE_Z3_32MB
 localparam W=24;
`else
 localparam W=23;
`endif
 wire fsel,flds,fuds,fwr,frdy; wire [W:1] fa; wire [15:0] fdi,fdo; wire [47:0] fd48;
 // the core resets itself when the config arrives after the start (short delays here)
 wire stale,wreset;
 cfg_watch #(.DELAY_BITS(12),.PULSE_BITS(8)) cfg_watch(.clk(clk28),.reset(por),.stale(stale),.reset_req(wreset));
 assign running=nanomig.cpu_rst;
 reg wresetD; always @(posedge clk28) begin if(por&&nanomig.cpu_rst)edges<=edges+1; wresetD<=wreset; if(por)resets<=0; else if(wreset&!wresetD)resets<=resets+1; end
`ifdef ENABLE_RTC
 // time as delivered by sysctrl: year, month, day + weekday, hour, minute, second
 reg [11:0] rtc=0; reg [7:0] rtc_cnt=0; wire [47:0] rtc_time={8'd126,8'd11,3'd5,5'd25,8'd21,8'd38,8'd0};
 always @(posedge clk28) if(!por&&rtc_cnt!=96) begin rtc_cnt<=rtc_cnt+1; if(rtc_cnt[3:0]==0) rtc<={!rtc[11],rtc_cnt[6:4],rtc_time[8*(5-rtc_cnt[6:4])+:8]};end
`endif
 nanomig nanomig(.clk_sys(clk28),.reset(reset|wreset),.cfg_stale(stale),.por(por),.clk7_en(clk7_en),.memory_config(8'b00001111),.fastram_config({1'b0,fast}),.cpu_config(cpu),.chipset_config(6'b001100),
`ifdef ENABLE_RTC
  .rtc(rtc),
`endif
`ifdef ENABLE_Z3
  .cpu32(cpu32),
`endif
`ifdef ENABLE_NANOPORT
  .np_spi_strobe(np_strobe),.np_spi_start(np_start),.np_spi_din(np_din),.np_spi_dout(),.np_mcu_int(np_int),.np_mcu_iack(np_iack),
  .np_sck(clk28),.np_sck_rd(np_rd),.np_sck_idx(np_cnt[13:3]),.np_sck_q(np_q),
`endif
  .floppy_config(4'd0),.video_config(4'd0),
`ifdef ENABLE_TURBO
  .turbo_config(turbo),
`endif
  .ide_config(6'b100000),.mouse_buttons(3'd0),.kbd_mouse_level(1'b0),.kbd_mouse_type(2'd0),.kbd_mouse_data(8'd0),.joystick0(8'd0),.joystick1(8'd0),.uart_rx(1'b1),
  .sdc_img_mounted(8'd0),.sdc_img_size(64'd0),.sdc_busy(1'b0),.sdc_done(1'b0),.sdc_byte_in_strobe(1'b0),.sdc_byte_addr(9'd0),.sdc_byte_in_data(8'd0),
  .ram_data(rd),.ramdata_in(rq),.chip48(c48),.ram_address(ra),._ram_bhe(bhe),._ram_ble(ble),._ram_we(we_n),._ram_oe(oe_n),.refresh(refr),
  .fastram_sel(fsel),.fastram_addr(fa),.fastram_lds(flds),.fastram_uds(fuds),.fastram_dout(fdo),.fastram_dout48(fd48),.fastram_din(fdi),.fastram_wr(fwr),.fastram_ready(frdy));
 wire [15:0] dq; wire [12:0] a; wire [1:0] dqm,ba; wire cs,we,ras,cas,cke;
 sdram #(.SYNC_DELAY(2),.P2_ADDR_WIDTH(W),.CHIP48_BURST(1)) sdram(.sd_data(dq),.sd_addr(a),.sd_dqm(dqm),.sd_ba(ba),.sd_cs(cs),.sd_we(we),.sd_ras(ras),.sd_cas(cas),.sd_cke(cke),
  .clk(clk85),.reset_n(rst_n),.ready(ready),.sync(clk7_en),.refresh(refr),.din(rd),.dout(rq),.dout48(c48),.addr(ra[22:1]),.ds({bhe,ble}),
  .cs(!oe_n|!we_n),.we(!we_n && ra[22:19]!=4'hf),.p2_din(fdi),.p2_dout(fdo),.p2_dout48(fd48),.p2_addr(fa),.p2_ds({fuds,flds}),.p2_cs(fsel),.p2_we(fwr),.p2_ack(frdy));
 sdr16 chip(.clk(clk85),.dq(dq),.addr(a),.dqm(dqm),.ba(ba),.cs_n(cs),.ras_n(ras),.cas_n(cas),.we_n(we));
`ifdef ENABLE_NANOPORT
 // stands in for the companion: every queued tx frame is copied into the next
 // rx slot (RX_PUT, one byte every 8 clocks) and released (TX_DONE)
 wire np_int; wire [7:0] np_q; reg np_strobe,np_start,np_iack,np_rd; reg [7:0] np_din; reg [13:0] np_cnt; reg [1:0] np_st;
 wire np_pending=nanomig.nanoport.tx_used!=0;
 always @(posedge clk28) begin np_strobe<=0;np_start<=0;np_iack<=np_int;np_rd<=0;
  if(por) begin np_st<=0;np_cnt<=0;end else case(np_st)
   0: if(np_pending) begin np_strobe<=1;np_start<=1;np_din<=8'd1;np_cnt<=0;np_st<=1;end
   1: begin np_cnt<=np_cnt+1; np_rd<=np_cnt[2:0]==1;
       if(np_cnt[2:0]==6) begin np_strobe<=1;np_din<=np_q; if(np_cnt[13:3]==1515) np_st<=2;end end
   2: begin np_strobe<=1;np_start<=1;np_din<=8'd3;np_cnt<=0;np_st<=3;end
   3: begin np_cnt<=np_cnt+1; if(np_cnt==7) np_st<=0;end
  endcase end
`endif
endmodule
