//
// rtg_video_lite.sv
//
// Reduced RTG scanout for NanoMig (build variant rtglite, define RTG_LITE):
// 8 bit palette only, the picture always fills the whole H_ACTIVE x V_ACTIVE
// display (no repeat, no viewport). Same ports and register addresses as
// rtg_video.sv, so the P96 driver minimig_lite.card works with it:
//
//   $100/$102  framebuffer byte address, long write (hi word first, bits 3:0 ignored)
//   $10c       status (read): bit 0 vblank, bit 2 line fetch overrun, bit 3 scanout active
//   $10e       id (read): $8321
//   $110       bit 0: display RTG instead of native video
//   $116       source stride in 16 byte units
//   $400-$7ff  palette, 256 long words $00RRGGBB, written as two words (hi first)
//
// Writes to the other registers of rtg_video ($104/$106/$114/$118-$120) are ignored.
// One source row is H_ACTIVE bytes, fetched in H_ACTIVE/16 bursts into a double
// buffered line buffer of 2 x 256 words (one block ram for up to 1024 pixels).
//

`default_nettype none

module rtg_video #(
  parameter [10:0] H_TOTAL  = 1056,
  parameter H_ACTIVE = 800,
  parameter  [9:0] V_TOTAL  = 628,
  parameter V_ACTIVE = 600
) (
  // ------------------------ register bus (clk_bus) -------------------------
  input  wire        clk_bus,
  input  wire        reset_bus,
  input  wire        reg_sel,       // address in the $B8xxxx window
  input  wire        reg_rd,        // read cycle in progress
  input  wire        reg_wr,        // write cycle in progress (hwr|lwr)
  input  wire [10:1] reg_addr,
  input  wire [15:0] reg_din,
  output wire [15:0] reg_dout,      // zero unless a read of a register is in progress
  output wire        rtg_enable,    // bus domain: rtg display requested

  // ----------------------------- sdram (clk_mem) ---------------------------
  input  wire        clk_mem,
  output reg         mem_req,
  output reg  [18:0] mem_addr,      // 16 byte unit
  input  wire [31:0] mem_data,      // burst beats ...
  input  wire        mem_dv,        // ... flagged by this strobe
  input  wire        mem_ack,       // together with the last beat

  // ------------------------------- video (clk_pix) -------------------------
  input  wire        clk_pix,
  input  wire [10:0] cx,            // current hdmi position
  input  wire [9:0]  cy,
  output reg  [23:0] rgb            // pixel for the position given by cx/cy
);

// the pixel pipeline is this many clocks long, see the lookahead below
localparam [10:0] LAT = 4;
// 16 byte bursts per source row
localparam [6:0] BURSTS = H_ACTIVE / 16;

// ===========================================================================
// ================================ bus side ================================
// ===========================================================================

reg [18:0] reg_base;       // framebuffer address bits 22:4 (fast ram, below 8 MB)
reg  [6:0] base_hi;
reg        reg_en;
reg  [8:0] reg_stride;     // up to 8176 bytes per row

// A write is executed when the bus cycle ends, with the address and data that
// were present at its last clock.
reg        wr_d;
reg [10:1] wa_q;
reg [15:0] wd_q;
wire       wr_now = reg_sel && reg_wr;
wire       wr_stb = wr_d && !wr_now;
always @(posedge clk_bus) begin
  wr_d <= wr_now;
  if (wr_now) begin wa_q <= reg_addr; wd_q <= reg_din; end
end

reg  [7:0] clut_high;
reg [23:0] clut[0:255] /* synthesis syn_ramstyle="block_ram" */;

wire clut_wr = wr_stb && wa_q[10] && wa_q[1];
always @(posedge clk_bus)
  if (clut_wr) clut[wa_q[9:2]] <= { clut_high, wd_q };

always @(posedge clk_bus) begin
  if (reset_bus) begin
    reg_base   <= 19'd0;
    base_hi    <= 7'd0;
    reg_en     <= 1'b0;
    reg_stride <= 9'd0;
    clut_high  <= 8'd0;
  end else if (wr_stb) begin
    if (wa_q[10]) begin
      if (!wa_q[1]) clut_high <= wd_q[7:0];
    end else begin
      case ({wa_q[10:1], 1'b0})
        11'h100: base_hi    <= wd_q[6:0];
        11'h102: reg_base   <= { base_hi, wd_q[15:4] };
        11'h110: reg_en     <= wd_q[0];
        11'h116: reg_stride <= wd_q[8:0];
        default: ;
      endcase
    end
  end
end

assign rtg_enable = reg_en;

// status bits coming from the pixel domain
reg [1:0] vblank_sync, active_sync;
reg       vblank_pix, active_pix;
always @(posedge clk_bus) begin
  vblank_sync <= { vblank_sync[0], vblank_pix };
  active_sync <= { active_sync[0], active_pix };
end

reg [1:0] ovr_sync;
reg [15:0] rd_data;
always @* begin
  case ({reg_addr[10:1], 1'b0})
    // active also needs the enable bit: the pixel clock stops while the hdmi pll
    // switches and the driver's WaitVerticalSync must not wait for a stopped scanout
    11'h10c: rd_data = { 12'd0, active_sync[1] & reg_en, ovr_sync[1], 1'b0, vblank_sync[1] };
    11'h10e: rd_data = 16'h8321;
    11'h110: rd_data = { 15'd0, reg_en };
    default: rd_data = 16'd0;
  endcase
end

assign reg_dout = (reg_sel && reg_rd && !reg_addr[10]) ? rd_data : 16'd0;

// ===========================================================================
// ====================== pixel side (clk_pix) ===============================
// ===========================================================================

// ---- configuration snapshot, taken once per frame at the start of vblank ----
reg         p_en;
reg  [8:0]  p_stride;
reg [18:0]  p_base;

// ---- lookahead position: the pipeline needs LAT clocks to deliver a pixel ----
wire        wrap = (cx >= H_TOTAL - LAT);
wire [10:0] lx   = wrap ? (cx + LAT - H_TOTAL) : (cx + LAT);
wire  [9:0] ly   = wrap ? ((cy == V_TOTAL - 1) ? 10'd0 : cy + 10'd1) : cy;

reg [10:0]  x0;
reg  [9:0]  y0;
always @(posedge clk_pix) begin
  x0 <= lx;
  y0 <= ly;
end

// event at the last position of every line: prepare the next line
wire        line_end = (x0 == H_TOTAL - 1);
wire  [9:0] yn       = (y0 == V_TOTAL - 1) ? 10'd0 : y0 + 10'd1;

// Source row y is shown on display line y from buffer y[0]. Row 0 is requested
// two lines ahead, row y+1 at the end of line y-1, so every row gets one line time.
wire        fetch_row0 = p_en && (yn == V_TOTAL - 2);
wire        fetch_next = p_en && (yn < V_ACTIVE - 1);

reg         f_toggle;
reg         f_buf;
reg  [18:0] r_addr;        // address of the most recently requested row (quasi static while a fetch runs)

// the enable bit in the pixel domain: when the rtg is switched off the native
// raster runs and the frame start of this raster is never seen, so the enable
// of the snapshot is cleared directly
reg  [1:0]  en_sync_p;
always @(posedge clk_pix) en_sync_p <= { en_sync_p[0], reg_en };

always @(posedge clk_pix) begin
  vblank_pix <= (y0 >= V_ACTIVE);
  active_pix <= p_en;
  if (!en_sync_p[1]) p_en <= 1'b0;

  if (line_end) begin
    // snapshot the configuration once per frame
    if (yn == V_ACTIVE) begin
      p_en     <= reg_en;
      p_stride <= reg_stride;
      p_base   <= reg_base;
    end

    if (fetch_row0) begin
      r_addr   <= p_base;
      f_buf    <= 1'b0;
      f_toggle <= ~f_toggle;
    end else if (fetch_next) begin
      r_addr   <= r_addr + { 10'd0, p_stride };
      f_buf    <= ~yn[0];              // row yn+1
      f_toggle <= ~f_toggle;
    end
  end
end

// ---- line buffer: 2 x 256 words of 32 bit (4 pixels each) ----
reg [31:0] lb[0:511] /* synthesis syn_ramstyle="block_ram" */;

wire        hv    = p_en && (y0 < V_ACTIVE) && (x0 < H_ACTIVE);
wire  [8:0] raddr = { y0[0], x0[9:2] };

reg [31:0] lb_q;
always @(posedge clk_pix) lb_q <= lb[raddr];

// stage 1 control
reg        s1_valid;
reg  [1:0] s1_sel;
always @(posedge clk_pix) begin
  s1_valid <= hv;
  s1_sel   <= x0[1:0];
end

wire [7:0] s1_index = (s1_sel == 2'd0) ? lb_q[31:24] :
                      (s1_sel == 2'd1) ? lb_q[23:16] :
                      (s1_sel == 2'd2) ? lb_q[15: 8] : lb_q[7:0];

// stage 2: palette lookup (port b of the clut ram, read on clk_pix)
reg [23:0] s2_pal;
reg        s2_valid;
always @(posedge clk_pix) begin
  s2_pal   <= clut[s1_index];
  s2_valid <= s1_valid;
end

// stage 3: output register
always @(posedge clk_pix)
  rgb <= s2_valid ? s2_pal : 24'd0;

// ===========================================================================
// ===================== line fetch engine (clk_mem) =========================
// ===========================================================================

reg  [2:0] tgl_sync;
always @(posedge clk_mem) tgl_sync <= { tgl_sync[1:0], f_toggle };
wire       req_ev = (tgl_sync[2] != tgl_sync[1]);

// The next burst is requested right when the previous one has been acknowledged,
// which allows one burst per sdram slot. The four beats of a burst arrive one
// per clock and are written into the line buffer as they come.
reg          f_busy;
reg  [6:0]   m_left;         // bursts still to be requested
reg          m_buf;
reg  [7:0]   m_waddr;        // line buffer word address of the next word
reg          overrun;

reg  [1:0]   en_sync_m;
always @(posedge clk_mem) en_sync_m <= { en_sync_m[0], reg_en };

always @(posedge clk_mem) begin
  if (!en_sync_m[1]) overrun <= 1'b0;

  // ---- request side ----
  if (!f_busy) begin
    if (req_ev) begin
      mem_addr <= r_addr;
      mem_req  <= 1'b1;
      m_buf    <= f_buf;
      m_left   <= BURSTS;
      m_waddr  <= 8'd0;
      f_busy   <= 1'b1;
    end
  end else begin
    if (req_ev) overrun <= 1'b1;            // the previous line has not been completed in time
    if (mem_ack) begin
      m_left  <= m_left - 7'd1;
      if (m_left == 7'd1) begin
        mem_req <= 1'b0;
        f_busy  <= 1'b0;
      end else begin
        mem_addr <= mem_addr + 19'd1;
      end
    end
  end

  // ---- line buffer write side ----
  if (mem_dv) m_waddr <= m_waddr + 8'd1;
end

// mem_data is already registered in the sdram controller: write it straight into the line buffer
always @(posedge clk_mem)
  if (mem_dv) lb[{ m_buf, m_waddr }] <= mem_data;

// overrun flag towards the bus domain
always @(posedge clk_bus) ovr_sync <= { ovr_sync[0], overrun };

// power-up values (the fpga starts with these)
initial begin
  f_busy = 1'b0; mem_req = 1'b0; f_toggle = 1'b0; tgl_sync = 3'd0; overrun = 1'b0; ovr_sync = 2'd0; en_sync_m = 2'd0;
  p_en = 1'b0; en_sync_p = 2'd0; vblank_pix = 1'b0; active_pix = 1'b0;
  vblank_sync = 2'd0; active_sync = 2'd0; r_addr = 19'd0; f_buf = 1'b0;
  rgb = 24'd0; p_stride = 9'd0; p_base = 19'd0;
  wr_d = 1'b0;
end

endmodule
`default_nettype wire
