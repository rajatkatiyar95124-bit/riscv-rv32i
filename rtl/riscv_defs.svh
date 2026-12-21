`ifndef RISCV_DEFS_SVH
`define RISCV_DEFS_SVH

// 4-bit ALU operation encodings (RV32I base integer operations)
localparam logic [3:0] ALU_ADD  = 4'b0000;
localparam logic [3:0] ALU_SUB  = 4'b0001;
localparam logic [3:0] ALU_SLL  = 4'b0010;
localparam logic [3:0] ALU_SLT  = 4'b0011;
localparam logic [3:0] ALU_SLTU = 4'b0100;
localparam logic [3:0] ALU_XOR  = 4'b0101;
localparam logic [3:0] ALU_SRL  = 4'b0110;
localparam logic [3:0] ALU_SRA  = 4'b0111;
localparam logic [3:0] ALU_OR   = 4'b1000;
localparam logic [3:0] ALU_AND  = 4'b1001;

// 7-bit RV32I Opcodes (instr[6:0])
localparam logic [6:0] OP_RTYPE  = 7'b0110011; // add, sub, sll, slt, sltu, xor, srl, sra, or, and
localparam logic [6:0] OP_ITYPE  = 7'b0010011; // addi, slti, sltiu, xori, ori, andi, slli, srli, srai
localparam logic [6:0] OP_LOAD   = 7'b0000011; // lb, lh, lw, lbu, lhu
localparam logic [6:0] OP_STORE  = 7'b0100011; // sb, sh, sw
localparam logic [6:0] OP_BRANCH = 7'b1100011; // beq, bne, blt, bge, bltu, bgeu
localparam logic [6:0] OP_JAL    = 7'b1101111; // jal
localparam logic [6:0] OP_JALR   = 7'b1100111; // jalr
localparam logic [6:0] OP_LUI    = 7'b0110111; // lui
localparam logic [6:0] OP_AUIPC  = 7'b0010111; // auipc

`endif
