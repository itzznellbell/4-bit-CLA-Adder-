//------------------------------------------------------------------
// Testbench for the 4-bit CLA
// Part 1 : a few directed vectors (including the WORST CASE, where the
//          carry has to travel through all four bits)
// Part 2 : ALL 512 input combinations (a, b, cin), each one checked against
//          the ordinary "+" operator.
//------------------------------------------------------------------
`timescale 1ns/1ps

module cla_4bit_tb;

    reg  [3:0] a, b;
    reg        cin;
    wire [3:0] sum;
    wire       cout;

    cla_4bit dut (a, b, cin, sum, cout);

    // the correct answer, from the ordinary "+" operator (5 bits = carry + sum)
    wire [4:0] expected = a + b + cin;

    initial begin
        $dumpfile("cla_4bit.vcd");
        $dumpvars(0, cla_4bit_tb);
    end

    // 'add' applies one input vector, waits, and prints the result
    task add;
        input [3:0] x;
        input [3:0] y;
        input       c;
        begin
            a = x;  b = y;  cin = c;
            #10;
            $display("%b + %b + %b = cout %b sum %b   (expected %b %b)  %s",
                     a, b, cin, cout, sum, expected[4], expected[3:0],
                     ({cout, sum} === expected) ? "ok" : "WRONG");
        end
    endtask

    integer n, errors;

    initial begin
        $timeformat(-9, 0, " ns", 6);
        errors = 0;

        // ---------------- 1. DIRECTED VECTORS ----------------
        $display("---- directed vectors ----");
        add(4'b0000, 4'b0000, 0);    // 0 + 0
        add(4'b0101, 4'b0011, 0);    // 5 + 3 = 8
        add(4'b1001, 4'b0110, 1);    // 9 + 6 + 1 = 16 -> sum 0000, cout 1
        add(4'b1111, 4'b1111, 1);    // largest possible : 15 + 15 + 1 = 31
        add(4'b1111, 4'b0000, 0);    // WORST CASE (before) : every p = 1, cin = 0
        add(4'b1111, 4'b0000, 1);    // WORST CASE (after)  : cin rises, carry runs to cout
        add(4'b1111, 4'b0000, 0);    // cin falls again

        // ---------------- 2. ALL 512 COMBINATIONS ----------------
        $dumpoff;   // waveform file keeps only the directed part
        $display("---- checking all 512 input combinations ----");
        for (n = 0; n < 512; n = n + 1) begin
            {cin, a, b} = n;         // the 9 bits of n become cin, a, b
            #5;
            if ({cout, sum} !== expected) begin
                errors = errors + 1;
                $display("ERROR : a=%b b=%b cin=%b  got %b%b  expected %b", a, b, cin, cout, sum, expected);
            end
        end

        if (errors == 0) $display("PASS : all 512 combinations are correct");
        else             $display("FAIL : %0d wrong results", errors);
        $finish;
    end

endmodule
