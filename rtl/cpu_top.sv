`include "riscv_defs.svh"

module cpu_top #(
    parameter IMEM_FILE = ""
) (
    input  logic        clk,
    input  logic        rst,
    output logic [31:0] debug_pc,
    output logic [31:0] debug_instr,
    output logic [31:0] debug_wb_data
);

    // Program Counter signals
    logic [31:0] pc;
    logic [31:0] pc_next;
    logic [31:0] pc_plus4;
    logic [31:0] pc_target;

    // Instruction & decoded fields
    logic [31:0] instr;
    logic [6:0]  opcode;
    logic [4:0]  rd_addr;
    logic [2:0]  funct3;
    logic [4:0]  rs1_addr;
    logic [4:0]  rs2_addr;
    logic        funct7_5;

    // Control signals
    logic        reg_write;
    /* verilator lint_off UNUSEDSIGNAL */
    logic        mem_read;
    /* verilator lint_on UNUSEDSIGNAL */
    logic        mem_write;
    logic [1:0]  alu_src_a;
    logic        alu_src_b;
    logic [1:0]  wb_src;
    logic        branch;
    logic        jump;
    logic        jalr;
    logic [1:0]  alu_op_type;
    logic [3:0]  alu_op;

    // Datapath signals
    logic [31:0] imm;
    logic [31:0] rs1_data;
    logic [31:0] rs2_data;
    logic [31:0] alu_a;
    logic [31:0] alu_b;
    logic [31:0] alu_result;
    logic        alu_zero;
    logic        branch_cond;
    logic        branch_taken;
    logic [31:0] dmem_rdata;
    logic [31:0] wb_data;

    // Slice instruction fields
    assign opcode   = instr[6:0];
    assign rd_addr  = instr[11:7];
    assign funct3   = instr[14:12];
    assign rs1_addr = instr[19:15];
    assign rs2_addr = instr[24:20];
    assign funct7_5 = instr[30];

    // PC Register
    always_ff @(posedge clk) begin
        if (rst)
            pc <= 32'd0;
        else
            pc <= pc_next;
    end

    assign pc_plus4  = pc + 32'd4;
    assign pc_target = pc + imm;

    // Instruction Memory
    imem #(
        .INIT_FILE (IMEM_FILE)
    ) u_imem (
        .addr  (pc),
        .instr (instr)
    );

    // Control Unit
    control u_control (
        .opcode      (opcode),
        .reg_write   (reg_write),
        .mem_read    (mem_read),
        .mem_write   (mem_write),
        .alu_src_a   (alu_src_a),
        .alu_src_b   (alu_src_b),
        .wb_src      (wb_src),
        .branch      (branch),
        .jump        (jump),
        .jalr        (jalr),
        .alu_op_type (alu_op_type)
    );

    alu_control u_alu_control (
        .alu_op_type (alu_op_type),
        .funct3      (funct3),
        .funct7_5    (funct7_5),
        .alu_op      (alu_op)
    );

    // Immediate Generator
    imm_gen u_imm_gen (
        .instr (instr),
        .imm   (imm)
    );

    // Register File
    regfile u_regfile (
        .clk      (clk),
        .rst      (rst),
        .we       (reg_write),
        .rs1_addr (rs1_addr),
        .rs2_addr (rs2_addr),
        .rd_addr  (rd_addr),
        .rd_data  (wb_data),
        .rs1_data (rs1_data),
        .rs2_data (rs2_data)
    );

    // ALU Input A & B Muxes
    always_comb begin
        case (alu_src_a)
            ALU_SRC_A_RS1:  alu_a = rs1_data;
            ALU_SRC_A_PC:   alu_a = pc;
            ALU_SRC_A_ZERO: alu_a = 32'd0;
            default:        alu_a = rs1_data;
        endcase
    end

    assign alu_b = alu_src_b ? imm : rs2_data;

    // ALU
    alu u_alu (
        .a      (alu_a),
        .b      (alu_b),
        .alu_op (alu_op),
        .result (alu_result),
        .zero   (alu_zero)
    );

    // Branch Condition Evaluation (all 6 RV32I branches)
    always_comb begin
        case (funct3)
            3'b000:  branch_cond = alu_zero;      // beq
            3'b001:  branch_cond = ~alu_zero;     // bne
            3'b100:  branch_cond = alu_result[0]; // blt
            3'b101:  branch_cond = ~alu_result[0];// bge
            3'b110:  branch_cond = alu_result[0]; // bltu
            3'b111:  branch_cond = ~alu_result[0];// bgeu
            default: branch_cond = 1'b0;
        endcase
    end

    assign branch_taken = branch & branch_cond;

    // Next-PC Mux
    always_comb begin
        if (jalr)
            pc_next = {alu_result[31:1], 1'b0}; // jalr: (rs1 + imm) & ~1
        else if (jump || branch_taken)
            pc_next = pc_target;                // jal or taken branch: pc + imm
        else
            pc_next = pc_plus4;                 // sequential: pc + 4
    end

    // Data Memory
    dmem u_dmem (
        .clk       (clk),
        .mem_write (mem_write),
        .funct3    (funct3),
        .addr      (alu_result),
        .wdata     (rs2_data),
        .rdata     (dmem_rdata)
    );

    // Writeback Mux
    always_comb begin
        case (wb_src)
            WB_ALU:  wb_data = alu_result;
            WB_MEM:  wb_data = dmem_rdata;
            WB_PC4:  wb_data = pc_plus4;
            default: wb_data = alu_result;
        endcase
    end

    // Debug outputs
    assign debug_pc      = pc;
    assign debug_instr   = instr;
    assign debug_wb_data = wb_data;

endmodule
