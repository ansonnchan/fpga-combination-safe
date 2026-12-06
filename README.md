# fpga-combination-safe

A hotel-room safe lock in SystemVerilog, controlled by a Moore finite state machine on a Terasic DE10-Lite FPGA. You lock it with any 10-bit code on the switches and open it by entering the same code again. The FSM is built twice: once from hand-derived Karnaugh-map equations (`fsm_gates`) and once as a state-diagram description that Quartus synthesizes (`fsm_synth`). Both are checked with self-checking testbenches.

This is my work for **Lab 5 of CPEN 211 (UBC, 2025W)**. The lab handout isn't included in this repo.

> **Academic integrity:** This repo is a personal portfolio of my own coursework. It's here to show what I built and learned, not as a solution for others. If you're taking CPEN 211, please don't copy this code into your submission. Course materials belong to their authors, so please don't redistribute them.
>
> This repository may be taken down or made private at any time at the request of the UBC Department of Electrical and Computer Engineering (ECE) or the CPEN 211 teaching team.

## Demo

Unlocking the safe on the DE10-Lite: setting the code on SW9–SW0, then pressing KEY1 (ENTER) to go from `LOCHED` to `_OPEn_`:


https://github.com/user-attachments/assets/7efd02dc-4f9b-47f4-a391-a2bb58b77aa9



## What it does

### Using the safe

1. **Reset:** press `KEY[0]`. The safe opens, the password is cleared to all 0s and the stored attempt is set to all 1s. HEX5–HEX0 show `_OPEn_`.
2. **Lock:** set any code on SW9–SW0, then press and release `KEY[1]` (ENTER). The code is saved as the password and the display shows `LOCHED`.
3. **Unlock:** set the same code and press and release ENTER. The display goes back to `_OPEn_`. A wrong code leaves the safe locked; try again as often as you like.

While you set the switches, `LEDR[3:0]` shows the **hint**: how many switches differ from the password. It counts down to 0 as you get closer, which makes the safe easy to crack (on purpose, for testing).

| Output | Shows |
|---|---|
| HEX5–HEX0 | `_OPEn_` or `LOCHED` |
| LEDR9–LEDR8 | FSM state (`present_state`) |
| LEDR4 | MATCH: the stored attempt equals the password (debug aid) |
| LEDR3–LEDR0 | Hint: number of switches that differ from the password (0–10) |

### Datapath

[`src/safe.sv`](src/safe.sv) holds two 10-bit registers, `PASSWORD` and `ATTEMPT`, in one `always_ff` block on the 50 MHz clock. They load from the switches when the FSM raises `savePW` or `saveAT`. One `always_comb` block computes:

- **MATCH:** `ATTEMPT == PASSWORD`
- **Hint:** the number of 1s in `SW XOR PASSWORD`
- **Display:** picks the `_OPEn_` or `LOCHED` segment pattern from the FSM's `locked` output (active low, 8 bits per digit)

`KEY[1]` changes with no relation to the clock, so ENTER passes through a two-flip-flop synchronizer before it reaches the FSM.

### FSM

The FSM has two main states, OPEN and LOCKED, plus a wait state for each. The wait states hold until ENTER is released; without them the FSM would race back and forth between OPEN and LOCKED for as long as the button is held. The state codes form a Gray code, so every transition changes only one bit.

| State | Code | Leaves when | Goes to | `locked` | `savePW` | `saveAT` |
|---|---|---|---|---|---|---|
| OPEN | `00` (reset) | ENTER pressed | LOCKING | 0 | 0 | 0 |
| LOCKING | `01` | ENTER released | LOCKED | 0 | 1 | 0 |
| LOCKED | `11` | ENTER pressed | CHECKING | 1 | 0 | 0 |
| CHECKING | `10` | ENTER released | OPEN if MATCH, else LOCKED | 1 | 0 | 1 |

The full design process (state diagram, state tables, encoding, Karnaugh maps and equations) is in [`docs/fsm-design-process.pdf`](docs/fsm-design-process.pdf).

**`fsm_gates`** implements the sum-of-products equations from that design, with `s1 s0` the present state, `e` = ENTER and `m` = MATCH:

```
ns1    = s0·e' + s1·e + s1·m'
ns0    = s1'·e + s0·e' + s1·e'·m'
locked = s1
savePW = s1'·s0
saveAT = s1·s0'
```

**`fsm_synth`** describes the same machine with an `enum` of state names and `case` statements, and lets Quartus derive the logic. Both modules have identical ports. The `USE_SYNTH` parameter on `safe` picks which one is built (`0` = `fsm_gates`, `1` = `fsm_synth`).

## Simulation

All testbenches are self-checking and print their error count at the end.

