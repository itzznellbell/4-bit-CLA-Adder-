//------------------------------------------------------------------
// SIMD (reconfigurable) 8-bit adder made from two 4-bit CLAs   (Part II)
//
//   simd_mode = 0 : ONE 8-bit adder       (carry of the lower CLA goes into the upper CLA)
//   simd_mode = 1 : TWO 4-bit adders      (the carry between them is forced to 0)
//
//            +-----------+  c_mid   +-------+  c_gated   +-----------+
//   cin ---> | lower CLA |--------->|  AND  |----------->| upper CLA |---> cout_hi
//            | a[3:0] b[3:0]        +---^---+            | a[7:4] b[7:4]
//            +-----------+              |                +-----------+
//                  |              ~simd_mode                   |
//               sum[3:0]                                    sum[7:4]
//------------------------------------------------------------------

module simd_adder_8bit (
    input  [7:0] a,
    input  [7:0] b,
    input        cin,
    input        simd_mode,
    output [7:0] sum,
    output       cout_lo,       // carry out of the lower 4 bits
    output       cout_hi        // carry out of the upper 4 bits (= the 8-bit carry in mode 0)
);

    wire c_mid;                 // carry out of the lower CLA
    wire c_gated;               // carry into the upper CLA

    cla_4bit lower (a[3:0], b[3:0], cin,     sum[3:0], c_mid);

    // carry-gating cell : the carry passes only when simd_mode = 0
    assign c_gated = c_mid & ~simd_mode;

    cla_4bit upper (a[7:4], b[7:4], c_gated, sum[7:4], cout_hi);

    assign cout_lo = c_mid;

endmodule
