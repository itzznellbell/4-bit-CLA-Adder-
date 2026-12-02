//------------------------------------------------------------------
// Testbench for the registered 4-bit CLA
// The answer for the inputs applied before clock edge k appears after
// edge k+1 (two edges), so we keep a small "expected" pipeline:
//     e1 = expected value one edge ago,  e2 = two edges ago.
// Inputs are changed on the FALLING edge (far from the rising edge,
// so there are no timing problems in this functional test).
//------------------------------------------------------------------
`timescale 1ns/1ps

module cla_4bit_reg_tb;

    reg        clk;
    reg  [3:0] a, b;
    reg        cin;
    wire [3:0] sum;
    wire       cout;

    cla_4bit_reg dut (clk, a, b, cin, sum, cout);

    initial clk = 0;
    always #5 clk = ~clk;              // 10 ns period (functional test only)

    initial begin
        $dumpfile("cla_4bit_reg.vcd");
        $dumpvars(0, cla_4bit_reg_tb);
    end

    reg [4:0] e1, e2;                  // expected results, delayed like the hardware
    always @(posedge clk) begin
        e1 <= a + b + cin;
        e2 <= e1;
    end

    integer cycle, errors;

    // on every falling edge : check the output, then apply new inputs
    always @(negedge clk) begin
        cycle = cycle + 1;
        if (cycle > 3 && {cout, sum} !== e2) begin
            errors = errors + 1;
            $display("ERROR in cycle %0d : got %b%b expected %b", cycle, cout, sum, e2);
        end
        if (cycle < 6) begin           // first : the worst case 1111 + 0000, cin toggling
            a = 4'b1111;  b = 4'b0000;  cin = cycle[0];
        end else begin                 // then : random numbers
            a = $random;  b = $random;  cin = $random;
        end
    end

    initial begin
        cycle = 0;  errors = 0;
        a = 0;  b = 0;  cin = 0;
        #3000;
        if (errors == 0) $display("PASS : registered CLA is correct for %0d clock cycles", cycle);
        else             $display("FAIL : %0d wrong results", errors);
        $finish;
    end

endmodule
