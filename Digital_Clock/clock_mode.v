module clock_mode (
    input wire clk,
    input wire tick_sec,
    input wire blink_slow,
    input wire set_en,          
    input wire [1:0] view,
    input wire [2:0] field,
    input wire fmt12,
    input wire btn_up,
    input wire btn_down,
    output reg [4:0] hour,
    output reg [5:0] minute,
    output reg [5:0] second,
    output reg [4:0] day,
    output reg [3:0] month,
    output reg [13:0] year,
    output wire [15:0] bcd,             
    output wire [3:0] dp               
);
    // power-up date and time: 01/01/2026 00:00:00
    initial begin
        hour = 0; minute = 0; second = 0;
        day = 1;  month = 1;  year = 2026;
    end

    // calendar helpers
    wire leap = (((year % 4) == 0) && ((year % 100) != 0)) || ((year % 400) == 0);

    reg [4:0] days_in_month;
    always @(*) begin
        case (month)
            4'd1, 4'd3, 4'd5, 4'd7, 4'd8, 4'd10, 4'd12: days_in_month = 5'd31;
            4'd4, 4'd6, 4'd9, 4'd11: days_in_month = 5'd30;
            4'd2: days_in_month = leap ? 5'd29 : 5'd28;
            default: days_in_month = 5'd31;
        endcase
    end

    // time keeping + editing 
    wire edit_up   = set_en & btn_up;
    wire edit_down = set_en & btn_down;

    always @(posedge clk) begin
        // if month/year was edited and the day no longer fits, pull it back
        if (day > days_in_month) day <= days_in_month;

        if (edit_up | edit_down) begin
            case (field)
                3'd0: hour   <= edit_up ? ((hour   == 23) ? 5'd0  : hour   + 5'd1) 
                                        : ((hour   == 0)  ? 5'd23 : hour   - 5'd1);
                3'd1: minute <= edit_up ? ((minute == 59) ? 6'd0  : minute + 6'd1) 
                                        : ((minute == 0)  ? 6'd59 : minute - 6'd1);
                3'd2: day    <= edit_up ? ((day >= days_in_month) ? 5'd1 : day + 5'd1) 
                                        : ((day <= 1) ? days_in_month : day - 5'd1);
                3'd3: month  <= edit_up ? ((month == 12) ? 4'd1  : month + 4'd1) 
                                        : ((month == 1)  ? 4'd12 : month - 4'd1);
                3'd4: year   <= edit_up ? ((year == 9999) ? 14'd1    : year + 14'd1) 
                                        : ((year <= 1)    ? 14'd9999 : year - 14'd1);
                3'd5: second <= 6'd0;
                default: ;
            endcase
        end
        else if (tick_sec) begin
            if (second == 59) begin
                second <= 0;
                if (minute == 59) begin
                    minute <= 0;
                    if (hour == 23) begin
                        hour <= 0;
                        // midnight: move the calendar
                        if (day >= days_in_month) begin
                            day <= 1;
                            if (month == 12) begin
                                month <= 1;
                                year  <= (year == 9999) ? 14'd1 : year + 14'd1;
                            end 
                            else month <= month + 4'd1;
                        end 
                        else day <= day + 5'd1;
                    end 
                    else hour <= hour + 5'd1;
                end 
                else minute <= minute + 6'd1;
            end 
            else second <= second + 6'd1;
        end
    end

    // while editing, jump to the view that contains the edited field
    reg [1:0] shown;
    always @(*) begin
        if (set_en) begin
            case (field)
                3'd0, 3'd1: shown = 2'b00;     // HH:MM
                3'd2, 3'd3: shown = 2'b10;     // DD:MM
                3'd4:       shown = 2'b11;     // YYYY
                default:    shown = 2'b01;     // MM:SS
            endcase
        end else shown = view;
    end

    // 12-hour conversion: 0 -> 12, 13..23 -> 1..11
    wire [4:0] hour12 = (hour == 0) ? 5'd12 : ((hour > 12) ? (hour - 5'd12) : hour);
    wire [4:0] hour_shown = fmt12 ? hour12 : hour;
    wire pm = (hour >= 12);

    reg [6:0] left_val, right_val;
    always @(*) begin
        case (shown)
            2'b00:   begin left_val = hour_shown; right_val = minute; end
            2'b01:   begin left_val = minute;     right_val = second; end
            default: begin left_val = day;        right_val = month;  end
        endcase
    end

    wire [3:0] l_tens, l_ones, r_tens, r_ones;
    two_digit u_left  (.value(left_val),  .tens(l_tens), .ones(l_ones));
    two_digit u_right (.value(right_val), .tens(r_tens), .ones(r_ones));

    wire [3:0] y_th, y_hu, y_te, y_on;
    four_digit u_year (.value(year), .thousands(y_th), .hundreds(y_hu), .tens(y_te), .ones(y_on));

    assign bcd = (shown == 2'b11) ? {y_th, y_hu, y_te, y_on} : {l_tens, l_ones, r_tens, r_ones}; 

    // colon = dot of 2nd digit from left: blinks for time, steady for date
    wire colon = (shown == 2'b10) ? 1'b1 : blink_slow;
    assign dp  = (shown == 2'b11) ? 4'b0000 : {1'b0, colon, 1'b0, (shown == 2'b00) & fmt12 & pm};
endmodule
