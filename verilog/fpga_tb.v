// Testbench for both board tops: runs full sweeps with small SLOW/DB, checks PASS lights,
// then injects a fault (INJECT=1) and checks FAIL lights.  Run: see README.
`timescale 1ns/1ps
module fpga_tb;
    reg clk = 0; always #5 clk = ~clk;
    reg [15:0] sw = 0; reg [3:0] btn = 0;
    wire [15:0] led_c, led_s, led_cf, led_sf;
    fpga_cla_top  #(.SLOW(4),.DB(3))             c  (clk,sw,btn,led_c);
    fpga_simd_top #(.SLOW(4),.DB(3))             s  (clk,sw,btn,led_s);
    fpga_cla_top  #(.SLOW(4),.DB(3),.INJECT(1))  cf (clk,sw,btn,led_cf);
    fpga_simd_top #(.SLOW(4),.DB(3),.INJECT(1))  sf (clk,sw,btn,led_sf);
    integer errs = 0;
    task check(input cond, input [255:0] msg); begin
        if (!cond) begin errs = errs + 1; $display("FAIL: %0s", msg); end end endtask
    initial begin
        btn[3] = 1; repeat (6) @(posedge clk); btn[3] = 0;
        repeat (270000) @(posedge clk);                      // > 2^18 sweep
        check(led_c[8]   === 1 && led_c[7]   === 0, "CLA pass/fail");
        check(led_s[14]  === 1 && led_s[13]  === 0, "SIMD pass/fail");
        check(led_cf[7]  === 1 && led_cf[8]  === 0, "CLA fault must be caught");
        check(led_sf[13] === 1 && led_sf[14] === 0, "SIMD fault must be caught");
        // manual pattern: press btn[2] three times -> pattern 3
        repeat (3) begin btn[2] = 1; repeat (40) @(posedge clk); btn[2] = 0; repeat (40) @(posedge clk); end
        sw = 16'h2B95; btn[1] = 0; btn[0] = 0; repeat (20) @(posedge clk);
        check(led_s[7:0] === 8'hC0 && led_s[9] === 0, "SIMD manual 95+2B mode0 = C0");
        btn[1] = 1; btn[0] = 1; repeat (20) @(posedge clk);   // mode1 cin=1: low 5+B+1=11 (carry), high 9+2=B
        check(led_s[7:0] === 8'hB1 && led_s[9] === 0 && led_s[8] === 1, "SIMD manual mode1 = B1, carry-lo");
        if (errs == 0) $display("PASS : both board tops OK (sweeps pass, injected faults caught, manual mode works)");
        $finish;
    end
endmodule
