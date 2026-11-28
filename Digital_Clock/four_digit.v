// four_digit.v : splits a number 0..9999 into four decimal digits (dataflow)
module four_digit (
    input  wire [13:0] value,
    output wire [3:0]  thousands,
    output wire [3:0]  hundreds,
    output wire [3:0]  tens,
    output wire [3:0]  ones
);
    wire [13:0] th = value / 1000;
    wire [13:0] hu = (value / 100) % 10;
    wire [13:0] te = (value / 10) % 10;
    wire [13:0] on = value % 10;
    assign thousands = th[3:0];
    assign hundreds  = hu[3:0];
    assign tens      = te[3:0];
    assign ones      = on[3:0];
endmodule
