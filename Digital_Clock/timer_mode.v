module timer_mode (
    input  wire clk,
    input  wire tick_sec,
    input  wire blink_slow,
    input  wire set_en,
    input  wire [1:0] view,
    input  wire [2:0] field,
    input  wire btn_up,
    input  wire btn_down,
    input  wire btn_start,
    input  wire btn_restore,
    input  wire btn_clear,
    output wire [15:0] bcd,
    output wire [3:0] dp,
    output wire done,
    output wire [15:0] bar
);
    reg [6:0] hour;     reg [5:0] minute;     reg [5:0] second;      // running value
    reg [6:0] p_hour;   reg [5:0] p_min;      reg [5:0] p_sec;       // preset (last set value)
    reg running, finished;

    initial begin
        hour = 0; minute = 0; second = 0;
        p_hour = 0; p_min = 0; p_sec = 0;
        running = 0; finished = 0;
    end

    reg [6:0] nh;
    reg [5:0] nm;

    always @(posedge clk) begin
        if (btn_clear) begin
            hour <= 0; minute <= 0; second <= 0;
            p_hour <= 0; p_min <= 0; p_sec <= 0;
            running <= 0; finished <= 0;
        end
        else if (btn_restore) begin
            hour <= p_hour; minute <= p_min; second <= p_sec;
            running <= 0; finished <= 0;
        end
        else if (set_en & (btn_up | btn_down)) begin
            running <= 0; finished <= 0;
            if (field == 3'd0) begin
                nh = btn_up ? ((hour == 99) ? 7'd0 : hour + 7'd1) 
                            : ((hour == 0)  ? 7'd99 : hour - 7'd1);
                hour <= nh;  p_hour <= nh;
            end 
            else if (field == 3'd1) begin
                nm = btn_up ? ((minute == 59) ? 6'd0 : minute + 6'd1) 
                            : ((minute == 0)  ? 6'd59 : minute - 6'd1);
                minute <= nm;  p_min <= nm;
            end 
            else begin
                nm = btn_up ? ((second == 59) ? 6'd0 : second + 6'd1) 
                            : ((second == 0)  ? 6'd59 : second - 6'd1);
                second <= nm;  p_sec <= nm;
            end
        end
        else if (btn_start) begin
            if (finished) finished <= 1'b0;                          // stop the alert
            else if ((hour != 0) || (minute != 0) || (second != 0))  // cannot start at zero
                running <= ~running;
        end
        else if (running & tick_sec) begin
            if (hour == 0 && minute == 0 && second == 1) begin       // reaches 00:00:00
                second   <= 0;
                running  <= 0;
                finished <= 1;
            end 
            else if (second != 0) begin
                second <= second - 6'd1;
            end 
            else begin
                second <= 6'd59;
                if (minute != 0) minute <= minute - 6'd1;
                else begin
                    minute <= 6'd59;
                    hour   <= hour - 7'd1;
                end
            end
        end
    end

    assign done = finished;

    //display
    wire show_hm = set_en ? (field == 3'd0) : view[0];
    wire [6:0] left_val = show_hm ? hour : {1'b0, minute};
    wire [6:0] right_val = show_hm ? {1'b0, minute} : {1'b0, second};

    wire [3:0] l_tens, l_ones, r_tens, r_ones;
    two_digit u_left  (.value(left_val),  .tens(l_tens), .ones(l_ones));
    two_digit u_right (.value(right_val), .tens(r_tens), .ones(r_ones));

    assign bcd = {l_tens, l_ones, r_tens, r_ones};
    wire colon = running ? blink_slow : 1'b1;
    assign dp  = {1'b0, colon, 2'b00};

    // LED bar for the last 16 seconds: n seconds left -> n LEDs on
    wire [16:0] bar_full = (17'd1 << second) - 17'd1;
    assign bar = (running && hour == 0 && minute == 0 && second <= 16) ? bar_full[15:0] : 16'h0000;
endmodule
