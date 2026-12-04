//   SW[3:0]  user entry (and stand-in for ATTEMPT)
//   SW[7:4]  stand-in for PASSWORD
//   SW[9:8]  stand-in for present_state  (locked = present_state[1])
// LEDR[4] shows MATCH as a debug aid while testing this step.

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

    logic [N-1:0] entry;          // value currently on the switches
    logic [N-1:0] password;
    logic [N-1:0] attempt;
    logic [1:0]   present_state;
    logic         locked;
    logic         match;
    logic [3:0]   hint;

    assign entry = SW[N-1:0];

    assign password      = SW[7:4];
    assign attempt       = SW[3:0];
    assign present_state = SW[9:8];
    assign locked        = present_state[1];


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
