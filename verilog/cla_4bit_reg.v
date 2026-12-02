//------------------------------------------------------------------
// 4-bit CLA between registers  (Fig. 1(i) of the project)
//
//        clk                       clk
//         |                         |
//   a --> [ input  ] --> [ CLA ] --> [ output ] --> sum
//   b --> [ flip-   ]                [ flip-   ] --> cout
//  cin--> [ flops   ]                [ flops   ]
//
//   clock edge k   : a, b, cin are copied into the input flip-flops
//   between k and k+1 : the CLA calculates
//   clock edge k+1 : sum and cout are copied into the output flip-flops
// So the answer for the inputs seen at edge k appears after edge k+1.
// The clock period must be long enough for the CLA to finish: this is
// what limits the maximum frequency.
//------------------------------------------------------------------

module cla_4bit_reg (
    input            clk,
    input      [3:0] a,
    input      [3:0] b,
    input            cin,
    output reg [3:0] sum,
    output reg       cout
);

    reg  [3:0] a_r, b_r;     // input flip-flops
    reg        cin_r;
    wire [3:0] sum_w;        // output of the CLA, before the output flip-flops
    wire       cout_w;

    // input flip-flops (positive clock edge)
    always @(posedge clk) begin
        a_r   <= a;
        b_r   <= b;
        cin_r <= cin;
    end

    // the CLA between the two sets of flip-flops
    cla_4bit cla (a_r, b_r, cin_r, sum_w, cout_w);

    // output flip-flops (positive clock edge)
    always @(posedge clk) begin
        sum  <= sum_w;
        cout <= cout_w;
    end

endmodule
