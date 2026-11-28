module tick_generator #(
    parameter CYCLES_PER_CS = 1_000_000  // 100 MHz * 10 ms
)(
    input  wire clk,
    output wire tick_cs,
    output wire tick_sec,
    output wire blink_slow,
    output wire blink_fast
);
    reg [19:0] cycle_count = 0;   
    reg [6:0] cs_count = 0;      

    // one pulse when the last cycle of the 10 ms slot is reached
    assign tick_cs = (cycle_count == CYCLES_PER_CS - 1);

    always @(posedge clk) begin
        if (tick_cs) cycle_count <= 0;
        else cycle_count <= cycle_count + 1;
    end

    always @(posedge clk) begin
        if (tick_cs) begin
            if (cs_count == 99) cs_count <= 0;
            else cs_count <= cs_count + 1;
        end
    end

    assign tick_sec   = tick_cs & (cs_count == 99);// 100th centisecond
    assign blink_slow = (cs_count < 50);           // 0.5 s on, 0.5 s off
    assign blink_fast = ((cs_count % 20) < 10);    // 0.1 s on, 0.1 s off
endmodule
