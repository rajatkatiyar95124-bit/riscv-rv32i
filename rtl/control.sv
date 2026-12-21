`include "riscv_defs.svh"

module control (
    input  logic [6:0] opcode,
    output logic       reg_write,
    output logic       mem_read,
    output logic       mem_write,
    output logic [1:0] alu_src_a,
    output logic       alu_src_b,   // 0 = rs2, 1 = imm
    output logic [1:0] wb_src,
    output logic       branch,
    output logic       jump,
    output logic       jalr,
    output logic [1:0] alu_op_type
);

    always_comb begin
        // Safe defaults (prevents latches and disables writes on unknown opcodes)
        reg_write   = 1'b0;
        mem_read    = 1'b0;
        mem_write   = 1'b0;
        alu_src_a   = ALU_SRC_A_RS1;
        alu_src_b   = 1'b0;
        wb_src      = WB_ALU;
        branch      = 1'b0;
        jump        = 1'b0;
        jalr        = 1'b0;
        alu_op_type = ALU_OP_ADD;

        case (opcode)
            OP_RTYPE: begin
                reg_write   = 1'b1;
                alu_src_a   = ALU_SRC_A_RS1;
                alu_src_b   = 1'b0;
                wb_src      = WB_ALU;
                alu_op_type = ALU_OP_RTYPE;
            end

            OP_ITYPE: begin
                reg_write   = 1'b1;
                alu_src_a   = ALU_SRC_A_RS1;
                alu_src_b   = 1'b1;
                wb_src      = WB_ALU;
                alu_op_type = ALU_OP_ITYPE;
            end

            OP_LOAD: begin
                reg_write   = 1'b1;
                mem_read    = 1'b1;
                alu_src_a   = ALU_SRC_A_RS1;
                alu_src_b   = 1'b1;
                wb_src      = WB_MEM;
                alu_op_type = ALU_OP_ADD;
            end

            OP_STORE: begin
                mem_write   = 1'b1;
                alu_src_a   = ALU_SRC_A_RS1;
                alu_src_b   = 1'b1;
                alu_op_type = ALU_OP_ADD;
            end

            OP_BRANCH: begin
                branch      = 1'b1;
                alu_src_a   = ALU_SRC_A_RS1;
                alu_src_b   = 1'b0;
                alu_op_type = ALU_OP_BRANCH;
            end

            OP_JAL: begin
                reg_write   = 1'b1;
                jump        = 1'b1;
                wb_src      = WB_PC4;
                alu_op_type = ALU_OP_ADD;
            end

            OP_JALR: begin
                reg_write   = 1'b1;
                jump        = 1'b1;
                jalr        = 1'b1;
                alu_src_a   = ALU_SRC_A_RS1;
                alu_src_b   = 1'b1;
                wb_src      = WB_PC4;
                alu_op_type = ALU_OP_ADD;
            end

            OP_LUI: begin
                reg_write   = 1'b1;
                alu_src_a   = ALU_SRC_A_ZERO;
                alu_src_b   = 1'b1;
                wb_src      = WB_ALU;
                alu_op_type = ALU_OP_ADD;
            end

            OP_AUIPC: begin
                reg_write   = 1'b1;
                alu_src_a   = ALU_SRC_A_PC;
                alu_src_b   = 1'b1;
                wb_src      = WB_ALU;
                alu_op_type = ALU_OP_ADD;
            end

            default: begin
                // Keep safe defaults
            end
        endcase
    end

endmodule
