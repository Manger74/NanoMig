// drive_sounds_FF.v
// Drive sounds in the style of FlashFloppy's speaker.c (public domain, Keir Fraser)
// on the buzzer output. Drop-in replacement for drive_sounds (same ports).
//
//  Step click   : one single pulse per head step, width = step-volume^2/3 us
//                 (FF default 10 = 33 us), then 2.7 ms lockout (rate limit).
//                 No disk in DF0: pulse is 1/3 as wide (= 1/3 as loud).
//  Insert/Eject : three short tones, like FF's speaker_notify_insert/eject().
//                 insert 880/784/1046 Hz, eject 932/831/659 Hz, 40/40/60 ms,
//                 20 ms pauses. Narrow pulses (NOTIFY_ON_US). Step clicks are
//                 suppressed meanwhile. Every melody is followed by a 100 ms
//                 pause; a change during a melody is queued and played after it.
//  HDD          : 1200 Hz, 50 %, 20 ms burst / 60 ms gap while hdd_led is high
//                 (same as drive_sounds, FF has no HDD sound).
//
// One shared tone generator and one segment sequencer play melodies and HDD.
// Not implemented: FF's slot number beeps (NanoMig has no slot numbers).
// drive_sounds_ehq is reserved for the sample based variant.
//
// Clock: clk_pixel (PIXEL_CLOCK, 28.5 MHz), set the parameter CLK_HZ accordingly.

