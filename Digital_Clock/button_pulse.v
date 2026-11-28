module button_pulse #(
    parameter DEBOUNCE_CYCLES = 1_000_000    
)(
    input  wire clk,
    input  wire btn_in,
    output wire pulse
);
    reg sync0 = 0, sync1 = 0;     
    reg stable = 0;               
    reg stable_old = 0;           
    reg [20:0] count = 0;

    always @(posedge clk) begin
        sync0 <= btn_in;
        sync1 <= sync0;

        if (sync1 == stable) begin
            count <= 0;                          
        end 
        else begin
            count <= count + 1;                 
            if (count == DEBOUNCE_CYCLES - 1) begin
                stable <= sync1;                 
                count  <= 0;
            end
        end
        stable_old <= stable;
    end

    assign pulse = stable & ~stable_old;         
endmodule
