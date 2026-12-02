//------------------------------------------------------------------
// Small helper blocks shared by the two Boolean Board test designs.
//
// btn_pulse : a push button is slow and bouncy.  We (1) copy it through two
//             flip-flops (so a signal that is not synchronous to the clock cannot
//             upset the design), (2) accept a new value only after it has stayed the same for
//             2^DB clock cycles (debounce), and (3) give ONE clock-wide pulse
//             when the button goes from released to pressed.
//             DB = 20 -> about 10 ms at 100 MHz.  (The testbenches use a small DB.)
//------------------------------------------------------------------
module btn_pulse #(parameter DB = 20) (
    input  clk,
    input  in,
    output reg pulse
);
    reg [1:0]    s      = 2'b00;      // two-flip-flop synchroniser
    reg          stable = 1'b0;       // debounced button value
    reg [DB-1:0] cnt    = 0;

    always @(posedge clk) begin
        s     <= {s[0], in};
        pulse <= 1'b0;
        if (s[1] == stable) cnt <= 0;               // nothing changed
        else begin
            cnt <= cnt + 1'b1;
            if (&cnt) begin                         // new value was steady long enough
                stable <= s[1];
                pulse  <= s[1];                     // pulse only on release -> press
                cnt    <= 0;
            end
        end
    end
endmodule

//------------------------------------------------------------------
// sync2 : two-flip-flop synchroniser for a level signal (a slide switch or a held button).
//------------------------------------------------------------------
module sync2 (input clk, input in, output out);
    reg [1:0] s = 2'b00;
    always @(posedge clk) s <= {s[0], in};
    assign out = s[1];
endmodule
