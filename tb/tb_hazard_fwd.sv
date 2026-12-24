`timescale 1ns/1ps

module tb_hazard_fwd;

    // Forwarding unit signals
    logic [4:0] ex_rs1, ex_rs2, mem_rd, wb_rd;
    logic       mem_reg_write, wb_reg_write;
    logic [1:0] fwd_a_on, fwd_b_on;
    logic [1:0] fwd_a_off, fwd_b_off;

    // Hazard unit signals
    logic [4:0] id_rs1, id_rs2, ex_rd, h_mem_rd;
    logic       id_uses_rs1, id_uses_rs2;
    logic       ex_mem_read, ex_reg_write, h_mem_reg_write, ex_pc_redirect;
    logic       stall_if_on,  stall_id_on,  flush_id_on,  flush_ex_on;
    logic       stall_if_off, stall_id_off, flush_id_off, flush_ex_off;

    int pass_count = 0;
    int fail_count = 0;

    forwarding_unit #(.ENABLE_FWD(1'b1)) u_fwd_on (
        .ex_rs1(ex_rs1), .ex_rs2(ex_rs2),
        .mem_rd(mem_rd), .mem_reg_write(mem_reg_write),
        .wb_rd(wb_rd),   .wb_reg_write(wb_reg_write),
        .fwd_a(fwd_a_on), .fwd_b(fwd_b_on)
    );

    forwarding_unit #(.ENABLE_FWD(1'b0)) u_fwd_off (
        .ex_rs1(ex_rs1), .ex_rs2(ex_rs2),
        .mem_rd(mem_rd), .mem_reg_write(mem_reg_write),
        .wb_rd(wb_rd),   .wb_reg_write(wb_reg_write),
        .fwd_a(fwd_a_off), .fwd_b(fwd_b_off)
    );

    hazard_unit #(.ENABLE_FWD(1'b1)) u_haz_on (
        .id_rs1(id_rs1), .id_rs2(id_rs2),
        .id_uses_rs1(id_uses_rs1), .id_uses_rs2(id_uses_rs2),
        .ex_rd(ex_rd), .ex_mem_read(ex_mem_read), .ex_reg_write(ex_reg_write),
        .mem_rd(h_mem_rd), .mem_reg_write(h_mem_reg_write),
        .ex_pc_redirect(ex_pc_redirect),
        .stall_if(stall_if_on), .stall_id(stall_id_on),
        .flush_id(flush_id_on), .flush_ex(flush_ex_on)
    );

    hazard_unit #(.ENABLE_FWD(1'b0)) u_haz_off (
        .id_rs1(id_rs1), .id_rs2(id_rs2),
        .id_uses_rs1(id_uses_rs1), .id_uses_rs2(id_uses_rs2),
        .ex_rd(ex_rd), .ex_mem_read(ex_mem_read), .ex_reg_write(ex_reg_write),
        .mem_rd(h_mem_rd), .mem_reg_write(h_mem_reg_write),
        .ex_pc_redirect(ex_pc_redirect),
        .stall_if(stall_if_off), .stall_id(stall_id_off),
        .flush_id(flush_id_off), .flush_ex(flush_ex_off)
    );

    task automatic check_fwd(
        input string name,
        input logic [1:0] exp_a_on, input logic [1:0] exp_b_on
    );
        #1;
        if (fwd_a_on !== exp_a_on || fwd_b_on !== exp_b_on ||
            fwd_a_off !== 2'b00   || fwd_b_off !== 2'b00) begin
            $display("FAIL [%s]: on=(%b,%b) exp=(%b,%b) off=(%b,%b)",
                     name, fwd_a_on, fwd_b_on, exp_a_on, exp_b_on, fwd_a_off, fwd_b_off);
            fail_count++;
        end else begin
            pass_count++;
        end
    endtask

    task automatic check_haz(
        input string name,
        input logic [3:0] exp_on,  // {stall_if, stall_id, flush_id, flush_ex}
        input logic [3:0] exp_off
    );
        logic [3:0] got_on, got_off;
        #1;
        got_on  = {stall_if_on,  stall_id_on,  flush_id_on,  flush_ex_on};
        got_off = {stall_if_off, stall_id_off, flush_id_off, flush_ex_off};
        if (got_on !== exp_on || got_off !== exp_off) begin
            $display("FAIL [%s]: on=%b (exp %b) | off=%b (exp %b)",
                     name, got_on, exp_on, got_off, exp_off);
            fail_count++;
        end else begin
            pass_count++;
        end
    endtask

    initial begin
        // --- Forwarding unit tests ---
        ex_rs1 = 5'd1; ex_rs2 = 5'd2;
        mem_rd = 5'd3; mem_reg_write = 1'b1;
        wb_rd  = 5'd4; wb_reg_write  = 1'b1;
        check_fwd("no_hazard", 2'b00, 2'b00);

        mem_rd = 5'd1; wb_rd = 5'd2;
        check_fwd("ex_mem_a_and_mem_wb_b", 2'b10, 2'b01);

        mem_rd = 5'd1; wb_rd = 5'd1;
        check_fwd("double_hazard_priority", 2'b10, 2'b00);

        ex_rs1 = 5'd0; ex_rs2 = 5'd0; mem_rd = 5'd0; wb_rd = 5'd0;
        check_fwd("x0_never_forwards", 2'b00, 2'b00);

        ex_rs1 = 5'd5; ex_rs2 = 5'd6; mem_rd = 5'd5; wb_rd = 5'd6;
        mem_reg_write = 1'b0; wb_reg_write = 1'b0;
        check_fwd("reg_write_disabled", 2'b00, 2'b00);

        // --- Hazard unit tests ({stall_if, stall_id, flush_id, flush_ex}) ---
        id_rs1 = 5'd1; id_rs2 = 5'd2;
        id_uses_rs1 = 1'b1; id_uses_rs2 = 1'b1;
        ex_rd = 5'd3; ex_mem_read = 1'b0; ex_reg_write = 1'b1;
        h_mem_rd = 5'd4; h_mem_reg_write = 1'b1;
        ex_pc_redirect = 1'b0;
        check_haz("clean_flow", 4'b0000, 4'b0000);

        // Load-use hazard: stalls in BOTH modes
        ex_rd = 5'd1; ex_mem_read = 1'b1; ex_reg_write = 1'b1;
        check_haz("load_use_stall", 4'b1101, 4'b1101);

        // ALU RAW hazard in EX: no stall with FWD, stalls in Stall-Only
        ex_mem_read = 1'b0; ex_reg_write = 1'b1;
        check_haz("ex_alu_raw", 4'b0000, 4'b1101);

        // RAW hazard in MEM: no stall with FWD, stalls in Stall-Only
        ex_rd = 5'd9; h_mem_rd = 5'd2; h_mem_reg_write = 1'b1;
        check_haz("mem_raw", 4'b0000, 4'b1101);

        // False hazard (LUI/JAL does not read rs1/rs2): no stall in either mode
        ex_rd = 5'd1; ex_mem_read = 1'b1;
        id_uses_rs1 = 1'b0; id_uses_rs2 = 1'b0;
        check_haz("unused_rs_no_stall", 4'b0000, 4'b0000);

        // x0 guard: no stall even if ex_rd == id_rs1 == 0
        id_rs1 = 5'd0; ex_rd = 5'd0; id_uses_rs1 = 1'b1;
        check_haz("x0_no_stall", 4'b0000, 4'b0000);

        // Branch redirect beats load-use stall in ID
        id_rs1 = 5'd1; ex_rd = 5'd1; ex_mem_read = 1'b1; ex_pc_redirect = 1'b1;
        check_haz("redirect_beats_stall", 4'b0011, 4'b0011);

        $display("============================================");
        $display("HAZARD & FWD SUMMARY: %0d passed, %0d failed", pass_count, fail_count);
        $display("============================================");
        if (fail_count != 0) $fatal(1, "tb_hazard_fwd failed");
        $finish;
    end

endmodule