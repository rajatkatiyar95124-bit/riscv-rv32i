#!/usr/bin/env python3
"""Minimal two-pass RV32I assembler: .s -> .hex (for $readmemh)."""
import re
import sys

REGS = {f"x{i}": i for i in range(32)}
ABI = {
    "zero": 0, "ra": 1, "sp": 2, "gp": 3, "tp": 4,
    "t0": 5, "t1": 6, "t2": 7, "s0": 8, "fp": 8, "s1": 9,
    "a0": 10, "a1": 11, "a2": 12, "a3": 13, "a4": 14, "a5": 15, "a6": 16, "a7": 17,
    "s2": 18, "s3": 19, "s4": 20, "s5": 21, "s6": 22, "s7": 23,
    "s8": 24, "s9": 25, "s10": 26, "s11": 27,
    "t3": 28, "t4": 29, "t5": 30, "t6": 31,
}
REGS.update(ABI)

def reg(tok):
    if tok not in REGS:
        raise ValueError(f"Unknown register: {tok}")
    return REGS[tok]

def imm_val(tok, labels, pc):
    return (labels[tok] - pc) if tok in labels else int(tok, 0)

def enc_r(f7, rs2, rs1, f3, rd, op=0x33):
    return (f7 << 25) | (rs2 << 20) | (rs1 << 15) | (f3 << 12) | (rd << 7) | op

def enc_i(imm, rs1, f3, rd, op=0x13):
    return ((imm & 0xFFF) << 20) | (rs1 << 15) | (f3 << 12) | (rd << 7) | op

def enc_s(imm, rs2, rs1, f3, op=0x23):
    imm &= 0xFFF
    return ((imm >> 5) << 25) | (rs2 << 20) | (rs1 << 15) | (f3 << 12) | ((imm & 0x1F) << 7) | op

def enc_b(imm, rs2, rs1, f3, op=0x63):
    imm &= 0x1FFF
    return ((((imm >> 12) & 1) << 31) | (((imm >> 5) & 0x3F) << 25) |
            (rs2 << 20) | (rs1 << 15) | (f3 << 12) |
            (((imm >> 1) & 0xF) << 8) | (((imm >> 11) & 1) << 7) | op)

def enc_u(imm20, rd, op):
    return ((imm20 & 0xFFFFF) << 12) | (rd << 7) | op

def enc_j(imm, rd, op=0x6F):
    imm &= 0x1FFFFF
    return ((((imm >> 20) & 1) << 31) | (((imm >> 1) & 0x3FF) << 21) |
            (((imm >> 11) & 1) << 20) | (((imm >> 12) & 0xFF) << 12) |
            (rd << 7) | op)

R_OPS = {
    "add": (0x00, 0), "sub": (0x20, 0), "sll": (0x00, 1), "slt": (0x00, 2), "sltu": (0x00, 3),
    "xor": (0x00, 4), "srl": (0x00, 5), "sra": (0x20, 5), "or": (0x00, 6), "and": (0x00, 7),
}
I_OPS = {"addi": 0, "slti": 2, "sltiu": 3, "xori": 4, "ori": 6, "andi": 7}
LOADS = {"lb": 0, "lh": 1, "lw": 2, "lbu": 4, "lhu": 5}
STORES = {"sb": 0, "sh": 1, "sw": 2}
BRANCHES = {"beq": 0, "bne": 1, "blt": 4, "bge": 5, "bltu": 6, "bgeu": 7}

def parse_mem(tok):
    m = re.match(r'^(-?(?:0x[0-9a-fA-F]+|\d+))\(([^)]+)\)$', tok)
    if not m:
        raise ValueError(f"Bad memory operand: {tok}")
    return int(m.group(1), 0), reg(m.group(2))

def assemble(lines):
    labels, insts, pc = {}, [], 0
    for raw in lines:
        line = raw.split("#")[0].split("//")[0].strip()
        if not line:
            continue
        while ":" in line:
            lbl, rest = line.split(":", 1)
            labels[lbl.strip()] = pc
            line = rest.strip()
        if line:
            insts.append((pc, line))
            pc += 4

    words = []
    for pc, line in insts:
        parts = [p for p in re.split(r'[,\s]+', line) if p]
        op = parts[0].lower()
        if op == "nop":
            words.append(enc_i(0, 0, 0, 0))
        elif op == "mv":
            words.append(enc_i(0, reg(parts[2]), 0, reg(parts[1])))
        elif op == "li":
            words.append(enc_i(int(parts[2], 0), 0, 0, reg(parts[1])))
        elif op == "ret":
            words.append(enc_i(0, 1, 0, 0, 0x67))
        elif op == "j":
            words.append(enc_j(imm_val(parts[1], labels, pc), 0))
        elif op in R_OPS:
            f7, f3 = R_OPS[op]
            words.append(enc_r(f7, reg(parts[3]), reg(parts[2]), f3, reg(parts[1])))
        elif op in I_OPS:
            words.append(enc_i(imm_val(parts[3], labels, pc), reg(parts[2]), I_OPS[op], reg(parts[1])))
        elif op in ("slli", "srli", "srai"):
            sh = int(parts[3], 0) & 0x1F
            f7 = 0x20 if op == "srai" else 0x00
            f3 = 1 if op == "slli" else 5
            words.append(enc_r(f7, sh, reg(parts[2]), f3, reg(parts[1]), 0x13))
        elif op in LOADS:
            off, base = parse_mem(parts[2])
            words.append(enc_i(off, base, LOADS[op], reg(parts[1]), 0x03))
        elif op in STORES:
            off, base = parse_mem(parts[2])
            words.append(enc_s(off, reg(parts[1]), base, STORES[op]))
        elif op in BRANCHES:
            words.append(enc_b(imm_val(parts[3], labels, pc), reg(parts[2]), reg(parts[1]), BRANCHES[op]))
        elif op == "lui":
            words.append(enc_u(int(parts[2], 0), reg(parts[1]), 0x37))
        elif op == "auipc":
            words.append(enc_u(int(parts[2], 0), reg(parts[1]), 0x17))
        elif op == "jal":
            if len(parts) == 2:
                words.append(enc_j(imm_val(parts[1], labels, pc), 1))
            else:
                words.append(enc_j(imm_val(parts[2], labels, pc), reg(parts[1])))
        elif op == "jalr":
            off, base = parse_mem(parts[2])
            words.append(enc_i(off, base, 0, reg(parts[1]), 0x67))
        else:
            raise ValueError(f"Unsupported instruction at 0x{pc:x}: {line}")
    return words

if __name__ == "__main__":
    with open(sys.argv[1]) as f:
        words = assemble(f.readlines())
    with open(sys.argv[2], "w") as out:
        for w in words:
            out.write(f"{w:08x}\n")
    print(f"Assembled {len(words)} instructions -> {sys.argv[2]}")