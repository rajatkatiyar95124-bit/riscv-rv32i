# RISC-V RV32I Processor in SystemVerilog

[https://github.com/rajatkatiyar95124-bit/riscv-rv32i/actions/workflows/ci.yml/badge.svg]

A synthesizable **RISC-V RV32I** base integer processor written from scratch in SystemVerilog (`always_ff` / `always_comb`, hardwired `x0 = 0`, zero magic numbers), verified with directed + randomized self-checking testbenches and strict `verilator --lint-only -Wall` CI.

## Single-Cycle Datapath

```mermaid
flowchart LR
    PC["PC Register"] --> IMEM["IMEM (4 KB)"]
    PC --> PC4["PC + 4"]
    PC --> PCT["PC + Imm"]
    IMEM --> CTRL["Control + ALU Control"]
    IMEM --> IMM["Imm Gen (I/S/B/U/J)"]
    IMEM --> RF["Register File (32x32, x0=0)"]
    RF --> ALU["32-bit ALU"]
    IMM --> ALU
    PC --> ALU
    CTRL --> ALU
    ALU --> DMEM["DMEM (4 KB, byte/half/word)"]
    RF --> DMEM
    ALU --> WB["Writeback Mux"]
    DMEM --> WB
    PC4 --> WB
    WB --> RF
    ALU --> PCMUX["Next-PC Mux"]
    PC4 --> PCMUX
    PCT --> PCMUX
    CTRL --> PCMUX
    PCMUX --> PC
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
| `tb/tb_control.sv` | `control.sv`, `alu_control.sv` | All 32 RV32I decode combinations + illegal opcode | 33 / 33 |
| `tb/tb_dmem.sv` | `dmem.sv` | `sw`/`sh`/`sb`, `lw`/`lh`/`lhu`/`lb`/`lbu`, lane isolation | 20 / 20 |
| `tb/tb_cpu_top.sv` | `cpu_top.sv` (Full Core) | End-to-end 25-instruction RV32I program (loops + `jal`/`jalr`) | 18 / 18 |
| **Total** | **All 8 RTL files + Verilator `-Wall` clean** | **Directed + Randomized + End-to-End** | **1,440 / 1,440** |

## Repository Structure

| Path | Description |
| :--- | :--- |
| `rtl/riscv_defs.svh` | Shared opcodes, ALU op encodings, and mux select constants |
| `rtl/alu.sv` | 32-bit combinational ALU with signed/unsigned comparisons and `zero` flag |
| `rtl/regfile.sv` | 32x32 register file with 2 combinational read ports, 1 clocked write port, `x0 = 0` |
| `rtl/imm_gen.sv` | Sign-extended immediate decoder for I, S, B, U, and J formats |
| `rtl/control.sv` | Main opcode decoder driving datapath control signals |
| `rtl/alu_control.sv` | Secondary decoder mapping `alu_op_type`, `funct3`, and `funct7[5]` to `alu_op` |
| `rtl/imem.sv` | 4 KB word-addressed instruction ROM loaded via `$readmemh` |
| `rtl/dmem.sv` | 4 KB little-endian data RAM with byte/halfword/word load/store logic |
| `rtl/cpu_top.sv` | Top-level single-cycle RV32I datapath integration |
| `tb/` | Self-checking SystemVerilog testbenches |
| `programs/` | RV32I `.hex` test images |
| `Makefile` | Automation targets (`test`, `wave`, `lint`, `synth`, `clean`) |
| `.github/workflows/ci.yml` | GitHub Actions CI running Icarus Verilog + Verilator `-Wall` |

## Quick Start

```bash
# Run all 6 self-checking testbenches (1,440 checks)
make test

# Inspect CPU waveforms in GTKWave
make wave

# Run strict SystemVerilog lint
make lint

# Clean generated simulation artifacts
make clean
```

## Synthesis Results (Yosys 0.52 â€” Lattice iCE40)

| Configuration | `SB_LUT4` | Flip-Flops | `SB_CARRY` | Total Cells |
| :--- | :---: | :---: | :---: | :---: |
| **Standalone RV32I Single-Cycle Core** (`imem`/`dmem` external) | **2,896** | **1,026** | **153** | **4,082** |
| **Full SoC w/ 4 KB Async-Read DMEM** (in-fabric RAM) | 36,611 | 33,795 | 153 | 70,566 |

> **Architectural takeaway:** Single-cycle combinational data-memory reads cannot infer synchronous FPGA Block RAM (`SB_RAM40_4K`), forcing Yosys to map all 4 KB (32,768 bits) into flip-flops and mux LUTs. Separating external memories yields a compact **2,896-LUT** RV32I core (`992` regfile FFs + `30` aligned PC FFs).

## End-to-End Demo: Recursive `fib(10)`

A two-pass Python RV32I assembler (`programs/asm.py`) compiles recursive Fibonacci (`programs/fib.s`, 58 instructions) into `programs/fib.hex`. Running `tb/tb_fib.sv` exercises nested stack frames (`sp` at `0x7FC`), `jal`/`ret` call-return chains, and memory-mapped console output at `0x1000_0000`:

```text
--- CPU MMIO CONSOLE OUTPUT ---
FIB(10) = 55
-------------------------------
FIB(10) DEMO: 3 passed, 0 failed | Cycles = 1906 (CPI = 1.00)
```

## Project Roadmap

- [x] **Phase 1:** Full RV32I single-cycle core + 1,440 self-checking simulation tests
- [x] **Phase 2:** Makefile automation, Verilator `-Wall` lint, GitHub Actions CI, README
- [x] **Phase 3:** Synthesis verification (Yosys + Vivado Artix-7 utilization & Fmax)
- [x] **Phase 4:** Compiled C demo program + memory-mapped console output
- [ ] **Phase 5:** 5-stage pipeline (`IF/ID/EX/MEM/WB`) with forwarding, hazard stalls, and 3-way PPA/CPI comparison
- [ ] **Phase 6:** Optional minimal CSRs (`mcycle`, `minstret`, `ecall`/`mret`)