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
localparam logic [6:0] OP_RTYPE  = 7'b0110011;
localparam logic [6:0] OP_ITYPE  = 7'b0010011;
localparam logic [6:0] OP_LOAD   = 7'b0000011;
localparam logic [6:0] OP_STORE  = 7'b0100011;
localparam logic [6:0] OP_BRANCH = 7'b1100011;
localparam logic [6:0] OP_JAL    = 7'b1101111;
localparam logic [6:0] OP_JALR   = 7'b1100111;
localparam logic [6:0] OP_LUI    = 7'b0110111;
localparam logic [6:0] OP_AUIPC  = 7'b0010111;

// ALU Input A Mux Select
localparam logic [1:0] ALU_SRC_A_RS1  = 2'b00;
localparam logic [1:0] ALU_SRC_A_PC   = 2'b01;
localparam logic [1:0] ALU_SRC_A_ZERO = 2'b10;

// Writeback Data Mux Select
localparam logic [1:0] WB_ALU = 2'b00;
localparam logic [1:0] WB_MEM = 2'b01;
localparam logic [1:0] WB_PC4 = 2'b10;

// Main Control -> ALU Control Hint
localparam logic [1:0] ALU_OP_ADD    = 2'b00;
localparam logic [1:0] ALU_OP_BRANCH = 2'b01;
localparam logic [1:0] ALU_OP_RTYPE  = 2'b10;
localparam logic [1:0] ALU_OP_ITYPE  = 2'b11;

`endif
