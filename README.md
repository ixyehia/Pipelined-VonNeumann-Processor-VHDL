# Pipelined Von-Neumann Processor (VHDL)

![VHDL](https://img.shields.io/badge/language-VHDL-blue)
![FPGA](https://img.shields.io/badge/FPGA-Cyclone%20V%205CSEMA5F31C6-0071C5)
![Quartus](https://img.shields.io/badge/Quartus%20Prime-16.1-lightgrey)
![Tests](https://img.shields.io/badge/regression-114%2F114%20passing-brightgreen)

A 6-stage pipelined, 32-bit processor with a single shared memory (Von-Neumann), written in VHDL for the
Cyclone V FPGA. It handles data, control and structural hazards in hardware, supports software and hardware
interrupts, and has an optional 2-bit dynamic branch predictor.

Built for **CMPS 301 - Computer Architecture**, Cairo University, Fall 2026 (Phase 2: implementation), by Team 19.

![Processor schematic](docs/schematic.png)

*Full datapath and control. The editable source is [`docs/CMPS301_Phase2_Processor.drawio`](docs/CMPS301_Phase2_Processor.drawio).
The design report [`docs/phase2_t19.docx`](docs/phase2_t19.docx) is the one we submitted, for the bit-serial
shifter; everything else in it matches this code.*

---

## Contents

- [Highlights](#highlights)
- [Results](#results)
- [Pipeline](#pipeline)
- [Instruction set](#instruction-set)
- [Hazards](#hazards)
- [Branch prediction](#branch-prediction)
- [Interrupts and reset](#interrupts-and-reset)
- [Running it](#running-it)
- [Test programs](#test-programs)
- [Repository layout](#repository-layout)
- [Team](#team)

---

## Highlights

- **Six stages:** Fetch, Decode, Execute-1, Execute-2, Memory, Write-back.
- **One memory, one port:** 4096 × 32 synchronous M10K block shared by instructions and data. A data access in
  Execute-2 takes the port and Fetch waits one cycle.
- **Register file in flip-flops:** R0–R7, two read ports, read at the start of Execute-1. Write-back writes it on
  the falling edge, so Execute-1 sees the new value in the same cycle and Write-back needs no forwarding.
- **Full forwarding** from Execute-2 and Memory for both operands, and a one-cycle stall for load-use.
- **Small ALU with a barrel shifter:** one 32-bit adder does ADD, SUB, CMP, INC, IADD, AND, NOT and the moves. One
  left barrel shifter in Execute-1 feeds the adder's X input, so SHL and SHR take a single cycle for any amount
  (SHR reverses the bits on the way in and out, and the carry of SHL is the shifter's bit 32).
- **Compact control:** ID/EX1 carries only the opcode and a phase bit. Execute-1 decodes them again, which takes
  6 bits instead of 26.
- **Branches:** JMP and CALL are redirected in Decode. JZ, JN and JC are predicted not taken (static) or by a
  16-entry 2-bit table (bonus), and are resolved in Execute-2.
- **Interrupts:** an edge-triggered hardware interrupt and `INT 0/1`. Flags and the return address are saved on
  the stack, and `RTI` restores both.

## Results

Cyclone V 5CSEMA5F31C6, default settings, static-prediction build:

| Version | Shifts | Quartus | ALMs | Registers | Block memory bits | DSP blocks |
|---|---|:---:|:---:|:---:|:---:|:---:|
| `main` (this code) | barrel shifter, 1 cycle | 20.1 Lite | **522** | 615 | 131,072 | 0 |
| tag [`submitted`](../../tree/submitted) | 1 bit per cycle | 16.1 Lite | **432** | 619 | 131,072 | 0 |

The project was ranked by ALMs, so the version we submitted shifted one bit per cycle. The barrel shifter costs about
90 ALMs (434 → 522 on Quartus 20.1) and makes every shift a single cycle; the rest of the design is the same.

<img src="docs/flow_summary.png" alt="Quartus flow summary of the submitted version" width="480">

*Quartus 16.1 flow summary of the submitted version.*

ModelSim regression: every program in `tests/`, in the static and the dynamic build, with hardware interrupts at
many different cycles. All **114 runs** match the instruction-level reference model, including the full
`OUT.PORT` sequence.

## Pipeline

| Stage | What happens |
|---|---|
| **Fetch** | Next-PC priority: mispredict (correct PC) > boot / return / predicted jump (`mem_q`) > `PC + 1`. The instruction comes out of the synchronous memory one cycle later. |
| **Decode** | Opcode decode, hazard detection, µop split (SWAP, INT), immediate and stack-word building, branch prediction, interrupt injection. |
| **Execute-1** | Register file read (two ports) and forwarding, barrel shifter and ALU, flags (CCR) and `OUT.PORT` written at the end of the stage. |
| **Execute-2** | Branch resolution (the flag is cleared when the jump is taken), address calculation for LDD / STD (`Rsrc + offset`) and for the stack (SP), memory request. |
| **Memory** | Load data on `mem_q`, write-back mux, PC load for RET / RTI / INT, flag restore for RTI. |
| **Write-back** | MEM/WB register; the register file is written on the falling edge. |

Pipeline register sizes (dynamic build in brackets): IF/ID 17, ID/EX1 47 (52), EX1/EX2 67 (72), EX2/MEM 38, MEM/WB 36 bits.

## Instruction set

Every instruction is one 32-bit word, plus a second word for immediates, offsets and jump targets.

| Bits | 31–27 | 26–24 | 23–21 | 20–18 | 17–2 | 1 | 0 |
|---|---|---|---|---|---|---|---|
| Field | Opcode | Rdst | Rsrc1 | Rsrc2 | 0 | hw (INT) | idx (INT) |

| Instruction | Opcode | Words | Operation |
|---|---|:---:|---|
| `NOP` | 00000 | 1 | – |
| `HLT` | 00001 | 1 | stop fetching until reset |
| `SETC` | 00010 | 1 | C ← 1 |
| `NOT Rd` | 00100 | 1 | Rd ← ¬Rd |
| `INC Rd` | 00101 | 1 | Rd ← Rd + 1 |
| `IN Rd` | 00110 | 1 | Rd ← IN.PORT |
| `OUT Rs` | 00111 | 1 | OUT.PORT ← Rs |
| `MOV Rd, Rs` | 01000 | 1 | Rd ← Rs |
| `SWAP Rd, Rs` | 01001 | 1 | Rd ↔ Rs (two µops) |
| `PUSH Rs` | 01010 | 1 | M[SP] ← Rs; SP ← SP − 1 |
| `POP Rd` | 01011 | 1 | SP ← SP + 1; Rd ← M[SP] |
| `ADD Rd, Rs1, Rs2` | 01100 | 1 | Rd ← Rs1 + Rs2 |
| `SUB Rd, Rs1, Rs2` | 01101 | 1 | Rd ← Rs1 − Rs2 |
| `AND Rd, Rs1, Rs2` | 01110 | 1 | Rd ← Rs1 & Rs2 |
| `CMP Rs1, Rs2` | 01111 | 1 | flags of Rs1 − Rs2 |
| `IADD Rd, Rs, Imm` | 10000 | 2 | Rd ← Rs + Imm |
| `SHL Rd, Imm` | 10001 | 2 | Rd ← Rd << Imm[4:0] |
| `SHR Rd, Imm` | 10010 | 2 | Rd ← Rd >> Imm[4:0] |
| `LDM Rd, Imm` | 10011 | 2 | Rd ← Imm |
| `LDD Rd, off(Rs)` | 10100 | 2 | Rd ← M[Rs + off] |
| `STD Rs1, off(Rs2)` | 10101 | 2 | M[Rs2 + off] ← Rs1 |
| `CALL Imm` | 10111 | 2 | M[SP] ← return address; SP ← SP − 1; PC ← Imm |
| `JZ / JN / JC Imm` | 11000 / 11001 / 11010 | 2 | if the flag is set: PC ← Imm and the flag is cleared |
| `JMP Imm` | 11011 | 2 | PC ← Imm |
| `RET` | 11100 | 1 | SP ← SP + 1; PC ← M[SP] |
| `RTI` | 11101 | 1 | SP ← SP + 1; PC ← M[SP][11:0]; flags ← M[SP][14:12] |
| `INT idx` | 11110 | 1 | M[SP] ← {flags, next PC}; SP ← SP − 1; PC ← M[idx + 2] |

Flags are `C N Z`. SP starts at `0xFFF`.

## Hazards

| Hazard | Solution | Cost (cycles) |
|---|---|:---:|
| One memory port | Execute-2 takes the port; Fetch gets a bubble and fetches the same PC again | 1 per memory instruction |
| One register-file write port (SWAP) | Decode splits SWAP into two µops, each writing one register | 1 per SWAP |
| ALU → ALU | Forwarding from Execute-2 and Memory; Write-back writes on the falling edge | 0 |
| Load-use (POP, LDD) | Stall Decode one cycle, then forward the load data from Memory | 1 (LDD: 0) |
| Flags | Written at the end of Execute-1, read by jumps in Execute-2 | 0 |
| Conditional jumps | Branch prediction, resolved in Execute-2 | 0 if right, 2 if wrong |
| RET, RTI, INT, HLT | Fetch is blocked until the new PC is loaded in Memory | about 4 |

## Branch prediction

| Case | Prediction | Cost (cycles) |
|---|---|:---:|
| `JMP`, `CALL` | always taken, redirected in Decode | 0 |
| `JZ / JN / JC`, static build | not taken | 0 if not taken, 2 if taken |
| `JZ / JN / JC`, dynamic build | 2-bit counter | 0 if right, 2 if wrong |

The dynamic build has 16 two-bit counters indexed by the low 4 bits of the jump's return address, all reset to
`01` (weakly not taken). They are read in Decode and updated in Execute-2.

| Counter | Meaning | Taken → | Not taken → |
|:---:|---|:---:|:---:|
| 00 | strongly not taken | 01 | 00 |
| 01 | weakly not taken | 10 | 00 |
| 10 | weakly taken | 11 | 01 |
| 11 | strongly taken | 11 | 10 |

In `BranchPrediction.asm` the static build mispredicts 8 times and the dynamic build 3 times. The same generic
(`DYNAMIC_BP`) builds both versions: Quartus revisions `cpu` (static) and `cpu_dynamic`.

## Interrupts and reset

| Address | Content |
|:---:|---|
| `M[0]` | reset address: PC ← M[0] |
| `M[1]` | hardware interrupt (`INTR.IN`) handler |
| `M[2]`, `M[3]` | `INT 0`, `INT 1` handlers |

A rising edge on `INTR.IN` sets a pending flag. At the next instruction boundary Decode injects an `INT` that pushes
`{flags, return address}` as one word and jumps through `M[1]`. `RTI` pops it and restores both PC and flags.

## Running it

### Simulation (ModelSim)

Change directory to `sim/` and run any test's do file:

```tcl
do Branch.do
```

The do file assembles `tests/Branch.asm` (Python), compiles the VHDL, loads the memory, opens the waveform
(clock, reset, INTR, IN/OUT ports, PC, SP, flags, R0–R7 and a pipeline group) and the memory list, and runs until
`HLT`. The first line of the transcript says whether the program was assembled.

Each test do file sets:

| Variable | Meaning |
|---|---|
| `IN_VALUES {30 50 100}` | IN.PORT values (hex), one per `IN` instruction, in order |
| `INTR_AT {40}` | cycles after reset at which `INTR.IN` is high for one cycle |
| `INTR_AFTER_OUT {70 20 51 83}` | `INTR.IN` pulses 20, 51 and 83 cycles after `OUT.PORT` first shows `70` |
| `DYNAMIC true` | run the 2-bit predictor build; its counters appear in the waveform |

A new program goes in `tests/`. Copy a do file and change `PROGRAM`.

### Expected results

The reference model runs a program one instruction at a time and prints what R0–R7, PC, SP, the flags and
`OUT.PORT` should end as:

```bash
python tools/refsim.py tests/Memory.asm --in 10FE19,21FFFF,E5F320,600
```

### Regression

`run_sim.bat` assembles every program in `tests/` and runs each one in ModelSim batch mode, in both builds and
with interrupts at many cycles. It compares the final registers, SP, flags and the whole `OUT.PORT` sequence with
the reference model, and writes the report to `build/regress.txt`.

### Synthesis (Quartus)

Open `quartus/cpu.qpf` and compile revision `cpu` (static, the ranked build) or `cpu_dynamic`, or run
`run_quartus.bat cpu` / `run_quartus.bat cpu_dynamic`.

## Test programs

| Program | What it checks |
|---|---|
| `OneOperand` | NOT, INC, IN, OUT, SETC and the flags |
| `TwoOperand` | ADD, SUB, AND, CMP, IADD, SWAP, SHL, SHR, forwarding |
| `Memory` | PUSH, POP, LDD, STD, load-use |
| `Branch` | JZ, JN, JC, JMP, CALL, RET, INT, RTI and flag restore |
| `BranchPrediction` | loops that show the 2-bit predictor |
| `Extra1_Branch` | flag forwarding, flags across INT, destination forwarding, load-use (`OUT`: AAAA, 90) |
| `Extra2_ALU` | ALU, SWAP, CMP and shifts by 3, 4, 15 and 1 (`OUT`: 00270000) |
| `Extra3_Cases5` | SWAP then use, load-use, ALU and load results used as addresses (`OUT`: 10 20 30 40 50) |
| `Extra4_Cases9` | nine cases: forwarding, load-use into STD, JN / JC, nested CALL, INT 0, three hardware interrupts in a loop (`OUT`: 10 20 30 40 50 60 70 80 81 82 90) |
| `t1`–`t9` | our own programs: ALU, shifts, memory, branches, INT, hardware interrupts, SWAP, structural hazards |

## Repository layout

```
rtl/        VHDL: cpu_top, processor, control_unit, alu, regfile, memory,
            forwarding_unit, hazard_unit, branch_predictor, cpu_pkg
asm/        assembler.py (hex numbers, labels, .ORG, data words)
sim/        one do file per test, sim.do, wave.do, cpu.tcl, regress.do
tests/      test programs (.asm)
tools/      refsim.py (reference model), regress.py
quartus/    Quartus project (revisions cpu and cpu_dynamic)
docs/       report, schematic (drawio and PNG), Quartus flow summary
```

## Team

- Youssef Hesham Mohamed
- Yassen Mohamed Abdelaaty
- Yehia Mahmoud Yehia
- Ahmed Hamdy Mahmoud

Team 19, CMPS 301 Computer Architecture, Cairo University, Fall 2026.
