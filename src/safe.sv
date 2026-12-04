//   SW[9:0]  user entry (10-bit password / attempt)
//   KEY[0]   RESETN (synchronous, active low)
//   KEY[1]   ENTER (active low on the board)
//   LEDR[9:8] present_state: 00 OPEN, 01 LOCKING, 11 LOCKED, 10 CHECKING
//   LEDR[3:0] HINT
// LEDR[4] shows MATCH as a debug aid.
//
// USE_SYNTH picks the FSM: 0 = fsm_gates (hand-derived), 1 = fsm_synth.

module safe #(
    parameter bit USE_SYNTH = 0
) (
    input  logic       MAX10_CLK1_50,
    input  logic [1:0] KEY,
    input  logic [9:0] SW,
    output logic [9:0] LEDR,
    output logic [7:0] HEX5,
    output logic [7:0] HEX4,
    output logic [7:0] HEX3,
    output logic [7:0] HEX2,
    output logic [7:0] HEX1,
    output logic [7:0] HEX0
);

    localparam logic [47:0] OPEN   = 48'hF7_C0_8C_86_AB_F7;  // _OPEn_
    localparam logic [47:0] LOCKED = 48'hC7_C0_C6_89_86_C0;  // LOCHED

    localparam int N = 10;  // password length

    logic         clk;
    logic         resetn;
    logic [1:0]   enter_sync;     // 2-flop synchronizer for the ENTER button
    logic         enter;
    logic [N-1:0] entry;          // value currently on the switches
    logic [N-1:0] password;
    logic [N-1:0] attempt;
    logic [1:0]   present_state;
    logic         locked;
    logic         savePW;
    logic         saveAT;
    logic         match;
    logic [3:0]   hint;

    assign clk    = MAX10_CLK1_50;
    assign resetn = KEY[0];
    assign enter  = enter_sync[1];
    assign entry  = SW[N-1:0];

    generate
        if (USE_SYNTH) begin : g_fsm
            fsm_synth fsm (.clk, .resetn, .enter, .match,
                           .present_state, .locked, .savePW, .saveAT);
        end else begin : g_fsm
            fsm_gates fsm (.clk, .resetn, .enter, .match,
                           .present_state, .locked, .savePW, .saveAT);
        end
    endgenerate


    always_ff @(posedge clk) begin
        enter_sync <= {enter_sync[0], ~KEY[1]};  // KEY is 0 when pressed

        if (~resetn) begin
            password <= '0;
            attempt  <= '1;
        end else begin
            if (savePW) password <= entry;
            if (saveAT) attempt  <= entry;
        end
    end


    always_comb begin
        match = (attempt == password);

        hint = '0;
        for (int i = 0; i < N; i++)
            hint = hint + 4'(entry[i] ^ password[i]);

        {HEX5, HEX4, HEX3, HEX2, HEX1, HEX0} = locked ? LOCKED : OPEN;

        LEDR      = '0;
        LEDR[9:8] = present_state;
        LEDR[4]   = match;  // debug
        LEDR[3:0] = hint;
    end

endmodule


// Moore FSM built from the hand-derived sum-of-products equations.
// State encoding (s1 s0): OPEN 00, LOCKING 01, LOCKED 11, CHECKING 10
//
//   ns1    = s0·e' + s1·e + s1·m'
//   ns0    = s1'·e + s0·e' + s1·e'·m'
//   locked = s1
//   savePW = s1'·s0
//   saveAT = s1·s0'

module fsm_gates (
    input  logic       clk,
    input  logic       resetn,
    input  logic       enter,
    input  logic       match,
    output logic [1:0] present_state,
    output logic       locked,
    output logic       savePW,
    output logic       saveAT
);

    logic [1:0] next_state;
    logic       s1, s0;

    assign {s1, s0} = present_state;

    always_comb begin  // outputs: present state bits only (Moore)
        locked = s1;
        savePW = ~s1 & s0;
        saveAT = s1 & ~s0;
    end

    always_comb begin  // next state
        next_state[1] = (s0 & ~enter) | (s1 & enter) | (s1 & ~match);
        next_state[0] = (~s1 & enter) | (s0 & ~enter) | (s1 & ~enter & ~match);
    end

    always_ff @(posedge clk) begin
        if (~resetn)
            present_state <= 2'b00;
        else
            present_state <= next_state;
    end

endmodule


// The same Moore FSM, described by its state diagram and left for Quartus
// to synthesize. Same ports and state encoding as fsm_gates.

module fsm_synth (
    input  logic       clk,
    input  logic       resetn,
    input  logic       enter,
    input  logic       match,
    output logic [1:0] present_state,
    output logic       locked,
    output logic       savePW,
    output logic       saveAT
);

    enum int unsigned {
        S_OPEN     = 0,
        S_LOCKING  = 1,
        S_CHECKING = 2,
        S_LOCKED   = 3
    } state, next_state;

    assign present_state = 2'(state);

    always_comb begin  // outputs: present state only (Moore)
        case (state)
            S_OPEN:     {locked, savePW, saveAT} = 3'b000;
            S_LOCKING:  {locked, savePW, saveAT} = 3'b010;
            S_LOCKED:   {locked, savePW, saveAT} = 3'b100;
            S_CHECKING: {locked, savePW, saveAT} = 3'b101;
            default:    {locked, savePW, saveAT} = 3'b000;
        endcase
    end

    always_comb begin  // next state
        next_state = state;
        case (state)
            S_OPEN:     if (enter)  next_state = S_LOCKING;
            S_LOCKING:  if (!enter) next_state = S_LOCKED;
            S_LOCKED:   if (enter)  next_state = S_CHECKING;
            S_CHECKING: if (!enter) next_state = match ? S_OPEN : S_LOCKED;
            default:                next_state = S_OPEN;
        endcase
    end

    always_ff @(posedge clk) begin
        if (~resetn)
            state <= S_OPEN;
        else
            state <= next_state;
    end

endmodule
