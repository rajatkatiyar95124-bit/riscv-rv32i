`timescale 1ns/1ps
`include "riscv_defs.svh"

module tb_alu;

    logic [31:0] a;
    logic [31:0] b;
    logic [3:0]  alu_op;
    logic [31:0] result;
    logic        zero;

    int pass_count = 0;
    int fail_count = 0;

    alu dut (
        .a      (a),
        .b      (b),
        .alu_op (alu_op),
        .result (result),
        .zero   (zero)
    );

    task check_alu(
        input logic [31:0] in_a,
        input logic [31:0] in_b,
        input logic [3:0]  in_op,
        input logic [31:0] exp_res
    );
        logic exp_zero;
        begin
            a      = in_a;
            b      = in_b;
            alu_op = in_op;
            #1; // Wait 1ns for combinational logic to settle

            exp_zero = (exp_res == 32'd0);

            if (result !== exp_res || zero !== exp_zero) begin
                $display("FAIL: op=%b a=0x%08h b=0x%08h | got res=0x%08h zero=%b | exp res=0x%08h zero=%b",
                         in_op, in_a, in_b, result, zero, exp_res, exp_zero);
                fail_count++;
            end else begin
                pass_count++;
            end
        end
    endtask

    function logic [31:0] golden_alu(
        input logic [31:0] in_a,
        input logic [31:0] in_b,
        input logic [3:0]  in_op
    );
        case (in_op)
            ALU_ADD:  golden_alu = in_a + in_b;
            ALU_SUB:  golden_alu = in_a - in_b;
            ALU_SLL:  golden_alu = in_a << in_b[4:0];
            ALU_SLT:  golden_alu = ($signed(in_a) < $signed(in_b)) ? 32'd1 : 32'd0;
            ALU_SLTU: golden_alu = (in_a < in_b) ? 32'd1 : 32'd0;
            ALU_XOR:  golden_alu = in_a ^ in_b;
            ALU_SRL:  golden_alu = in_a >> in_b[4:0];
            ALU_SRA:  golden_alu = $signed(in_a) >>> in_b[4:0];
            ALU_OR:   golden_alu = in_a | in_b;
            ALU_AND:  golden_alu = in_a & in_b;
            default:  golden_alu = 32'd0;
        endcase
    endfunction

    initial begin
        $dumpfile("sim/alu.vcd");
        $dumpvars(0, tb_alu);

        // --- Directed Edge-Case Tests ---
        check_alu(32'd10,        32'd25,        ALU_ADD,  32'd35);
        check_alu(32'hFFFF_FFFF, 32'd1,         ALU_ADD,  32'd0);

        check_alu(32'd42,        32'd42,        ALU_SUB,  32'd0);
        check_alu(32'd0,         32'd1,         ALU_SUB,  32'hFFFF_FFFF);

        check_alu(32'h0000_0001, 32'h0000_0021, ALU_SLL,  32'h0000_0002);
        check_alu(32'h8000_0000, 32'd4,         ALU_SRL,  32'h0800_0000);
        check_alu(32'h8000_0000, 32'd4,         ALU_SRA,  32'hF800_0000);
        check_alu(32'h4000_0000, 32'd4,         ALU_SRA,  32'h0400_0000);

        check_alu(32'hFFFF_FFFF, 32'd1,         ALU_SLT,  32'd1);
        check_alu(32'hFFFF_FFFF, 32'd1,         ALU_SLTU, 32'd0);
        check_alu(32'h8000_0000, 32'h7FFF_FFFF, ALU_SLT,  32'd1);
        check_alu(32'h8000_0000, 32'h7FFF_FFFF, ALU_SLTU, 32'd0);

        check_alu(32'hF0F0_AA55, 32'h0FF0_55AA, ALU_XOR,  32'hFF00_FFFF);
        check_alu(32'hF0F0_0000, 32'h0000_0F0F, ALU_OR,   32'hF0F0_0F0F);
        check_alu(32'hF0F0_AA55, 32'h0FF0_00FF, ALU_AND,  32'h00F0_0055);

        check_alu(32'h1234_5678, 32'h8765_4321, 4'b1111,  32'd0);

        // --- Randomized Tests (500 vectors) ---
        for (int i = 0; i < 500; i++) begin
            logic [31:0] ra, rb;
            logic [3:0]  rop;
            ra  = $urandom;
            rb  = $urandom;
            rop = $urandom % 10;
            check_alu(ra, rb, rop, golden_alu(ra, rb, rop));
        end

        $display("========================================");
        $display("ALU TEST SUMMARY: %0d passed, %0d failed", pass_count, fail_count);
        $display("========================================");

        if (fail_count != 0)
            $fatal(1, "tb_alu failed with %0d errors.", fail_count);

        $finish;
    end

endmodule
