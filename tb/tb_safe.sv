`timescale 1ns/1ps

module tb_safe;

    localparam logic [47:0] OPEN   = 48'hF7_C0_8C_86_AB_F7;
    localparam logic [47:0] LOCKED = 48'hC7_C0_C6_89_86_C0;

    logic       clk = 1'b0;
    logic [1:0] KEY = 2'b11;
    logic [9:0] SW;
    logic [9:0] LEDR;
    logic [7:0] HEX5, HEX4, HEX3, HEX2, HEX1, HEX0;

    safe dut (.MAX10_CLK1_50(clk), .*);

    logic [3:0]  exp_hint;
    logic        exp_match;
    logic [9:0]  exp_ledr;
    logic [47:0] exp_hex;
    int          errors = 0;

    initial begin
        for (int v = 0; v < 1024; v++) begin
            SW = v[9:0];
            #1;

            exp_hint  = 4'($countones(SW[3:0] ^ SW[7:4]));
            exp_match = (SW[3:0] == SW[7:4]);
            exp_ledr  = {SW[9:8], 3'b000, exp_match, exp_hint};
            exp_hex   = SW[9] ? LOCKED : OPEN;

            if (LEDR !== exp_ledr || {HEX5, HEX4, HEX3, HEX2, HEX1, HEX0} !== exp_hex) begin
                errors++;
                if (errors <= 10)
                    $display("FAIL SW=%b  LEDR=%b (exp %b)  HEX=%h (exp %h)",
                             SW, LEDR, exp_ledr, {HEX5, HEX4, HEX3, HEX2, HEX1, HEX0}, exp_hex);
            end
        end

        if (errors == 0) $display("PASS: all 1024 switch settings correct");
        else             $display("FAILED: %0d mismatches", errors);
        $finish;
    end

endmodule
