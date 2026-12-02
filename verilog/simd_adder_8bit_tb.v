//------------------------------------------------------------------
// Testbench for the SIMD 8-bit adder
// Part 1 : directed vectors in both modes
// Part 2 : ALL 2^18 input combinations (a, b, cin, simd_mode), checked
//          against the ordinary "+" operator.
//------------------------------------------------------------------
`timescale 1ns/1ps

module simd_adder_8bit_tb;

    reg  [7:0] a, b;
    reg        cin, simd_mode;
    wire [7:0] sum;
    wire       cout_lo, cout_hi;

    simd_adder_8bit dut (a, b, cin, simd_mode, sum, cout_lo, cout_hi);

    initial begin
        $dumpfile("simd_adder_8bit.vcd");
        $dumpvars(0, simd_adder_8bit_tb);
    end

    reg [4:0] lo;               // {carry, sum} of the lower 4 bits : a[3:0] + b[3:0] + cin
    reg [4:0] hi;               // {carry, sum} of the upper 4 bits (mode 1 : no carry-in)
    reg [8:0] full;             // {carry, sum} of the whole 8-bit addition (mode 0)
    reg [7:0] exp_sum;          // expected sum
    reg       exp_clo, exp_chi; // expected carries

    // works out what the outputs SHOULD be, using the ordinary "+" operator
    task work_out_expected;
        begin
            lo   = a[3:0] + b[3:0] + cin;
            hi   = a[7:4] + b[7:4];
            full = a + b + cin;
            exp_clo = lo[4];
            if (simd_mode == 0) begin       // one 8-bit adder
                exp_sum = full[7:0];
                exp_chi = full[8];
            end else begin                  // two independent 4-bit adders
                exp_sum = {hi[3:0], lo[3:0]};
                exp_chi = hi[4];
            end
        end
    endtask

    // 'add' applies one vector, waits, prints the result
    task add;
        input [7:0] x;
        input [7:0] y;
        input       c;
        input       m;
        begin
            a = x;  b = y;  cin = c;  simd_mode = m;
            #10;
            work_out_expected;
            $display("mode=%b  %h + %h + %b -> sum=%h cout_lo=%b cout_hi=%b   (expected %h %b %b)  %s",
                     simd_mode, a, b, cin, sum, cout_lo, cout_hi, exp_sum, exp_clo, exp_chi,
                     ({cout_hi, cout_lo, sum} === {exp_chi, exp_clo, exp_sum}) ? "ok" : "WRONG");
        end
    endtask

    integer n, errors;

    initial begin
        errors = 0;

        // ---------------- 1. DIRECTED VECTORS ----------------
        $display("---- mode 0 : one 8-bit adder ----");
        add(8'hFF, 8'h00, 0, 0);     // before the worst case
        add(8'hFF, 8'h00, 1, 0);     // carry runs through BOTH CLAs : sum 00, cout_hi 1
        add(8'h0F, 8'h01, 0, 0);     // carry crosses from the lower to the upper CLA
        $display("---- mode 1 : two 4-bit adders ----");
        add(8'hFF, 8'h00, 1, 1);     // lower F+0+1 overflows, upper must stay F (carry blocked)
        add(8'h0F, 8'h01, 0, 1);     // lower overflows, upper must NOT get the carry
        add(8'h95, 8'h6B, 1, 1);     // two independent additions

        // ---------------- 2. ALL 2^18 COMBINATIONS ----------------
        $dumpoff;   // waveform file keeps only the directed part
        $display("---- checking all 262144 input combinations ----");
        for (n = 0; n < 262144; n = n + 1) begin
            {simd_mode, cin, a, b} = n;      // the 18 bits of n become the inputs
            #1;
            work_out_expected;
            if ({cout_hi, cout_lo, sum} !== {exp_chi, exp_clo, exp_sum}) begin
                errors = errors + 1;
                if (errors < 10)
                    $display("ERROR : mode=%b a=%h b=%h cin=%b  got %h %b %b  expected %h %b %b",
                             simd_mode, a, b, cin, sum, cout_lo, cout_hi, exp_sum, exp_clo, exp_chi);
            end
        end

        if (errors == 0) $display("PASS : all 262144 combinations are correct in both modes");
        else             $display("FAIL : %0d wrong results", errors);
        $finish;
    end

endmodule
