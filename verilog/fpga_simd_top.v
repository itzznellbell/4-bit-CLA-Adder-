//------------------------------------------------------------------
// Boolean Board test design for PART II : the SIMD reconfigurable 8-bit adder
//
//   vector generator --> [ input flops -> simd_adder_8bit -> output flops ] --> sum, couts
//          |                                                                    |
//          +--> expected value (written with "+", delayed by 2 clocks) ---> compare --> FAIL latch
//
// Controls
//   btn[3] : reset      btn[2] : next pattern      btn[1] : carry-in (patterns 1-3)
//   btn[0] : simd_mode  (hold = 1 -> two independent 4-bit adders, patterns 1-3)
//   patterns
//     0 sweep   : all 2^18 = 262144 combinations of {mode, cin, a, b}, one per clock (2.6 ms per sweep). Checked in hardware.
//     1 fast    : a = FF, b = 00, cin toggles every clock. Mode from btn[0]. Mode 0: carry runs through
//                 all 8 bits (cout_hi toggles).  Mode 1: carry stops in the middle (cout_hi stays 0).
//     2 slow    : the same, but cin toggles ~6 times a second (visible on LEDs)
//     3 manual  : a = sw[7:0], b = sw[15:8], cin = btn[1], mode = btn[0]
// LEDs
//   led[7:0] sum  led[8] cout_lo  led[9] cout_hi  led[10] cin  led[11] mode
//   led[12] clock copy (scope)   led[13] FAIL   led[14] PASS (one whole sweep done, no errors)   led[15] cout_hi of an UNREGISTERED copy (scope delay probe: CH1 = led[10] cin, CH2 = led[15])
//------------------------------------------------------------------
module fpga_simd_top #(
    parameter SLOW   = 24,
    parameter DB     = 20,
    parameter INJECT = 0
)(
    input         clk,
    input  [15:0] sw,
    input  [3:0]  btn,
    output [15:0] led
);
    wire rst, nextpat, cin_btn, mode_btn;
    sync2     s_rst (clk, btn[3], rst);
    sync2     s_cin (clk, btn[1], cin_btn);
    sync2     s_mod (clk, btn[0], mode_btn);
    btn_pulse #(DB) b_pat (clk, btn[2], nextpat);

    reg [1:0] pat = 2'd0;
    always @(posedge clk) begin
        if (rst) pat <= 2'd0;
        else if (nextpat) pat <= pat + 2'd1;
    end

    reg [SLOW-1:0] slow = 0;
    always @(posedge clk) slow <= slow + 1'b1;
    wire step = (pat == 2'd2) ? (&slow) : 1'b1;

    reg  [17:0] sweep = 18'd0;                   // {mode, cin, a[7:0], b[7:0]}
    reg         tog = 1'b0;
    reg  [7:0]  g_a = 0, g_b = 0;
    reg         g_cin = 0, g_mode = 0;
    wire        sweep_wrap = (pat == 2'd0) && step && (&sweep);

    always @(posedge clk) begin
        if (rst) begin sweep <= 0; tog <= 0; end
        else if (step) begin sweep <= sweep + 1'b1; tog <= ~tog; end
        case (pat)
            2'd0:    begin g_a <= sweep[15:8]; g_b <= sweep[7:0]; g_cin <= sweep[16]; g_mode <= sweep[17]; end
            2'd1,
            2'd2:    begin g_a <= 8'hFF;       g_b <= 8'h00;      g_cin <= tog;       g_mode <= mode_btn;  end
            default: begin g_a <= sw[7:0];     g_b <= sw[15:8];   g_cin <= cin_btn;   g_mode <= mode_btn;  end
        endcase
    end

    // ---------------- design under test, between flip-flops ----------------
    reg  [7:0] a_r = 0, b_r = 0;
    reg        cin_r = 0, mode_r = 0;
    wire [7:0] sum_w;
    wire       clo_w, chi_w;
    simd_adder_8bit core (a_r, b_r, cin_r, mode_r, sum_w, clo_w, chi_w);

    reg  [7:0] sum = 0;
    reg        cout_lo = 0, cout_hi = 0;
    always @(posedge clk) begin
        a_r <= g_a; b_r <= g_b; cin_r <= g_cin; mode_r <= g_mode;      // input flops
        sum <= sum_w; cout_lo <= clo_w; cout_hi <= chi_w;              // output flops
    end

    // ---------------- scope probe : an unregistered copy of the adder (see fpga_cla_top.v) ----------------
    wire [7:0] sum_c; wire clo_c, chi_c;
    simd_adder_8bit probe (g_a, g_b, g_cin, g_mode, sum_c, clo_c, chi_c);

    // ---------------- checker: expected value written with "+" ----------------
    wire [8:0] full = g_a + g_b + g_cin;                               // 8-bit add
    wire [4:0] lo   = g_a[3:0] + g_b[3:0] + g_cin;                     // two independent 4-bit adds
    wire [4:0] hi   = g_a[7:4] + g_b[7:4];
    // cout_lo is the carry out of bit 3 in BOTH modes (lo[4]); only the upper half differs
    wire [9:0] exp_fix = g_mode ? {hi[4], lo[4], hi[3:0], lo[3:0]}
                                : {full[8], lo[4], full[7:0]};     // {cout_hi, cout_lo, sum}

    reg [9:0] e1 = 0, e2 = 0;
    reg [2:0] warm = 0;
    wire [9:0] got = {cout_hi, cout_lo, sum[7:1], sum[0] ^ (INJECT != 0)};
    reg fail = 1'b0, pass = 1'b0;
    always @(posedge clk) begin
        e1 <= exp_fix; e2 <= e1;
        if (rst) begin warm <= 0; fail <= 0; pass <= 0; end
        else begin
            warm <= {warm[1:0], 1'b1};
            if (warm[2] && (got !== e2)) fail <= 1'b1;
            if (sweep_wrap && warm[2] && !fail && (got === e2)) pass <= 1'b1;
        end
    end

    assign led = { chi_c, pass, fail, clk, g_mode, g_cin, cout_hi, cout_lo, sum };
endmodule