- [`src/tb_fsm.sv`](src/tb_fsm.sv) tests the FSM on its own. It reads [`src/fsm.tv`](src/fsm.tv), which starts every path from reset and takes every transition in the state diagram, including reset from each state. [`src/fsm_repeat.tv`](src/fsm_repeat.tv) repeats each line 3 times to check that the outputs don't change while the inputs hold. The `SYNTH` parameter picks `fsm_gates` or `fsm_synth`, so both are checked with the same vectors.
- [`src/tb_safe.sv`](src/tb_safe.sv) tests the whole safe by pressing ENTER the way a person would. It compares LEDR and every display segment against a behavioural model: lock and unlock, wrong codes, a 500-cycle ENTER hold, reset while locked, and 300 random lock/unlock rounds. The `USE_SYNTH` parameter picks the FSM.

In Questa, both FSMs pass every test:

| Test | `fsm_gates` | `fsm_synth` |
|---|---|---|
| `tb_fsm` with `fsm.tv` | 35 tests, 0 errors | 35 tests, 0 errors |
| `tb_fsm` with `fsm_repeat.tv` | 105 tests, 0 errors | 105 tests, 0 errors |
| `tb_safe` (whole safe) | PASS, 1057 checks | PASS, 1057 checks |

The whole safe passing with each FSM:

![Questa transcript: tb_safe passes 1057 checks with fsm_gates and with fsm_synth](assets/questa-transcript.png)

The `tb_fsm` waveform shows `present_state` stepping through 0 → 1 → 3 → 2 (OPEN → LOCKING → LOCKED → CHECKING) as ENTER is pressed and released, with `savePW` high in LOCKING and `saveAT` high in CHECKING:

![Questa waveform of the fsm.tv run](assets/questa-waveforms.png)

## Hardware setup

- **Board:** Terasic DE10-Lite
- **FPGA:** Intel MAX 10, `10M50DAF484C7G` (484-pin FBGA, speed grade 7)
- **Programming:** onboard USB-Blaster over a USB type-B cable

Switches, LEDs and displays use 3.3-V LVTTL; the push buttons are 3.3-V Schmitt trigger inputs:

| Signal | Board | FPGA pin |
|---|---|---|
| Clock (50 MHz) | MAX10_CLK1_50 | P11 |
| Reset (active low) | KEY0 | B8 |
| ENTER (active low) | KEY1 | A7 |
| `SW[9:0]` | SW9–SW0 | F15, B14, A14, A13, B12, A12, C12, D12, C11, C10 |
| `LEDR[9:0]` | LEDR9–LEDR0 | B11, A11, D14, E14, C13, D13, B10, A10, A9, A8 |
| `HEX5`–`HEX0` | 7-segment displays | Terasic standard assignments in [`src/pins.tcl`](src/pins.tcl) |

## Toolchain

- **Quartus Prime Lite 24.1**: synthesis, pin assignment and programming the board
- **Questa (Intel FPGA Starter Edition)**: simulation

### Simulate (Questa)

1. Create a Questa project in `src/` and add `safe.sv`, `tb_fsm.sv` and `tb_safe.sv`. Keep `fsm.tv` and `fsm_repeat.tv` in the same folder.
2. Compile All, then run each testbench from the Transcript pane. Each one stops by itself at the end; type `quit -sim` before starting the next.

| Test | Start it with | Then |
|---|---|---|
| `fsm_gates`, vectors | `vsim -voptargs=+acc work.tb_fsm` | `run -all` |
| `fsm_gates`, repeated vectors | `vsim -voptargs=+acc work.tb_fsm +tv=fsm_repeat.tv` | `run -all` |
| `fsm_synth`, vectors | `vsim -voptargs=+acc -gSYNTH=1 work.tb_fsm` | `run -all` |
| `fsm_synth`, repeated vectors | `vsim -voptargs=+acc -gSYNTH=1 work.tb_fsm +tv=fsm_repeat.tv` | `run -all` |
| Whole safe with `fsm_gates` | `vsim -voptargs=+acc work.tb_safe` | `run -all` |
| Whole safe with `fsm_synth` | `vsim -voptargs=+acc -gUSE_SYNTH=1 work.tb_safe` | `run -all` |

Each `tb_fsm` run should end with `0 errors`, and each `tb_safe` run with `PASS`.

### Build and program (Quartus)

1. Create a new project named `safe` in the repo root for device `10M50DAF484C7G`, add `src/safe.sv`, and set the top-level entity to `safe`.
2. Run **Tools → Tcl Scripts → `src/pins.tcl`** to apply the pin assignments.
3. Start Compilation.
4. Open **Tools → Programmer**, choose **USB-Blaster** under Hardware Setup, and load `output_files/safe.sof`.
5. To build with `fsm_synth` instead of `fsm_gates`, set `USE_SYNTH` to `1` (in `src/safe.sv` or under **Assignments → Settings → Default Parameters**) and compile again.
