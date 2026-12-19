# CMPS301 Phase 2 - Team 19

6-stage pipelined Von-Neumann processor in VHDL (Fetch, Decode, Execute-1, Execute-2, Memory, Write-back)
for Cyclone V 5CSEMA5F31C6, with a 2-bit dynamic branch predictor (bonus).

Team: Yehia Mahmoud Yehia, Yousef Hesham Mohamed, Yassin Mohamed Abdelaaty, Ahmed Hamdy Mahmoud.
Cairo University, Computer Architecture (CMPS 301), Fall 2026.

Quartus Prime 16.1 (static prediction build): 432 ALMs, 619 registers, 131,072 block memory bits, 0 DSP blocks.
ModelSim: every test in `tests/`, static and dynamic builds, matches the reference model (114 runs).

| Folder | Contents |
|---|---|
| `rtl/` | VHDL: `cpu_top` (processor + memory), `processor` (pipeline), `control_unit`, `alu`, `regfile`, `memory`, `forwarding_unit`, `hazard_unit`, `branch_predictor`, `cpu_pkg` |
| `sim/` | one do file per test case (`OneOperand.do`, `TwoOperand.do`, `Memory.do`, `Branch.do`, `BranchPrediction.do`), `sim.do`, `wave.do`, `cpu.tcl`, `regress.do` |
| `asm/` | `assembler.py` |
| `tools/` | `refsim.py` (instruction-level reference model), `regress.py` |
| `tests/` | the TA test cases and our own test programs |
| `quartus/` | project: revision `cpu` (static prediction, ranked) and `cpu_dynamic` (2-bit predictor) |
| `docs/` | report and schematic |

## Run a test case

In ModelSim: `cd` to `sim/`, then `do Branch.do` (or any test's do file).
It assembles `tests/Branch.asm`, compiles, loads the memory, opens the wave and the memory list, and runs until HLT.

At the top of each test do file:

- `IN_VALUES {30 50 100}`: IN.PORT values in hex, one per IN instruction, in order.
- `INTR_AT {40}`: cycles after reset at which INTR.IN is high for one cycle.

`set DYNAMIC true` before `do sim.do` runs the 2-bit predictor build.

For a new program: put it in `tests/`, copy a test do file and change `PROGRAM`.
`python tools/refsim.py tests/prog.asm --in 30,50` prints what R0..R7, SP, flags and OUT.PORT should end as.

## Regression and compile

- `run_sim.bat`: every test, static and dynamic, against the reference model (`build/regress.txt`).
- `run_quartus.bat [cpu | cpu_dynamic]`: full compile; reports in `quartus/output_files`.

## Assembler

Numbers are hex (`0x` optional, `--dec` for decimal), `-` gives a negative word, values are stored as written.
Labels, `.ORG` and data words are supported. `SHL`/`SHR` use `Imm[4:0]`.
