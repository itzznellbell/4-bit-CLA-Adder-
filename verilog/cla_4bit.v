//------------------------------------------------------------------
// Project : 4-bit Carry Look-Ahead Adder (CLA)
//
// A ripple-carry adder is slow because every full adder has to WAIT for
// the carry of the one before it. A carry look-ahead adder (Mano, Sec. 4.5)
// calculates every carry DIRECTLY from the inputs, all at the same time.
//
// For every bit i we first make two helper signals:
//     p[i] = a[i] XOR b[i]    "propagate" : a carry coming IN passes through this bit
//     g[i] = a[i] AND b[i]    "generate"  : this bit creates a carry on its own
//
// A carry leaves bit i if it is generated here OR propagated from below:
//     c[i+1] = g[i] + p[i].c[i]
// If we keep substituting the carry below, every carry depends ONLY on
// p, g and c[0] (= cin), so none of them has to wait for another carry.
//
//   a,b --> [ P / G ] --p,g--> [ carry look-ahead ] --c1..c4--> [ sum XORs ] --> sum
//                                       ^                  |
//                                      cin                 +--> c4 = cout
//
// Vectors: [3:0] means 4 bits, bit 3 is the left-most (MSB), bit 0 the right-most.
//------------------------------------------------------------------

module cla_4bit (
    input  [3:0] a,
    input  [3:0] b,
    input        cin,
    output [3:0] sum,
    output       cout
);

    wire [3:0] p, g;         // propagate and generate of each bit
    wire [4:0] c;            // carries : c[0] = cin, c[4] = cout

    // ---- block 1 : propagate and generate ----
    assign p = a ^ b;        // 1 where the two bits are different
    assign g = a & b;        // 1 where both bits are 1

    // ---- block 2 : carry look-ahead (all carries calculated in parallel) ----
    assign c[0] = cin;
    assign c[1] = g[0] | (p[0] & c[0]);
    assign c[2] = g[1] | (p[1] & g[0])
                       | (p[1] & p[0] & c[0]);
    assign c[3] = g[2] | (p[2] & g[1])
                       | (p[2] & p[1] & g[0])
                       | (p[2] & p[1] & p[0] & c[0]);
    assign c[4] = g[3] | (p[3] & g[2])
                       | (p[3] & p[2] & g[1])
                       | (p[3] & p[2] & p[1] & g[0])
                       | (p[3] & p[2] & p[1] & p[0] & c[0]);

    // ---- block 3 : sum = propagate XOR the carry coming into that bit ----
    assign sum  = p ^ c[3:0];
    assign cout = c[4];

endmodule
