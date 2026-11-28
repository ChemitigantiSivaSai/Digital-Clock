module alarm_mode (
    input  wire clk,
    input  wire blink_slow,
    input  wire set_en,
    input  wire armed,
    input  wire [1:0]  view,
    input  wire [2:0]  field,
    input  wire [4:0]  cur_hour,
    input  wire [5:0]  cur_min,
    input  wire btn_up,
    input  wire btn_down,
    input  wire btn_stop,
    input  wire btn_snooze,
    output wire ring,
    output wire [15:0] bcd,
    output wire [3:0]  dp
);
    reg [4:0] alarm_h;   reg [5:0] alarm_m;    
    reg [4:0] ring_h;    reg [5:0] ring_m;      
    reg silenced;        
    reg snoozed;         
    reg match_prev;

    initial begin
        alarm_h = 7; alarm_m = 0; ring_h = 7; ring_m = 0;
        silenced = 0; snoozed = 0; match_prev = 0;
    end

    wire match = armed & (cur_hour == ring_h) & (cur_min == ring_m);
    assign ring = match & ~silenced;

    // snooze time = now + 5 minutes
    wire [6:0] snz_sum = {1'b0, cur_min} + 7'd5;
    wire snz_carry = (snz_sum >= 60);
    wire [5:0] snz_m = snz_carry ? (snz_sum - 7'd60) : snz_sum[5:0];
    wire [4:0] snz_h = snz_carry ? ((cur_hour == 23) ? 5'd0 : cur_hour + 5'd1) : cur_hour;

    reg [4:0] new_h;
    reg [5:0] new_m;

    always @(posedge clk) begin
        match_prev <= match;
        // the ringing minute just ended -> clear flags, go back to the real alarm time
        if (match_prev & ~match) begin
            silenced <= 1'b0;
            snoozed  <= 1'b0;
            if (!snoozed) begin
                ring_h <= alarm_h;
                ring_m <= alarm_m;
            end
        end
        if (ring & btn_stop) silenced <= 1'b1;
        if (ring & btn_snooze) begin
            ring_h  <= snz_h;
            ring_m  <= snz_m;
            snoozed <= 1'b1;
        end
        // editing the alarm time
        if (set_en & (btn_up | btn_down)) begin
            new_h = alarm_h;
            new_m = alarm_m;
            if (field == 3'd0) begin
                if (btn_up) new_h = (alarm_h == 23) ? 5'd0 : alarm_h + 5'd1;
                else new_h = (alarm_h == 0)  ? 5'd23 : alarm_h - 5'd1;
            end 
            else begin
                if (btn_up) new_m = (alarm_m == 59) ? 6'd0 : alarm_m + 6'd1;
                else        new_m = (alarm_m == 0)  ? 6'd59 : alarm_m - 6'd1;
            end
            alarm_h <= new_h;  alarm_m <= new_m;
            ring_h  <= new_h;  ring_m  <= new_m;
        end
    end
    //remaining time until the next ring (HH:MM)
    reg [6:0] min_wide;
    reg [5:0] hr_wide;
    reg [5:0] rem_m;
    reg [4:0] rem_h;
    always @(*) begin
        min_wide = {1'b0, ring_m} + 7'd60 - {1'b0, cur_min};     
        if (ring_m >= cur_min) begin
            rem_m   = ring_m - cur_min;
            hr_wide = {1'b0, ring_h} + 6'd24 - {1'b0, cur_hour};
        end 
        else begin
            rem_m   = min_wide[5:0];
            hr_wide = {1'b0, ring_h} + 6'd23 - {1'b0, cur_hour};  
        end
        rem_h = (hr_wide >= 24) ? (hr_wide - 6'd24) : hr_wide[4:0];
    end
    //display
    wire [1:0] shown = set_en ? 2'b00 : view;
    reg  [6:0] left_val, right_val;
    always @(*) begin
        case (shown)
            2'b01:   begin left_val = cur_hour; right_val = cur_min; end
            2'b10:   begin left_val = rem_h;    right_val = rem_m;   end
            default: begin left_val = alarm_h;  right_val = alarm_m; end
        endcase
    end

    wire [3:0] l_tens, l_ones, r_tens, r_ones;
    two_digit u_left  (.value(left_val),  .tens(l_tens), .ones(l_ones));
    two_digit u_right (.value(right_val), .tens(r_tens), .ones(r_ones));

    assign bcd = {l_tens, l_ones, r_tens, r_ones};
    wire colon = (shown == 2'b00 || shown == 2'b11) ? 1'b1 : blink_slow;
    assign dp  = {1'b0, colon, 1'b0, armed};
endmodule
