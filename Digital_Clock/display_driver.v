module display_driver (
    input  wire clk,
    input  wire [15:0] bcd,          
    input  wire [3:0] dp_in,         
    input  wire blank,        
    input  wire [1:0] brightness,
    output reg  [6:0] seg,           
    output wire dp,
    output wire [3:0] an
);
    reg [17:0] refresh = 0;
    always @(posedge clk) refresh <= refresh + 1;

    wire [1:0] digit_sel = refresh[17:16];     
    wire [3:0] pwm_cnt   = refresh[9:6];       

    reg [3:0] digit;
    reg dp_bit;
    reg [3:0] an_sel;
    always @(*) begin
        case (digit_sel)
            2'd0:    begin digit = bcd[3:0];   dp_bit = dp_in[0]; an_sel = 4'b1110; end     
            2'd1:    begin digit = bcd[7:4];   dp_bit = dp_in[1]; an_sel = 4'b1101; end    
            2'd2:    begin digit = bcd[11:8];  dp_bit = dp_in[2]; an_sel = 4'b1011; end
            default: begin digit = bcd[15:12]; dp_bit = dp_in[3]; an_sel = 4'b0111; end        
        endcase
    end

    // how many of the 16 PWM steps the display is ON
    reg [4:0] on_steps;
    always @(*) begin
        case (brightness)
            2'd0: on_steps = 5'd16;
            2'd1: on_steps = 5'd8;
            2'd2: on_steps = 5'd3;
            default: on_steps = 5'd1;
        endcase
    end
    wire pwm_on = ({1'b0, pwm_cnt} < on_steps);

    assign an = (blank | ~pwm_on) ? 4'b1111 : an_sel;
    assign dp = ~dp_bit;

    always @(*) begin
        case (digit)
            4'd0:    seg = 7'b1000000;
            4'd1:    seg = 7'b1111001;
            4'd2:    seg = 7'b0100100;
            4'd3:    seg = 7'b0110000;
            4'd4:    seg = 7'b0011001;
            4'd5:    seg = 7'b0010010;
            4'd6:    seg = 7'b0000010;
            4'd7:    seg = 7'b1111000;
            4'd8:    seg = 7'b0000000;
            4'd9:    seg = 7'b0010000;
            default: seg = 7'b0111111;     // anything else shows a dash
        endcase
    end
endmodule
