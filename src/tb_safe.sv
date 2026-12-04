`timescale 1ns/1ps

// Self-checking test for safe.sv (steps 2-3: combinational logic + registers).
// SW[9:8] drives the stand-in present_state, SW[3:0] is the user entry.
// The testbench keeps its own model of PASSWORD/ATTEMPT and checks LEDR/HEX
// after every clock edge.

module tb_safe;

    localparam logic [47:0] OPEN   = 48'hF7_C0_8C_86_AB_F7;
    localparam logic [47:0] LOCKED = 48'hC7_C0_C6_89_86_C0;

    localparam logic [1:0] S_OPEN     = 2'b00;
    localparam logic [1:0] S_LOCKING  = 2'b01;  // savePW
    localparam logic [1:0] S_LOCKED   = 2'b11;
    localparam logic [1:0] S_CHECKING = 2'b10;  // saveAT

    logic       clk = 1'b0;
    logic [1:0] KEY = 2'b11;
    logic [9:0] SW  = '0;
    logic [9:0] LEDR;
    logic [7:0] HEX5, HEX4, HEX3, HEX2, HEX1, HEX0;

    safe dut (.MAX10_CLK1_50(clk), .*);

    always #10 clk = ~clk;  // 50 MHz

    logic [3:0] model_pw, model_at;  // expected register contents
    int         errors = 0;
    int         checks = 0;

    // Change inputs away from the active clock edge
    task automatic drive(input logic resetn, input logic [1:0] st, input logic [3:0] e);
        @(negedge clk);
        KEY[0] = resetn;
        SW     = {st, 4'b0000, e};
    endtask

    // Clock once, update the model the way the registers should, then check outputs
    task automatic step(input string what);
        logic [9:0]  exp_ledr;
        logic [47:0] exp_hex;
        logic [47:0] got_hex;

        @(posedge clk);
        if (!KEY[0]) begin
            model_pw = '0;
            model_at = '1;
        end else begin
            if (SW[9:8] == S_LOCKING)  model_pw = SW[3:0];
            if (SW[9:8] == S_CHECKING) model_at = SW[3:0];
        end
        #1;

        exp_ledr = {SW[9:8], 3'b000, model_at == model_pw,
                    4'($countones(SW[3:0] ^ model_pw))};
        exp_hex  = SW[9] ? LOCKED : OPEN;
        got_hex  = {HEX5, HEX4, HEX3, HEX2, HEX1, HEX0};
        checks++;

        if (LEDR !== exp_ledr || got_hex !== exp_hex) begin
            errors++;
            if (errors <= 10)
                $display("FAIL [%s] SW=%b KEY0=%b  LEDR=%b (exp %b)  HEX=%h (exp %h)",
                         what, SW, KEY[0], LEDR, exp_ledr, got_hex, exp_hex);
        end
    endtask

    initial begin
        // Reset: PASSWORD = 0, ATTEMPT = all 1s
        drive(1'b0, S_OPEN, 4'h0);
        step("reset");

        // OPEN and LOCKED must hold both registers for every entry
        for (int e = 0; e < 16; e++) begin
            drive(1'b1, S_OPEN, e[3:0]);   step("hold in OPEN");
            drive(1'b1, S_LOCKED, e[3:0]); step("hold in LOCKED");
        end

        // Every password x every attempt
        for (int p = 0; p < 16; p++) begin
            drive(1'b1, S_LOCKING, p[3:0]);  step("savePW");
            drive(1'b1, S_LOCKING, p[3:0]);  step("savePW held");
            drive(1'b1, S_OPEN, ~p[3:0]);    step("PW holds after save");

            for (int a = 0; a < 16; a++) begin
                drive(1'b1, S_CHECKING, a[3:0]);       step("saveAT");
                drive(1'b1, S_LOCKED, a[3:0] ^ 4'h5);  step("AT holds after save");
                for (int e = 0; e < 16; e++) begin
                    drive(1'b1, S_LOCKED, e[3:0]);     step("hint sweep");
                end
            end
        end

        // Reset wins over a save in the same cycle
        drive(1'b1, S_LOCKING, 4'hA);  step("savePW before reset");
        drive(1'b1, S_CHECKING, 4'hA); step("saveAT before reset (match)");
        drive(1'b0, S_LOCKING, 4'h3);  step("reset during savePW");
        drive(1'b0, S_CHECKING, 4'h3); step("reset during saveAT");
        drive(1'b1, S_OPEN, 4'h0);     step("after reset");

        if (errors == 0) $display("PASS: %0d checks", checks);
        else             $display("FAILED: %0d of %0d checks", errors, checks);
        $finish;
    end

endmodule
