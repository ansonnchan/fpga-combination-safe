`timescale 1ns/1ps

// Self-checking testbench for the FSM, driven by a test-vector file.
// SYNTH = 0 tests fsm_gates (default), -gSYNTH=1 tests fsm_synth.
// Default file is fsm.tv; run the repeated set with +tv=fsm_repeat.tv
// (each line repeated 3x: outputs must not change while inputs hold).
//
// Vector format (binary): resetn_enter_match_state_locked_savePW_saveAT

module tb_fsm #(
    parameter bit SYNTH = 0
);

    logic       clk = 1'b0;
    logic       resetn, enter, match;
    logic [1:0] present_state;
    logic       locked, savePW, saveAT;

    logic [7:0] testvectors [0:9999];
    logic [4:0] expected;
    string      tvfile = "fsm.tv";
    int         vectornum = 0;
    int         errors    = 0;

    generate
        if (SYNTH) begin : g_dut
            fsm_synth dut (.*);
        end else begin : g_dut
            fsm_gates dut (.*);
        end
    endgenerate

    always #10 clk = ~clk;  // 50 MHz

    initial begin
        void'($value$plusargs("tv=%s", tvfile));
        foreach (testvectors[i]) testvectors[i] = 'x;
        $readmemb(tvfile, testvectors);

        while (!$isunknown(testvectors[vectornum])) begin
            // apply inputs away from the clock edge
            @(negedge clk);
            {resetn, enter, match, expected} = testvectors[vectornum];

            // check the state and outputs just after the edge
            @(posedge clk);
            #1;
            if ({present_state, locked, savePW, saveAT} !== expected) begin
                errors++;
                $display("FAIL vector %0d: in resetn=%b enter=%b match=%b  got state=%b l/pw/at=%b%b%b  exp state=%b l/pw/at=%b",
                         vectornum + 1, resetn, enter, match,
                         present_state, locked, savePW, saveAT,
                         expected[4:3], expected[2:0]);
            end
            vectornum++;
        end

        $display("%s on %s: %0d tests completed with %0d errors",
                 tvfile, SYNTH ? "fsm_synth" : "fsm_gates", vectornum, errors);
        $finish;
    end

endmodule
