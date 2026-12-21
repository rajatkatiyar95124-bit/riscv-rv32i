`timescale 1ns/1ps
`include "riscv_defs.svh"

module tb_imm_gen;

    logic [31:0] instr;
    logic [31:0] imm;

    int pass_count = 0;
    int fail_count = 0;
    int i;
    logic [31:0] r_instr;
    logic [6:0]  r_op;

    imm_gen dut (
        .instr (instr),
        .imm   (imm)
    );

    task check_imm(
        input logic [31:0] in_instr,
        input logic [31:0] exp_imm
    );
        begin
            instr = in_instr;
            #1;
            if (imm !== exp_imm) begin
                $display("FAIL: instr=0x%08h (op=%b) | got imm=0x%08h | exp imm=0x%08h",
                         in_instr, in_instr[6:0], imm, exp_imm);
                fail_count++;
            end else begin
                pass_count++;
            end
        end
    endtask

    function logic [31:0] golden_imm(input logic [31:0] ins);
        case (ins[6:0])
            OP_ITYPE, OP_LOAD, OP_JALR:
                golden_imm = {{20{ins[31]}}, ins[31:20]};
            OP_STORE:
                golden_imm = {{20{ins[31]}}, ins[31:25], ins[11:7]};
            OP_BRANCH:
                golden_imm = {{19{ins[31]}}, ins[31], ins[7], ins[30:25], ins[11:8], 1'b0};
            OP_LUI, OP_AUIPC:
                golden_imm = {ins[31:12], 12'd0};
            OP_JAL:
                golden_imm = {{11{ins[31]}}, ins[31], ins[19:12], ins[20], ins[30:21], 1'b0};
            default:
                golden_imm = 32'd0;
        endcase
    endfunction

    function logic [31:0] pack_i(input logic [11:0] val, input logic [6:0] op);
        pack_i = {val, 5'd1, 3'b000, 5'd2, op};
    endfunction

    function logic [31:0] pack_s(input logic [11:0] val);
        pack_s = {val[11:5], 5'd3, 5'd2, 3'b010, val[4:0], OP_STORE};
    endfunction

    function logic [31:0] pack_b(input logic [12:0] val);
        pack_b = {val[12], val[10:5], 5'd2, 5'd1, 3'b000, val[4:1], val[11], OP_BRANCH};
    endfunction

    function logic [31:0] pack_u(input logic [19:0] val, input logic [6:0] op);
        pack_u = {val, 5'd1, op};
    endfunction

    function logic [31:0] pack_j(input logic [20:0] val);
        pack_j = {val[20], val[10:1], val[11], val[19:12], 5'd1, OP_JAL};
    endfunction

    initial begin
        $dumpfile("sim/imm_gen.vcd");
        $dumpvars(0, tb_imm_gen);

        // I-type: OP_ITYPE, OP_LOAD, OP_JALR
        check_imm(pack_i(12'h005, OP_ITYPE), 32'h0000_0005);
        check_imm(pack_i(12'hFFF, OP_ITYPE), 32'hFFFF_FFFF);
        check_imm(pack_i(12'h7FF, OP_LOAD),  32'h0000_07FF);
        check_imm(pack_i(12'h800, OP_JALR),  32'hFFFF_F800);

        // S-type: OP_STORE
        check_imm(pack_s(12'h010), 32'h0000_0010);
        check_imm(pack_s(12'hFFC), 32'hFFFF_FFFC);

        // B-type: OP_BRANCH
        check_imm(pack_b(13'h000C), 32'h0000_000C);
        check_imm(pack_b(13'h1FF8), 32'hFFFF_FFF8);
        check_imm(pack_b(13'h0800), 32'h0000_0800);

        // U-type: OP_LUI, OP_AUIPC
        check_imm(pack_u(20'h12345, OP_LUI),   32'h1234_5000);
        check_imm(pack_u(20'hABCDE, OP_AUIPC), 32'hABCD_E000);

        // J-type: OP_JAL
        check_imm(pack_j(21'h000014), 32'h0000_0014);
        check_imm(pack_j(21'h1FFFFC), 32'hFFFF_FFFC);
        check_imm(pack_j(21'h0FF800), 32'h000F_F800);

        // R-type and unknown opcode must output 0
        check_imm({7'b0000000, 5'd2, 5'd1, 3'b000, 5'd3, OP_RTYPE}, 32'd0);
        check_imm(32'hFFFF_FF7F, 32'd0);

        // Randomized tests (300 vectors across all opcodes)
        for (i = 0; i < 300; i = i + 1) begin
            r_instr = $urandom;
            case ($urandom % 9)
                0: r_op = OP_RTYPE;
                1: r_op = OP_ITYPE;
                2: r_op = OP_LOAD;
                3: r_op = OP_STORE;
                4: r_op = OP_BRANCH;
                5: r_op = OP_JAL;
                6: r_op = OP_JALR;
                7: r_op = OP_LUI;
                default: r_op = OP_AUIPC;
            endcase
            r_instr[6:0] = r_op;
            check_imm(r_instr, golden_imm(r_instr));
        end

        $display("============================================");
        $display("IMM_GEN TEST SUMMARY: %0d passed, %0d failed", pass_count, fail_count);
        $display("============================================");

        if (fail_count != 0)
            $fatal(1, "tb_imm_gen failed with %0d errors.", fail_count);

        $finish;
    end

endmodule
