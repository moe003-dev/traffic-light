`timescale 1ns/1ps

module tb_traffic_light_controller;

   
    localparam integer CLK_FREQ_HZ = 10;     // 10 cycles = 1 "second"
    localparam integer GREEN_SEC   = 10;
    localparam integer YELLOW_SEC  = 3;
    localparam integer CLK_PERIOD  = 10;     // ns

    // Signal vector layout: {a_red,a_yellow,a_green, b_red,b_yellow,b_green}
    localparam [5:0] SIG_S1 = 6'b001_100;    // A green,  B red
    localparam [5:0] SIG_S2 = 6'b010_100;    // A yellow, B red
    localparam [5:0] SIG_S3 = 6'b100_001;    // A red,    B green
    localparam [5:0] SIG_S4 = 6'b100_010;    // A red,    B yellow

    //--------------------------------------------------------------------------
    // DUT connections
    //--------------------------------------------------------------------------
    reg  clk;
    reg  rst;
    wire a_red, a_yellow, a_green;
    wire b_red, b_yellow, b_green;

    traffic_light_controller #(
        .CLK_FREQ_HZ (CLK_FREQ_HZ),
        .GREEN_SEC   (GREEN_SEC),
        .YELLOW_SEC  (YELLOW_SEC)
    ) dut (
        .clk      (clk),
        .rst      (rst),
        .a_red    (a_red),
        .a_yellow (a_yellow),
        .a_green  (a_green),
        .b_red    (b_red),
        .b_yellow (b_yellow),
        .b_green  (b_green)
    );

    wire [5:0] sig = {a_red, a_yellow, a_green, b_red, b_yellow, b_green};

    //--------------------------------------------------------------------------
    // Clock generation
    //--------------------------------------------------------------------------
    initial clk = 1'b0;
    always #(CLK_PERIOD/2) clk = ~clk;

    //--------------------------------------------------------------------------
    // Expected-value helper functions (i = index of state visit, 0,1,2,...)
    //--------------------------------------------------------------------------
    function [5:0] expected_sig;
        input integer i;
        begin
            case (i % 4)
                0       : expected_sig = SIG_S1;
                1       : expected_sig = SIG_S2;
                2       : expected_sig = SIG_S3;
                default : expected_sig = SIG_S4;
            endcase
        end
    endfunction

    function integer expected_len;      // length in clock cycles
        input integer i;
        begin
            if ((i % 2) == 0) expected_len = GREEN_SEC  * CLK_FREQ_HZ;
            else              expected_len = YELLOW_SEC * CLK_FREQ_HZ;
        end
    endfunction

    //--------------------------------------------------------------------------
    // Monitor / checker - samples on the falling clock edge (no races)
    //--------------------------------------------------------------------------
    integer errors;
    integer idx;            // index of the state currently being observed
    integer cycles;         // clock cycles spent in the current state
    reg [5:0] prev;
    reg       checking;

    always @(negedge clk) begin
        if (checking) begin

            // Check 4: never both green
            if (a_green && b_green) begin
                errors = errors + 1;
                $display("[%0d ns] ERROR: both roads GREEN", $time);
            end

            // Check 5: exactly one lamp lit per road
            if ((a_red + a_yellow + a_green) != 1 ||
                (b_red + b_yellow + b_green) != 1) begin
                errors = errors + 1;
                $display("[%0d ns] ERROR: not exactly one lamp per road", $time);
            end

            if (sig === prev) begin
                cycles = cycles + 1;
            end else begin
                // A state change was observed: verify the state just left
                if (cycles != expected_len(idx)) begin
                    errors = errors + 1;
                    $display("[%0d ns] ERROR: state %0d lasted %0d cycles, expected %0d",
                             $time, (idx % 4) + 1, cycles, expected_len(idx));
                end else begin
                    $display("[%0d ns] OK   : state %0d lasted %0d cycles (%0d s)",
                             $time, (idx % 4) + 1, cycles, cycles / CLK_FREQ_HZ);
                end

                // Check 6: green must not jump directly to red
                if ((prev[3] && sig[5]) || (prev[0] && sig[2])) begin
                    errors = errors + 1;
                    $display("[%0d ns] ERROR: green went straight to red", $time);
                end

                // Check 2: next signal pattern must be the next in sequence
                idx = idx + 1;
                if (sig !== expected_sig(idx)) begin
                    errors = errors + 1;
                    $display("[%0d ns] ERROR: wrong sequence, got %b expected %b",
                             $time, sig, expected_sig(idx));
                end
                cycles = 1;
            end
            prev = sig;
        end
    end

    //--------------------------------------------------------------------------
    // Task: (re)start the checker from State 1
    //--------------------------------------------------------------------------
    task start_checker;
        begin
            idx      = 0;
            cycles   = 0;
            prev     = SIG_S1;
            checking = 1'b1;
        end
    endtask

    //--------------------------------------------------------------------------
    // Main stimulus
    //--------------------------------------------------------------------------
    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_traffic_light_controller);

        errors   = 0;
        checking = 1'b0;
        rst      = 1'b1;
        idx      = 0;
        cycles   = 0;
        prev     = SIG_S1;

        //---- Test 1: reset initialises controller to State 1 ----------------
        repeat (3) @(posedge clk);
        #1;
        if (sig !== SIG_S1) begin
            errors = errors + 1;
            $display("ERROR: reset did not select State 1 (sig=%b)", sig);
        end else
            $display("OK   : reset selects State 1 (A green, B red)");

        //---- Test 2: two complete sequences (8 states) ----------------------
        rst = 1'b0;
        start_checker;
        wait (idx == 8);               // 8 states verified = 2 full loops
        if (sig !== SIG_S1) begin      // Test 3: back in State 1
            errors = errors + 1;
            $display("ERROR: controller did not return to State 1");
        end else
            $display("OK   : controller returned to State 1 after State 4");

        //---- Test 4: reset in the middle of State 3 -------------------------
        wait (idx == 10);              // now inside State 3 (B green)
        repeat (5) @(negedge clk);
        checking = 1'b0;
        @(posedge clk); #1 rst = 1'b1;
        @(posedge clk); #1;
        if (sig !== SIG_S1) begin
            errors = errors + 1;
            $display("ERROR: mid-sequence reset did not return to State 1");
        end else
            $display("OK   : mid-sequence reset returned to State 1");

        @(posedge clk); #1 rst = 1'b0;
        start_checker;
        wait (idx == 4);               // one full sequence after the reset

        //---- Summary --------------------------------------------------------
        #(CLK_PERIOD);
        if (errors == 0)
            $display("\n*** SIMULATION PASSED: 0 errors ***");
        else
            $display("\n*** SIMULATION FAILED: %0d errors ***", errors);
        $finish;
    end

    //---- Watchdog: stop the simulation if something hangs -------------------
    initial begin
        #(CLK_PERIOD * 5000);
        $display("ERROR: simulation timeout");
        $finish;
    end

endmodule
