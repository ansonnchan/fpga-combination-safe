`timescale 1ns/1ps

// Self-checking test for the whole safe (registers + FSM).
// USE_SYNTH = 0 uses fsm_gates (default), -gUSE_SYNTH=1 uses fsm_synth.
// Drives KEY/SW the way a user would and compares HEX/LEDR against a
// behavioural model of the safe: PASSWORD, ATTEMPT and open/locked.

module tb_safe #(
    parameter bit USE_SYNTH = 0
);

    localparam logic [47:0] OPEN   = 48'hF7_C0_8C_86_AB_F7;
    localparam logic [47:0] LOCKED = 48'hC7_C0_C6_89_86_C0;

    localparam logic [1:0] S_OPEN     = 2'b00;
    localparam logic [1:0] S_LOCKING  = 2'b01;
    localparam logic [1:0] S_LOCKED   = 2'b11;
    localparam logic [1:0] S_CHECKING = 2'b10;

    logic       clk = 1'b0;
    logic [1:0] KEY = 2'b11;  // buttons released
    logic [9:0] SW  = '0;
    logic [9:0] LEDR;
    logic [7:0] HEX5, HEX4, HEX3, HEX2, HEX1, HEX0;

    safe #(.USE_SYNTH(USE_SYNTH)) dut (.MAX10_CLK1_50(clk), .*);

    always #10 clk = ~clk;  // 50 MHz

    // behavioural model
    logic [9:0] model_pw, model_at;
    logic       model_locked;
    int         errors = 0;
    int         checks = 0;

    task automatic check(input string what, input logic [1:0] exp_state);
        logic [9:0]  exp_ledr;
        logic [47:0] exp_hex;
        logic [47:0] got_hex;

        exp_ledr = {exp_state, 3'b000, model_at == model_pw,
                    4'($countones(SW ^ model_pw))};
        exp_hex  = exp_state[1] ? LOCKED : OPEN;
        got_hex  = {HEX5, HEX4, HEX3, HEX2, HEX1, HEX0};
        checks++;

        if (LEDR !== exp_ledr || got_hex !== exp_hex) begin
            errors++;
            if (errors <= 10)
                $display("FAIL [%s] t=%0t SW=%b  LEDR=%b (exp %b)  HEX=%h (exp %h)",
                         what, $time, SW, LEDR, exp_ledr, got_hex, exp_hex);
        end
    endtask

    task automatic idle_state_check(input string what);
        check(what, model_locked ? S_LOCKED : S_OPEN);
    endtask

    task automatic reset_safe();
        @(negedge clk) KEY[0] = 1'b0;
        repeat (2) @(negedge clk);
        KEY[0] = 1'b1;
        @(negedge clk);
        model_pw     = '0;
        model_at     = '1;
        model_locked = 1'b0;
        idle_state_check("after reset");
    endtask

    // Set the switches, press ENTER for hold_cycles, release, let it settle.
    // hold_cycles >= 4: 2 clocks through the synchronizer, 1 for the FSM to
    // reach its wait state, 1 for the register save.
    task automatic press_enter(input logic [9:0] value, input int hold_cycles);
        @(negedge clk) SW = value;
        KEY[1] = 1'b0;
        repeat (hold_cycles) @(negedge clk);

        // while held, the FSM must sit in its wait state
        if (!model_locked) begin
            model_pw = value;
            check("holding ENTER while open", S_LOCKING);
        end else begin
            model_at = value;
            check("holding ENTER while locked", S_CHECKING);
        end

        KEY[1] = 1'b1;
        repeat (4) @(negedge clk);

        if (!model_locked)              model_locked = 1'b1;
        else if (model_at == model_pw)  model_locked = 1'b0;
        idle_state_check("after ENTER released");

        // no change while nothing happens
        repeat (20) @(negedge clk);
        idle_state_check("idle");
    endtask

    // Move the switches without pressing ENTER: only HINT may change
    task automatic wiggle(input logic [9:0] value);
        @(negedge clk) SW = value;
        repeat (2) @(negedge clk);
        idle_state_check("switches moved");
    endtask

    initial begin
        reset_safe();

        // HINT against PASSWORD = 0 after reset
        for (int v = 0; v < 1024; v += 37) wiggle(v[9:0]);

        // lock, check HINT, wrong attempt, right attempt
        press_enter(10'h2A5, 4);
        for (int v = 0; v < 1024; v += 41) wiggle(v[9:0]);
        press_enter(10'h2A4, 4);    // one bit off: stays locked
        press_enter(10'h000, 4);    // stays locked
        press_enter(10'h2A5, 4);    // opens

        // a long ENTER hold must not bounce between states
        press_enter(10'h155, 500);  // lock
        press_enter(10'h155, 500);  // open

        // reset while locked
        press_enter(10'h3FF, 4);
        reset_safe();
        press_enter(10'h3FF, 4);    // OPEN again: this locks with a new password
        press_enter(10'h3FF, 4);    // and this opens it

        // random use, roughly half the attempts correct
        for (int i = 0; i < 300; i++) begin
            logic [9:0] v;
            if (model_locked && $urandom_range(1)) v = model_pw;
            else                                   v = 10'($urandom);
            press_enter(v, $urandom_range(4, 12));
            if ($urandom_range(3) == 0) wiggle(10'($urandom));
        end

        if (errors == 0) $display("PASS (%s): %0d checks", USE_SYNTH ? "fsm_synth" : "fsm_gates", checks);
        else             $display("FAILED (%s): %0d of %0d checks", USE_SYNTH ? "fsm_synth" : "fsm_gates", errors, checks);
        $finish;
    end

endmodule
