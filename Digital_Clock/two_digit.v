// two_digit.v : splits a number 0..99 into tens digit and ones digit (dataflow)
module two_digit (
    input  wire [6:0] value,
    output wire [3:0] tens,
    output wire [3:0] ones
);
    wire [6:0] t = value / 10;
    wire [6:0] o = value % 10;
    assign tens = t[3:0];
    assign ones = o[3:0];
endmodule
