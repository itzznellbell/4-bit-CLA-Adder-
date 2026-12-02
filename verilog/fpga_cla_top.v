//------------------------------------------------------------------
// Boolean Board test design for PART I : the registered 4-bit CLA of Fig. 1(i)
//
//   vector generator --> [ cla_4bit_reg : input flops -> CLA -> output flops ] --> sum, cout
//          |                                                                       |
//          +--> expected value (the ordinary "+" operator, delayed by 2 clocks) --> compare --> FAIL latch
//
// The whole thing runs on the 100 MHz board clock: the adder really works at 100 MHz.
//
// Controls
//   btn[3] : reset (clears the FAIL latch and the PASS light)
//   btn[2] : next test pattern (pat = 0,1,2,3 and around)
//   btn[1] : in pattern 3 : carry-in (hold the button for cin = 1)
//   switches in pattern 3 : a = sw[3:0], b = sw[7:4]
//
//   pat 0 : "sweep"      all 512 (cin,a,b) combinations, one per clock, over and over.   Checked by the hardware.
//   pat 1 : "worst fast" a = 1111, b = 0000, cin toggles every clock (100 MHz).  For the oscilloscope.
//   pat 2 : "worst slow" the same, but cin toggles about 6 times per second.    You can SEE it on the LEDs.
//   pat 3 : "manual"     you set a, b with the switches and cin with btn[1].
//
// LEDs
//   led[3:0] sum   led[4] cout   led[5] cin applied   led[6] copy of the clock (scope trigger)
//   led[7] FAIL (latched)   led[8] PASS (one whole sweep checked, no error)
//   led[10:9] current pattern   led[11] slow-rate "heartbeat"   led[13] cout of an UNREGISTERED copy (scope delay probe)
//------------------------------------------------------------------
module fpga_cla_top #(
    parameter SLOW   = 24,   // pattern 2 : one step every 2^SLOW clocks (24 -> 5.96 Hz); small values for simulation
    parameter DB     = 20,   // button debounce 2^DB clocks (about 10 ms); small value for simulation
    parameter INJECT = 0     // 1 = deliberately break sum[0] so that the FAIL detection can be tested (simulation only)
)(
    input         clk,       // 100 MHz, pin F14
    input  [15:0] sw,
    input  [3:0]  btn,
    output [15:0] led
);

    // ---------------- buttons and switches ----------------
    wire rst, nextpat, cin_btn;
    sync2     s_rst (clk, btn[3], rst);
    sync2     s_cin (clk, btn[1], cin_btn);
    btn_pulse #(DB) b_pat (clk, btn[2], nextpat);

    reg [1:0] pat = 2'd0;
    always @(posedge clk) begin
        if (rst) pat <= 2'd0;
        else if (nextpat) pat <= pat + 2'd1;
    end

    // ---------------- slow tick for pattern 2 ----------------
    reg [SLOW-1:0] slow = 0;
    always @(posedge clk) slow <= slow + 1'b1;
    wire step = (pat == 2'd2) ? (&slow) : 1'b1;      // pattern 2 moves slowly, all others every clock

    // ---------------- vector generator ----------------
    reg  [8:0] sweep = 9'd0;                         // {cin, a, b} in pattern 0
    reg        tog   = 1'b0;                         // cin in patterns 1 and 2
    reg  [3:0] g_a = 0, g_b = 0;
    reg        g_cin = 0;
    wire       sweep_wrap = (pat == 2'd0) && step && (sweep == 9'd511);

    always @(posedge clk) begin
        if (rst) begin sweep <= 0; tog <= 0; end
        else if (step) begin
            sweep <= sweep + 1'b1;
            tog   <= ~tog;
        end
        case (pat)
            2'd0:    begin g_a <= sweep[7:4]; g_b <= sweep[3:0]; g_cin <= sweep[8]; end
            2'd1,
            2'd2:    begin g_a <= 4'b1111;    g_b <= 4'b0000;    g_cin <= tog;      end
            default: begin g_a <= sw[3:0];    g_b <= sw[7:4];    g_cin <= cin_btn;  end
        endcase
    end

    // ---------------- the design under test (Fig. 1(i)) ----------------
    wire [3:0] sum;
    wire       cout;
    cla_4bit_reg dut (clk, g_a, g_b, g_cin, sum, cout);

    // ---------------- scope probe : the same adder WITHOUT flip-flops ----------------
    // led[13] = carry out of a purely combinational copy fed straight from the generator registers.
    // Scope CH1 on led[5] (cin) and CH2 on led[13] (cout_comb): the delay between the edges is the
    // adder's propagation delay in the FPGA (input flop -> LUTs/routing -> output pin).
    wire [3:0] sum_c;
    wire       cout_c;
    cla_4bit probe (g_a, g_b, g_cin, sum_c, cout_c);

    // ---------------- checker ----------------
    // the DUT needs two clock edges (input flops, output flops); the expected value goes through the same two stages
    reg [4:0] e1 = 0, e2 = 0;
    reg [2:0] warm = 0;                              // ignore the first three clocks after a reset
    wire [4:0] got = {cout, sum[3:1], sum[0] ^ (INJECT != 0)};
    reg fail = 1'b0, pass = 1'b0;
    always @(posedge clk) begin
        e1 <= g_a + g_b + g_cin;
        e2 <= e1;
        if (rst) begin warm <= 0; fail <= 0; pass <= 0; end
        else begin
            warm <= {warm[1:0], 1'b1};
            if (warm[2] && (got !== e2)) fail <= 1'b1;
            if (sweep_wrap && warm[2] && !fail && (got === e2)) pass <= 1'b1;
        end
    end

    assign led = { 2'b0, cout_c, 1'b0, slow[SLOW-1], pat, pass, fail, clk, g_cin, got };
endmodule
