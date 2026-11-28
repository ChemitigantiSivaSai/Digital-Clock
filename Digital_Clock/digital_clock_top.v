module digital_clock_top #(
    parameter CYCLES_PER_CS = 1_000_000,   // testbench overrides these
    parameter DEBOUNCE_CYCLES = 1_000_000
)(
    input  wire clk,
    input  wire [15:0] sw,
    input  wire btnC, btnU, btnD, btnL, btnR,
    output wire [6:0] seg,
    output wire dp,
    output wire [3:0] an,
    output wire [15:0] led,
    output wire buzzer
);
    // switch names
    wire [1:0] mode = sw[15:14];
    wire [1:0] view = sw[13:12];
    wire fmt12 = sw[11];
    wire [1:0] bright = sw[10:9];
    wire chime_en = sw[5];
    wire armed = sw[4];
    wire [2:0] field = sw[3:1];
    wire set_sw = sw[0];

    wire mode_clock = (mode == 2'b00);
    wire mode_alarm = (mode == 2'b01);
    wire mode_stop  = (mode == 2'b10);
    wire mode_timer = (mode == 2'b11);

    // slow ticks
    wire tick_cs, tick_sec, blink_slow, blink_fast;
    tick_generator #(.CYCLES_PER_CS(CYCLES_PER_CS)) u_tick (
        .clk(clk), .tick_cs(tick_cs), .tick_sec(tick_sec),
        .blink_slow(blink_slow), .blink_fast(blink_fast));

    // clean buttons
    wire p_c, p_u, p_d, p_l, p_r;
    button_pulse #(.DEBOUNCE_CYCLES(DEBOUNCE_CYCLES)) b_c (.clk(clk), .btn_in(btnC), .pulse(p_c));
    button_pulse #(.DEBOUNCE_CYCLES(DEBOUNCE_CYCLES)) b_u (.clk(clk), .btn_in(btnU), .pulse(p_u));
    button_pulse #(.DEBOUNCE_CYCLES(DEBOUNCE_CYCLES)) b_d (.clk(clk), .btn_in(btnD), .pulse(p_d));
    button_pulse #(.DEBOUNCE_CYCLES(DEBOUNCE_CYCLES)) b_l (.clk(clk), .btn_in(btnL), .pulse(p_l));
    button_pulse #(.DEBOUNCE_CYCLES(DEBOUNCE_CYCLES)) b_r (.clk(clk), .btn_in(btnR), .pulse(p_r));

    // while the alarm rings, BTNC (stop) and BTNL (snooze) belong to the alarm
    wire alarm_ring;
    wire c_free = p_c & ~alarm_ring;
    wire l_free = p_l & ~alarm_ring;

    // MODE 00 : clock
    wire [4:0]  hour, day;
    wire [5:0]  minute, second;
    wire [3:0]  month;
    wire [13:0] year;
    wire [15:0] bcd_clk;
    wire [3:0]  dp_clk;
    clock_mode u_clock (
        .clk(clk), .tick_sec(tick_sec), .blink_slow(blink_slow),
        .set_en(set_sw & mode_clock), .view(view), .field(field), .fmt12(fmt12),
        .btn_up(p_u & mode_clock), .btn_down(p_d & mode_clock),
        .hour(hour), .minute(minute), .second(second),
        .day(day), .month(month), .year(year), .bcd(bcd_clk), .dp(dp_clk));

    // MODE 01 : alarm 
    wire [15:0] bcd_alm;
    wire [3:0]  dp_alm;
    alarm_mode u_alarm (
        .clk(clk), .blink_slow(blink_slow),
        .set_en(set_sw & mode_alarm), .armed(armed), .view(view), .field(field),
        .cur_hour(hour), .cur_min(minute),
        .btn_up(p_u & mode_alarm), .btn_down(p_d & mode_alarm),
        .btn_stop(p_c), .btn_snooze(p_l),
        .ring(alarm_ring), .bcd(bcd_alm), .dp(dp_alm));

    // MODE 10 : stopwatch 
    wire [15:0] bcd_sw;
    wire [3:0]  dp_sw, lap_leds;
    stopwatch_mode u_stopwatch (
        .clk(clk), .tick_cs(tick_cs), .blink_slow(blink_slow),
        .view(view), .lap_sel(field[1:0]),
        .btn_start(c_free & mode_stop), .btn_lap(l_free & mode_stop), .btn_reset(p_r & mode_stop),
        .bcd(bcd_sw), .dp(dp_sw), .lap_leds(lap_leds));

    // MODE 11 : timer
    wire [15:0] bcd_tmr, timer_bar;
    wire [3:0]  dp_tmr;
    wire        timer_done;
    timer_mode u_timer (
        .clk(clk), .tick_sec(tick_sec), .blink_slow(blink_slow),
        .set_en(set_sw & mode_timer), .view(view), .field(field),
        .btn_up(p_u & mode_timer), .btn_down(p_d & mode_timer),
        .btn_start(c_free & mode_timer), .btn_restore(l_free & mode_timer),
        .btn_clear(p_r & mode_timer),
        .bcd(bcd_tmr), .dp(dp_tmr), .done(timer_done), .bar(timer_bar));

    // display multiplexer (conditional operator) 
    wire [15:0] bcd_sel = (mode == 2'b00) ? bcd_clk : (mode == 2'b01) ? bcd_alm : (mode == 2'b10) ? bcd_sw  : bcd_tmr;
    wire [3:0]  dp_sel  = (mode == 2'b00) ? dp_clk : (mode == 2'b01) ? dp_alm : (mode == 2'b10) ? dp_sw  : dp_tmr;

    // digits blink slowly while a value is being edited
    wire editing = set_sw & ~mode_stop;
    wire blank   = editing & ~blink_slow;

    display_driver u_display (
        .clk(clk), .bcd(bcd_sel), .dp_in(dp_sel), .blank(blank), .brightness(bright),
        .seg(seg), .dp(dp), .an(an));

    // alerts: LEDs + buzzer
    wire chime = chime_en & (minute == 0) & (second < 2);     
    wire alert = alarm_ring | timer_done | chime;

    reg [16:0] tone_cnt = 0;
    always @(posedge clk) tone_cnt <= tone_cnt + 1;           
    assign buzzer = alert & blink_fast & tone_cnt[16];

    wire [15:0] led_idle = timer_bar | {mode, 14'b0} | (mode_stop ? {12'b0, lap_leds} : 16'b0);
    assign led = alert ? (blink_fast ? 16'hFFFF : 16'h0000) : led_idle;
endmodule
