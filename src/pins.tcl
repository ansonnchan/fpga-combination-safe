# Pin assignments for safe on the Terasic DE10-Lite (10M50DAF484C7G).
# Run in Quartus: Tools -> Tcl Scripts -> src/pins.tcl

# MAX10_CLK1_50 is the 50 MHz board clock
# KEY[0] is RESETN, KEY[1] is ENTER (both active low)
# SW[9:0] is the user-entered value
# LEDR[9:8] shows present_state, LEDR[3:0] shows HINT
# HEX5..HEX0 show _OPEn_ / LOCHED (active low, bit 7 = decimal point)

set pins {
  MAX10_CLK1_50 PIN_P11

  KEY[0]  PIN_B8
  KEY[1]  PIN_A7

  SW[0]   PIN_C10
  SW[1]   PIN_C11
  SW[2]   PIN_D12
  SW[3]   PIN_C12
  SW[4]   PIN_A12
  SW[5]   PIN_B12
  SW[6]   PIN_A13
  SW[7]   PIN_A14
  SW[8]   PIN_B14
  SW[9]   PIN_F15

  LEDR[0] PIN_A8
  LEDR[1] PIN_A9
  LEDR[2] PIN_A10
  LEDR[3] PIN_B10
  LEDR[4] PIN_D13
  LEDR[5] PIN_C13
  LEDR[6] PIN_E14
  LEDR[7] PIN_D14
  LEDR[8] PIN_A11
  LEDR[9] PIN_B11

  HEX0[0] PIN_C14
  HEX0[1] PIN_E15
  HEX0[2] PIN_C15
  HEX0[3] PIN_C16
  HEX0[4] PIN_E16
  HEX0[5] PIN_D17
  HEX0[6] PIN_C17
  HEX0[7] PIN_D15

  HEX1[0] PIN_C18
  HEX1[1] PIN_D18
  HEX1[2] PIN_E18
  HEX1[3] PIN_B16
  HEX1[4] PIN_A17
  HEX1[5] PIN_A18
  HEX1[6] PIN_B17
  HEX1[7] PIN_A16

  HEX2[0] PIN_B20
  HEX2[1] PIN_A20
  HEX2[2] PIN_B19
  HEX2[3] PIN_A21
  HEX2[4] PIN_B21
  HEX2[5] PIN_C22
  HEX2[6] PIN_B22
  HEX2[7] PIN_A19

  HEX3[0] PIN_F21
  HEX3[1] PIN_E22
  HEX3[2] PIN_E21
  HEX3[3] PIN_C19
  HEX3[4] PIN_C20
  HEX3[5] PIN_D19
  HEX3[6] PIN_E17
  HEX3[7] PIN_D22

  HEX4[0] PIN_F18
  HEX4[1] PIN_E20
  HEX4[2] PIN_E19
  HEX4[3] PIN_J18
  HEX4[4] PIN_H19
  HEX4[5] PIN_F19
  HEX4[6] PIN_F20
  HEX4[7] PIN_F17

  HEX5[0] PIN_J20
  HEX5[1] PIN_K20
  HEX5[2] PIN_L18
  HEX5[3] PIN_N18
  HEX5[4] PIN_M20
  HEX5[5] PIN_N19
  HEX5[6] PIN_N20
  HEX5[7] PIN_L19
}

foreach {signal pin} $pins {
  set_location_assignment $pin -to $signal
  set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to $signal
}

export_assignments
