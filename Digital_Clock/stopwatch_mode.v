module stopwatch_mode (
    input  wire clk,
    input  wire tick_cs,
    input  wire blink_slow,
    input  wire [1:0] view,
    input  wire [1:0] lap_sel,
    input  wire btn_start,
    input  wire btn_lap,
    input  wire btn_reset,
    output wire [15:0] bcd,
    output wire [3:0] dp,
    output wire [3:0] lap_leds
);
    reg running;
    reg [6:0] cs;   // 0..99
    reg [5:0] sec;  // 0..59
    reg [6:0] min;  // 0..99
    reg [19:0] lap0, lap1, lap2, lap3;  // each lap = {min, sec, cs}
    reg [1:0] lap_ptr;
    reg [2:0] lap_count;

    initial begin
        running = 0; cs = 0; sec = 0; min = 0;
        lap0 = 0; lap1 = 0; lap2 = 0; lap3 = 0; lap_ptr = 0; lap_count = 0;
    end

    always @(posedge clk) begin
        if (btn_reset) begin
            running <= 0;  cs <= 0;  sec <= 0;  min <= 0;
            lap0 <= 0; lap1 <= 0; lap2 <= 0; lap3 <= 0;
            lap_ptr <= 0;  lap_count <= 0;
        end 
        else begin
            if (btn_start) running <= ~running;

            if (btn_lap) begin
                case (lap_ptr)
                    2'd0: lap0 <= {min, sec, cs};
                    2'd1: lap1 <= {min, sec, cs};
                    2'd2: lap2 <= {min, sec, cs};
                    default: lap3 <= {min, sec, cs};
                endcase
                lap_ptr <= lap_ptr + 2'd1;
                if (lap_count < 4) lap_count <= lap_count + 3'd1;
            end

            if (running & tick_cs) begin
                if (cs == 99) begin
                        cs <= 0;
                    if (sec == 59) begin
                        sec <= 0;
                        if (min == 99) min <= 0;
                        else min <= min + 7'd1;
                    end 
                    else sec <= sec + 6'd1;
                end 
                else cs <= cs + 7'd1;
            end
        end
    end

    // pick the lap that SW[2:1] points to
    reg [19:0] lap_value;
    always @(*) begin
        case (lap_sel)
            2'd0: lap_value = lap0;
            2'd1: lap_value = lap1;
            2'd2: lap_value = lap2;
            default: lap_value = lap3;
        endcase
    end

    wire [19:0] shown_time = view[1] ? lap_value : {min, sec, cs};
    wire [6:0] s_min = shown_time[19:13];
    wire [5:0] s_sec = shown_time[12:7];
    wire [6:0] s_cs  = shown_time[6:0];

    wire [6:0] left_val  = view[0] ? s_min : {1'b0, s_sec};
    wire [6:0] right_val = view[0] ? {1'b0, s_sec} : s_cs;

    wire [3:0] l_tens, l_ones, r_tens, r_ones;
    two_digit u_left  (.value(left_val),  .tens(l_tens), .ones(l_ones));
    two_digit u_right (.value(right_val), .tens(r_tens), .ones(r_ones));

    assign bcd = {l_tens, l_ones, r_tens, r_ones};

    // SS.CC : steady point | MM:SS : colon blinks only while live and running
    wire colon = view[0] ? ((running & ~view[1]) ? blink_slow : 1'b1) : 1'b1;
    assign dp  = {1'b0, colon, 2'b00};

    // thermometer: 0 laps -> 0000, 1 -> 0001, 2 -> 0011, 3 -> 0111, 4 -> 1111
    assign lap_leds = ~(4'b1111 << lap_count);
endmodule
