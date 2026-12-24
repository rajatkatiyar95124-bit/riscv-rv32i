module hazard_unit #(
    parameter bit ENABLE_FWD = 1'b1
) (
    input  logic [4:0] id_rs1,
    input  logic [4:0] id_rs2,
    input  logic       id_uses_rs1,
    input  logic       id_uses_rs2,
    input  logic [4:0] ex_rd,
    input  logic       ex_mem_read,
    input  logic       ex_reg_write,
    input  logic [4:0] mem_rd,
    input  logic       mem_reg_write,
    input  logic       ex_pc_redirect,
    output logic       stall_if,
    output logic       stall_id,
    output logic       flush_id,
    output logic       flush_ex
);

    logic ex_rs1_match, ex_rs2_match;
    logic mem_rs1_match, mem_rs2_match;
    logic data_stall;

    always_comb begin
        ex_rs1_match  = id_uses_rs1 && (ex_rd  != 5'd0) && (ex_rd  == id_rs1);
        ex_rs2_match  = id_uses_rs2 && (ex_rd  != 5'd0) && (ex_rd  == id_rs2);
        mem_rs1_match = id_uses_rs1 && (mem_rd != 5'd0) && (mem_rd == id_rs1);
        mem_rs2_match = id_uses_rs2 && (mem_rd != 5'd0) && (mem_rd == id_rs2);

        if (ENABLE_FWD) begin
            // With forwarding: only a 1-cycle load-use hazard requires a stall
            data_stall = ex_mem_read && (ex_rs1_match || ex_rs2_match);
        end else begin
            // Stall-only baseline: stall on any RAW hazard in EX or MEM
            data_stall = (ex_reg_write  && (ex_rs1_match  || ex_rs2_match)) ||
                         (mem_reg_write && (mem_rs1_match || mem_rs2_match));
        end

        // Taken branch/jump in EX is older than ID, so redirect beats data_stall
        stall_if = data_stall && !ex_pc_redirect;
        stall_id = data_stall && !ex_pc_redirect;
        flush_id = ex_pc_redirect;
        flush_ex = ex_pc_redirect || data_stall;
    end

endmodule
