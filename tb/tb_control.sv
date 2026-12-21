`timescale 1ns/1ps
`include "riscv_defs.svh"

module tb_control;

    logic [6:0] opcode;
    logic [2:0] funct3;
    logic       funct7_5;

    logic       reg_write;
    logic       mem_read;
    logic       mem_write;
    logic [1:0] alu_src_a;
    logic       alu_src_b;
    logic [1:0] wb_src;
    logic       branch;
    logic       jump;
    logic       jalr;
    logic [1:0] alu_op_type;
    logic [3:0] alu_op;

    int pass_count = 0;
    int fail_count = 0;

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

    task check_ctrl(
        input logic [6:0] in_op,
        input logic [2:0] in_f3,
        input logic       in_f7_5,
        input logic       exp_reg_w,
        input logic       exp_mem_r,
        input logic       exp_mem_w,
        input logic [1:0] exp_src_a,
        input logic       exp_src_b,
        input logic [1:0] exp_wb,
        input logic       exp_br,
        input logic       exp_jmp,
        input logic       exp_jalr,
        input logic [3:0] exp_alu_op
    );
        begin
            opcode   = in_op;
            funct3   = in_f3;
            funct7_5 = in_f7_5;
            #1;

            if (reg_write !== exp_reg_w || mem_read !== exp_mem_r ||
                mem_write !== exp_mem_w || alu_src_a !== exp_src_a ||
                alu_src_b !== exp_src_b || wb_src !== exp_wb ||
                branch !== exp_br || jump !== exp_jmp ||
                jalr !== exp_jalr || alu_op !== exp_alu_op) begin
                $display("FAIL: op=%b f3=%b f7_5=%b | alu_op=%b (exp %b) rw=%b mr=%b mw=%b br=%b jmp=%b",
                         in_op, in_f3, in_f7_5, alu_op, exp_alu_op, reg_write, mem_read, mem_write, branch, jump);
                fail_count++;
            end else begin
                pass_count++;
            end
        end
    endtask

    initial begin
        $dumpfile("sim/control.vcd");
        $dumpvars(0, tb_control);

        // R-type (10 ops)
        check_ctrl(OP_RTYPE, 3'b000, 1'b0, 1, 0, 0, ALU_SRC_A_RS1, 0, WB_ALU, 0, 0, 0, ALU_ADD);
        check_ctrl(OP_RTYPE, 3'b000, 1'b1, 1, 0, 0, ALU_SRC_A_RS1, 0, WB_ALU, 0, 0, 0, ALU_SUB);
        check_ctrl(OP_RTYPE, 3'b001, 1'b0, 1, 0, 0, ALU_SRC_A_RS1, 0, WB_ALU, 0, 0, 0, ALU_SLL);
        check_ctrl(OP_RTYPE, 3'b010, 1'b0, 1, 0, 0, ALU_SRC_A_RS1, 0, WB_ALU, 0, 0, 0, ALU_SLT);
        check_ctrl(OP_RTYPE, 3'b011, 1'b0, 1, 0, 0, ALU_SRC_A_RS1, 0, WB_ALU, 0, 0, 0, ALU_SLTU);
        check_ctrl(OP_RTYPE, 3'b100, 1'b0, 1, 0, 0, ALU_SRC_A_RS1, 0, WB_ALU, 0, 0, 0, ALU_XOR);
        check_ctrl(OP_RTYPE, 3'b101, 1'b0, 1, 0, 0, ALU_SRC_A_RS1, 0, WB_ALU, 0, 0, 0, ALU_SRL);
        check_ctrl(OP_RTYPE, 3'b101, 1'b1, 1, 0, 0, ALU_SRC_A_RS1, 0, WB_ALU, 0, 0, 0, ALU_SRA);
        check_ctrl(OP_RTYPE, 3'b110, 1'b0, 1, 0, 0, ALU_SRC_A_RS1, 0, WB_ALU, 0, 0, 0, ALU_OR);
        check_ctrl(OP_RTYPE, 3'b111, 1'b0, 1, 0, 0, ALU_SRC_A_RS1, 0, WB_ALU, 0, 0, 0, ALU_AND);

        // I-type (10 checks: includes addi with funct7_5=1)
        check_ctrl(OP_ITYPE, 3'b000, 1'b0, 1, 0, 0, ALU_SRC_A_RS1, 1, WB_ALU, 0, 0, 0, ALU_ADD);
        check_ctrl(OP_ITYPE, 3'b000, 1'b1, 1, 0, 0, ALU_SRC_A_RS1, 1, WB_ALU, 0, 0, 0, ALU_ADD);
        check_ctrl(OP_ITYPE, 3'b001, 1'b0, 1, 0, 0, ALU_SRC_A_RS1, 1, WB_ALU, 0, 0, 0, ALU_SLL);
        check_ctrl(OP_ITYPE, 3'b010, 1'b0, 1, 0, 0, ALU_SRC_A_RS1, 1, WB_ALU, 0, 0, 0, ALU_SLT);
        check_ctrl(OP_ITYPE, 3'b011, 1'b0, 1, 0, 0, ALU_SRC_A_RS1, 1, WB_ALU, 0, 0, 0, ALU_SLTU);
        check_ctrl(OP_ITYPE, 3'b100, 1'b0, 1, 0, 0, ALU_SRC_A_RS1, 1, WB_ALU, 0, 0, 0, ALU_XOR);
        check_ctrl(OP_ITYPE, 3'b101, 1'b0, 1, 0, 0, ALU_SRC_A_RS1, 1, WB_ALU, 0, 0, 0, ALU_SRL);
        check_ctrl(OP_ITYPE, 3'b101, 1'b1, 1, 0, 0, ALU_SRC_A_RS1, 1, WB_ALU, 0, 0, 0, ALU_SRA);
        check_ctrl(OP_ITYPE, 3'b110, 1'b0, 1, 0, 0, ALU_SRC_A_RS1, 1, WB_ALU, 0, 0, 0, ALU_OR);
        check_ctrl(OP_ITYPE, 3'b111, 1'b0, 1, 0, 0, ALU_SRC_A_RS1, 1, WB_ALU, 0, 0, 0, ALU_AND);

        // Load & Store
        check_ctrl(OP_LOAD,  3'b010, 1'b0, 1, 1, 0, ALU_SRC_A_RS1, 1, WB_MEM, 0, 0, 0, ALU_ADD);
        check_ctrl(OP_STORE, 3'b010, 1'b0, 0, 0, 1, ALU_SRC_A_RS1, 1, WB_ALU, 0, 0, 0, ALU_ADD);

        // Branches (all 6)
        check_ctrl(OP_BRANCH, 3'b000, 1'b0, 0, 0, 0, ALU_SRC_A_RS1, 0, WB_ALU, 1, 0, 0, ALU_SUB);
        check_ctrl(OP_BRANCH, 3'b001, 1'b0, 0, 0, 0, ALU_SRC_A_RS1, 0, WB_ALU, 1, 0, 0, ALU_SUB);
        check_ctrl(OP_BRANCH, 3'b100, 1'b0, 0, 0, 0, ALU_SRC_A_RS1, 0, WB_ALU, 1, 0, 0, ALU_SLT);
        check_ctrl(OP_BRANCH, 3'b101, 1'b0, 0, 0, 0, ALU_SRC_A_RS1, 0, WB_ALU, 1, 0, 0, ALU_SLT);
        check_ctrl(OP_BRANCH, 3'b110, 1'b0, 0, 0, 0, ALU_SRC_A_RS1, 0, WB_ALU, 1, 0, 0, ALU_SLTU);
        check_ctrl(OP_BRANCH, 3'b111, 1'b0, 0, 0, 0, ALU_SRC_A_RS1, 0, WB_ALU, 1, 0, 0, ALU_SLTU);

        // Jumps & Upper Immediates
        check_ctrl(OP_JAL,   3'b000, 1'b0, 1, 0, 0, ALU_SRC_A_RS1,  0, WB_PC4, 0, 1, 0, ALU_ADD);
        check_ctrl(OP_JALR,  3'b000, 1'b0, 1, 0, 0, ALU_SRC_A_RS1,  1, WB_PC4, 0, 1, 1, ALU_ADD);
        check_ctrl(OP_LUI,   3'b000, 1'b0, 1, 0, 0, ALU_SRC_A_ZERO, 1, WB_ALU, 0, 0, 0, ALU_ADD);
        check_ctrl(OP_AUIPC, 3'b000, 1'b0, 1, 0, 0, ALU_SRC_A_PC,   1, WB_ALU, 0, 0, 0, ALU_ADD);

        // Illegal opcode (must disable all writes and branches)
        check_ctrl(7'b1111111, 3'b000, 1'b0, 0, 0, 0, ALU_SRC_A_RS1, 0, WB_ALU, 0, 0, 0, ALU_ADD);

        $display("============================================");
        $display("CONTROL TEST SUMMARY: %0d passed, %0d failed", pass_count, fail_count);
        $display("============================================");

        if (fail_count != 0)
            $fatal(1, "tb_control failed with %0d errors.", fail_count);

        $finish;
    end

endmodule
