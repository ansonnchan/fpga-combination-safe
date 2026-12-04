//   SW[3:0]  user entry
//   SW[9:8]  stand-in for present_state until the FSM exists
//            00 OPEN, 01 LOCKING (savePW), 11 LOCKED, 10 CHECKING (saveAT)
//   KEY[0]   RESETN (synchronous, active low)
// LEDR[4] shows MATCH as a debug aid while testing.

module safe (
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

    localparam int N = 4;  // password length

    logic         clk;
    logic         resetn;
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
    assign entry  = SW[N-1:0];

    // stand-in FSM: same output decoding the real FSM will use
    assign present_state = SW[9:8];
    assign locked        = present_state[1];
    assign savePW        = ~present_state[1] &  present_state[0];
    assign saveAT        =  present_state[1] & ~present_state[0];


    always_ff @(posedge clk) begin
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
