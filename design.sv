`timescale 1ns/1ps

module traffic_light_controller #(
    parameter integer CLK_FREQ_HZ = 50_000_000,  // 50 MHz board clock
    parameter integer GREEN_SEC   = 10,
    parameter integer YELLOW_SEC  = 3
)(
    input  wire clk,        // system clock
    input  wire rst,        // synchronous reset, active high

    output reg  a_red,      // Road A signals
    output reg  a_yellow,
    output reg  a_green,

    output reg  b_red,      // Road B signals
    output reg  b_yellow,
    output reg  b_green
);

    //--------------------------------------------------------------------------
    // State encoding
    //--------------------------------------------------------------------------
    localparam [1:0] S_A_GREEN  = 2'd0,   // State 1 in the specification
                     S_A_YELLOW = 2'd1,   // State 2
                     S_B_GREEN  = 2'd2,   // State 3
                     S_B_YELLOW = 2'd3;   // State 4

    //--------------------------------------------------------------------------
    // Duration of each state expressed in clock cycles
    //--------------------------------------------------------------------------
    localparam integer GREEN_CYCLES  = GREEN_SEC  * CLK_FREQ_HZ;
    localparam integer YELLOW_CYCLES = YELLOW_SEC * CLK_FREQ_HZ;

    //--------------------------------------------------------------------------
    // Internal registers / wires
    //--------------------------------------------------------------------------
    reg  [1:0]  state, next_state;   // present / next state
    reg  [31:0] count;               // clock-cycle counter
    reg  [31:0] last_count;          // final count value for the current state
    wire        timer_done;          // high on the last cycle of a state

    //--------------------------------------------------------------------------
    // Timing: how many cycles does the current state last?
    //--------------------------------------------------------------------------
    always @(*) begin
        case (state)
            S_A_GREEN,
            S_B_GREEN : last_count = GREEN_CYCLES  - 1;
            default   : last_count = YELLOW_CYCLES - 1;
        endcase
    end

    assign timer_done = (count == last_count);

    //--------------------------------------------------------------------------
    // Process 1: state register and counter (sequential)
    //--------------------------------------------------------------------------
    always @(posedge clk) begin
        if (rst) begin
            state <= S_A_GREEN;
            count <= 32'd0;
        end else begin
            state <= next_state;
            if (timer_done)
                count <= 32'd0;          // restart timer for the next state
            else
                count <= count + 32'd1;
        end
    end

    //--------------------------------------------------------------------------
    // Process 2: next-state logic (combinational)
    //--------------------------------------------------------------------------
    always @(*) begin
        next_state = state;              // default: stay in current state
        if (timer_done) begin
            case (state)
                S_A_GREEN  : next_state = S_A_YELLOW;
                S_A_YELLOW : next_state = S_B_GREEN;
                S_B_GREEN  : next_state = S_B_YELLOW;
                S_B_YELLOW : next_state = S_A_GREEN;
                default    : next_state = S_A_GREEN;
            endcase
        end
    end

    //--------------------------------------------------------------------------
    // Process 3: output logic (combinational, Moore - depends on state only)
    //--------------------------------------------------------------------------
    always @(*) begin
        // Safe default: everything red, no green, no yellow
        a_red = 1'b1; a_yellow = 1'b0; a_green = 1'b0;
        b_red = 1'b1; b_yellow = 1'b0; b_green = 1'b0;

        case (state)
            S_A_GREEN  : begin a_red = 1'b0; a_green  = 1'b1; end  // A green, B red
            S_A_YELLOW : begin a_red = 1'b0; a_yellow = 1'b1; end  // A yellow, B red
            S_B_GREEN  : begin b_red = 1'b0; b_green  = 1'b1; end  // A red, B green
            S_B_YELLOW : begin b_red = 1'b0; b_yellow = 1'b1; end  // A red, B yellow
            default    : ;                                         // all red
        endcase
    end

endmodule