`default_nettype none

module drive_sounds_FF #(
    parameter integer CLK_HZ = 28_500_000  // frequency of clk
) (
    input  wire clk,         // clk_pixel
    input  wire enable,      // 1 = drive sounds enabled
    input  wire hdd_led,     // high = HDD active
    input  wire fdd_step_n,  // floppy head step, active low (rising edge = step)
    input  wire fdd_present, // disk inserted in DF0
    output wire buzzer
);

// ─── Settings ────────────────────────────────────────────────────────────────
localparam integer STEP_VOL     = 10;  // FF step-volume 0..20 (0 = no step click)
localparam integer NOTIFY       = 1;   // 1 = insert/eject melodies, 0 = off
localparam integer NOTIFY_ON_US = 140; // melody pulse width, FF duty 1/8 ~ notify-volume 9

// ─── Timing ──────────────────────────────────────────────────────────────────
localparam integer MS_CYC = CLK_HZ / 1000;                        // 28,500

localparam integer STEP_W    = (CLK_HZ/1000) * STEP_VOL * STEP_VOL / 3000;  // vol^2/3 us
localparam integer STEP_MASK = (CLK_HZ/1000) * 27 / 10;                     // 2.7 ms
localparam integer ON_CYC    = (CLK_HZ/1000) * NOTIFY_ON_US / 1000;

// tone periods - 1 in clock cycles
localparam [15:0] P880  = CLK_HZ / 880  - 1;
localparam [15:0] P784  = CLK_HZ / 784  - 1;
localparam [15:0] P1046 = CLK_HZ / 1046 - 1;
localparam [15:0] P932  = CLK_HZ / 932  - 1;
localparam [15:0] P831  = CLK_HZ / 831  - 1;
localparam [15:0] P659  = CLK_HZ / 659  - 1;
localparam [15:0] P1200 = CLK_HZ / 1200 - 1;
localparam [15:0] HDD_ON = (CLK_HZ / 1200) / 2;                   // 50 %

// ─── Step click ──────────────────────────────────────────────────────────────
reg        step_del = 1'b1;
reg [16:0] step_cnt = 17'd0;        // STEP_MASK .. 0, 0 = idle

reg [1:0]  mode = 2'd0;             // sequencer mode, see below (0 = IDLE)
wire       melody = (mode == 2'd1) || (mode == 2'd2);

always @(posedge clk) begin
    step_del <= fdd_step_n;
    if (step_cnt != 17'd0)
        step_cnt <= step_cnt - 17'd1;
    else if (fdd_step_n && !step_del && !melody)
        step_cnt <= STEP_MASK;
end

// high during the first STEP_W (or STEP_W/3) cycles of the lockout
wire click = (step_cnt > STEP_MASK - (fdd_present ? STEP_W : STEP_W / 3));

// ─── Insert / eject events ───────────────────────────────────────────────────
reg present_del = 1'b0;
reg pend_ins    = 1'b0;
reg pend_ej     = 1'b0;

// ─── Segment sequencer (melodies and HDD pattern) ────────────────────────────
localparam [1:0] IDLE = 2'd0, INS = 2'd1, EJ = 2'd2, HDD = 2'd3;
localparam [2:0] N_OFF = 3'd0, N880 = 3'd1, N784 = 3'd2, N1046 = 3'd3,
                 N932  = 3'd4, N831 = 3'd5, N659 = 3'd6, N1200 = 3'd7;

reg [2:0]  idx      = 3'd0;         // next segment to start (6 = melody finished)
reg [6:0]  seg_ms   = 7'd0;         // remaining ms of the running segment, 0 = none
reg [14:0] ms_cnt   = 15'd0;
reg [2:0]  cur_note = N_OFF;

wire ms_tick = (ms_cnt == MS_CYC - 1);

// segment table: note and duration in ms
reg [2:0] note;
reg [6:0] dur;
always @* begin
    note = N_OFF;
    dur  = 7'd20;
    if (mode == HDD) begin
        if (idx[0]) dur = 7'd60;                // pause
        else        note = N1200;               // burst, 20 ms
    end else begin                              // INS / EJ
        case (idx)
            3'd0:    begin note = (mode == INS) ? N880  : N932; dur = 7'd40; end
            3'd2:    begin note = (mode == INS) ? N784  : N831; dur = 7'd40; end
            3'd4:    begin note = (mode == INS) ? N1046 : N659; dur = 7'd60; end
            3'd5:    dur = 7'd100;              // pause after the melody
            default: ;                          // 1, 3: 20 ms pause
        endcase
    end
end

always @(posedge clk) begin
    present_del <= fdd_present;

    if (seg_ms == 7'd0 || ms_tick) ms_cnt <= 15'd0;
    else                           ms_cnt <= ms_cnt + 15'd1;

    if (seg_ms != 7'd0) begin
        if (ms_tick) seg_ms <= seg_ms - 7'd1;
        // the HDD sound follows the LED
        if (cur_note == N1200 && !hdd_led) seg_ms <= 7'd0;
    end else if (mode == IDLE) begin
        cur_note <= N_OFF;
        idx      <= 3'd0;
        if (pend_ej)       begin mode <= EJ;  pend_ej  <= 1'b0; end
        else if (pend_ins) begin mode <= INS; pend_ins <= 1'b0; end
        else if (hdd_led)  mode <= HDD;
    end else if (mode == HDD && (!hdd_led || pend_ins || pend_ej)) begin
        mode     <= IDLE;
        cur_note <= N_OFF;
    end else if (mode != HDD && idx == 3'd6) begin
        mode <= IDLE;                           // melody finished
    end else begin                              // start segment idx
        seg_ms   <= dur;
        cur_note <= note;
        idx      <= (mode == HDD) ? {2'b00, ~idx[0]} : idx + 3'd1;
    end

    // set last: an event arriving while a melody starts is not lost
    if (NOTIFY != 0 && fdd_present && !present_del) pend_ins <= 1'b1;
    if (NOTIFY != 0 && !fdd_present && present_del) pend_ej  <= 1'b1;
end

// ─── Tone generator ──────────────────────────────────────────────────────────
reg [15:0] per = 16'd0;
always @* begin
    case (cur_note)
        N880:    per = P880;
        N784:    per = P784;
        N1046:   per = P1046;
        N932:    per = P932;
        N831:    per = P831;
        N659:    per = P659;
        N1200:   per = P1200;
        default: per = 16'd0;
    endcase
end

reg [15:0] tcnt = 16'd0;
always @(posedge clk)
    if (tcnt == 16'd0 || cur_note == N_OFF) tcnt <= per;
    else                                    tcnt <= tcnt - 16'd1;

// tcnt == 0 is the reload cycle: no pulse there, so a new note starts without a glitch
wire tone = (cur_note != N_OFF) && (tcnt != 16'd0) &&
            ((cur_note == N1200) ? (tcnt < HDD_ON) : (tcnt < ON_CYC));

// ─── Output ──────────────────────────────────────────────────────────────────
reg buz = 1'b0;
always @(posedge clk) buz <= enable & (click | tone);
assign buzzer = buz;

endmodule

`default_nettype wire
