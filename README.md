# RISC-V RV32I Processor in SystemVerilog

[![RV32I CI](https://github.com/rajatkatiyar95124-bit/riscv-rv32i/actions/workflows/ci.yml/badge.svg)](https://github.com/rajatkatiyar95124-bit/riscv-rv32i/actions/workflows/ci.yml)

A synthesizable RISC-V RV32I base integer processor written from scratch in SystemVerilog (`always_ff` / `always_comb`, hardwired `x0 = 0`, zero magic numbers). Includes both a **single-cycle golden core** (`cpu_top`) and a **5-stage pipelined core** (`cpu_pipe` with forwarding, hazard detection, and static predict-not-taken branch flushing), verified with **1,521 self-checking checks**, strict `verilator --lint-only -Wall` CI, and **Yosys 0.52 (Lattice iCE40)** synthesis.

## Single-Cycle Datapath

```mermaid
flowchart LR
    PC["PC Register"] --> IMEM["imem (4 KB ROM)"]
    PC --> ADD4["PC + 4"]
    IMEM --> CTRL["control + alu_control"]
    IMEM --> IMM["imm_gen (I/S/B/U/J)"]
    IMEM --> RF["regfile (32x32, x0=0)"]
    RF --> ALU["alu (32-bit)"]
    IMM --> ALU
    ALU --> DMEM["dmem (4 KB RAM + MMIO)"]
    ALU --> WB["WB Mux"]
    DMEM --> WB
    ADD4 --> WB
    WB --> RF
```

## RV32I Instruction Coverage (37 Base Instructions)

| Category | Instructions Implemented | Count |
| :--- | :--- | :---: |
| **R-Type ALU** | `add`, `sub`, `sll`, `slt`, `sltu`, `xor`, `srl`, `sra`, `or`, `and` | 10 |
| **I-Type ALU** | `addi`, `slti`, `sltiu`, `xori`, `ori`, `andi`, `slli`, `srli`, `srai` | 9 |
| **Loads** | `lb`, `lh`, `lw`, `lbu`, `lhu` | 5 |
| **Stores** | `sb`, `sh`, `sw` | 3 |
| **Branches** | `beq`, `bne`, `blt`, `bge`, `bltu`, `bgeu` | 6 |
| **Jumps & Upper Imm** | `jal`, `jalr`, `lui`, `auipc` | 4 |
| **Total** | **Full RV32I Base Integer Compute, Memory & Control Flow** | **37** |

## Verification Metrics

| Testbench | Target Module(s) | Coverage | Checks Passed |
| :--- | :--- | :--- | :---: |
| `tb/tb_alu.sv` | `alu.sv` | 16 directed edge cases + 500 randomized vectors | 516 / 516 |
| `tb/tb_regfile.sv` | `regfile.sv` | Reset, `x0` protection, dual-port read, 500 random cycles | 537 / 537 |
| `tb/tb_imm_gen.sv` | `imm_gen.sv` | All 5 formats (I/S/B/U/J) + 300 random vectors | 316 / 316 |
| `tb/tb_control.sv` | `control.sv`, `alu_control.sv` | All 32 RV32I decode combos + illegal opcode | 33 / 33 |
| `tb/tb_dmem.sv` | `dmem.sv` | `sw`/`sh`/`sb`, `lw`/`lh`/`lhu`/`lb`/`lbu`, lane isolation | 20 / 20 |
| `tb/tb_cpu_top.sv` | `cpu_top.sv` (Single-Cycle) | 25-instruction RV32I program (loops + `jal`/`jalr`) | 18 / 18 |
| `tb/tb_fib.sv` | `cpu_top.sv` (End-to-End) | Recursive `fib(10) = 55` + MMIO console (`0x1000_0000`) | 3 / 3 |
| `tb/tb_hazard_fwd.sv` | `forwarding_unit.sv`, `hazard_unit.sv` | `EX->EX`, `MEM->EX`, priority, load-use, redirect beats stall | 12 / 12 |
| `tb/tb_cpu_pipe.sv` | `cpu_pipe.sv` (Stall & FWD) | 32-reg golden equivalence + `fib(10)` 3-way benchmark | 66 / 66 |
| **Total** | **All 12 RTL files + Verilator `-Wall` clean** | **Directed + Randomized + Golden Equivalence** | **1,521 / 1,521** |

## Repository Structure

| Path | Description |
| :--- | :--- |
| `rtl/riscv_defs.svh` | Shared opcodes, ALU op encodings, and mux select constants |
| `rtl/alu.sv` | 32-bit combinational ALU with signed/unsigned comparisons and zero flag |
| `rtl/regfile.sv` | 32x32 register file with 2 combinational read ports, 1 clocked write port, `x0 = 0` |
| `rtl/imm_gen.sv` | Sign-extended immediate decoder for I, S, B, U, and J formats |
| `rtl/control.sv` | Main opcode decoder driving datapath control signals |
| `rtl/alu_control.sv` | Secondary decoder mapping `alu_op_type`, `funct3`, and `funct7[5]` to `alu_op` |
| `rtl/imem.sv` | 4 KB word-addressed instruction ROM loaded via `$readmemh` |
| `rtl/dmem.sv` | 4 KB little-endian data RAM + MMIO console TX at `0x1000_0000` |
| `rtl/cpu_top.sv` | Top-level single-cycle RV32I core (golden reference) |
| `rtl/forwarding_unit.sv` | Toggleable (`ENABLE_FWD`) `EX->EX` and `MEM->EX` bypass unit |
| `rtl/hazard_unit.sv` | Load-use / RAW stall logic and branch/jump flush controller |
| `rtl/cpu_pipe.sv` | 5-stage pipelined RV32I core (`IF/ID/EX/MEM/WB`) |
| `tb/` | 9 self-checking SystemVerilog testbenches |
| `programs/` | Two-pass Python RV32I assembler (`asm.py`), `fib.s`, and `.hex` images |
| `synth/` | Yosys iCE40 synthesis scripts (`synth.ys`, `synth_pipe.ys`) & memory blackboxes |
| `Makefile` | Automation targets (`test`, `wave`, `lint`, `synth`, `clean`) |
| `.github/workflows/ci.yml` | GitHub Actions CI running Icarus Verilog, Verilator `-Wall`, and Yosys |

## Quick Start

```bash
# Run all 9 self-checking testbenches (1,521 checks)
make test

# Inspect pipeline waveforms in GTKWave
make wave

# Run strict SystemVerilog lint (both single-cycle and pipelined cores)
make lint

# Run Yosys Lattice iCE40 synthesis (both cores)
make synth

# Clean generated simulation artifacts
make clean
```

## Synthesis Results (Yosys 0.52 - Lattice iCE40)

| Configuration | `SB_LUT4` | Flip-Flops | `SB_CARRY` | Total Cells |
| :--- | :---: | :---: | :---: | :---: |
| **Standalone Single-Cycle Core (`cpu_top`)** (`imem`/`dmem` external) | **2,896** | **1,026** | **153** | **4,082** |
| **Standalone 5-Stage Pipelined Core (`cpu_pipe`)** (`ENABLE_FWD=1`, ext. mem) | **3,225** | **1,633** | **153** | **5,020** |
| **Full SoC w/ 4 KB Async-Read DMEM** (in-fabric RAM) | 36,611 | 33,795 | 153 | 70,566 |

> **Architectural takeaway:** Single-cycle combinational data-memory reads cannot infer synchronous FPGA Block RAM (`SB_RAM40_4K`), forcing Yosys to map all 4 KB (32,768 bits) into flip-flops and mux LUTs. Separating external memories yields a compact **2,896-LUT** single-cycle core (`992` regfile FFs + `30` aligned PC FFs) and a **3,225-LUT** 5-stage pipelined core (`+607` pipeline register FFs).

## End-to-End Demo: Recursive `fib(10)`

A two-pass Python RV32I assembler (`programs/asm.py`) compiles recursive Fibonacci (`programs/fib.s`, 58 instructions) into `programs/fib.hex`. Running `tb/tb_fib.sv` exercises nested stack frames (`sp` at `0x7FC`), `jal`/`ret` call-return chains, and memory-mapped console output at `0x1000_0000`:

```text
--- CPU MMIO CONSOLE OUTPUT ---
FIB(10) = 55
-------------------------------
FIB(10) DEMO: 3 passed, 0 failed | Cycles = 1906 (CPI = 1.00)
```

## 5-Stage Pipelined Core (`cpu_pipe`) - 3-Way Benchmark (`fib(10) = 55`)

`rtl/cpu_pipe.sv` implements a classic `IF -> ID -> EX -> MEM -> WB` pipeline with `EX->EX` and `MEM->EX` forwarding (`rtl/forwarding_unit.sv`), WB-to-ID register bypass, load-use stall detection, and static predict-not-taken branch/jump flushing (`rtl/hazard_unit.sv`). Verified bit-for-bit against the single-cycle golden core across all 32 registers (`1,521 / 1,521` total suite checks passing).

| Architecture | `fib(10)` Cycles | Retired Insts | Data Stalls | Branch/Jump Redirects | CPI |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **Single-Cycle (`cpu_top`)** | 1,906 | 1,906 | 0 | 0 | **1.00** |
| **5-Stage Pipeline - Stall-Only** (`ENABLE_FWD=0`) | 3,630 | 1,906 | 822 | 450 | **1.90** |
| **5-Stage Pipeline - Forwarding** (`ENABLE_FWD=1`) | **2,808** | 1,906 | **0** | 450 | **1.47** |

> **Pipeline takeaway:** Forwarding eliminates all **822** data-hazard stall cycles on recursive `fib(10)` (**22.6% fewer cycles**, CPI `1.90 -> 1.47`) for just **+11.4% LUT4** overhead (`+329 SB_LUT4`, `+607` pipeline register FFs) over the single-cycle core. Remaining overhead is strictly the 2-cycle control-hazard penalty across 450 taken branches/calls/returns.

## Project Roadmap

- [x] **Phase 1:** Full RV32I single-cycle core + 1,440 self-checking simulation tests
- [x] **Phase 2:** `Makefile` automation, Verilator `-Wall` lint, GitHub Actions CI, `README.md`
- [x] **Phase 3:** Yosys Lattice iCE40 synthesis verification (both cores in CI)
- [x] **Phase 4:** Two-pass Python RV32I assembler, recursive `fib(10)` demo, and MMIO console
- [x] **Phase 5:** 5-stage pipeline (`IF/ID/EX/MEM/WB`) with forwarding, hazard stalls, and 3-way PPA/CPI comparison
- [ ] **Phase 6:** Optional minimal CSRs (`mcycle`, `minstret`, `ecall`/`mret`) + Vivado Artix-7 $f_{\max}$ timing comparison
