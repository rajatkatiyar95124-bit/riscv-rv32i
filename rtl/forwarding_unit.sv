module forwarding_unit #(
    parameter bit ENABLE_FWD = 1'b1
) (
    input  logic [4:0] ex_rs1,
    input  logic [4:0] ex_rs2,
    input  logic [4:0] mem_rd,
    input  logic       mem_reg_write,
    input  logic [4:0] wb_rd,
    input  logic       wb_reg_write,
    output logic [1:0] fwd_a, // 2'b00: ID/EX, 2'b10: EX/MEM, 2'b01: MEM/WB
    output logic [1:0] fwd_b
);

    always_comb begin
        fwd_a = 2'b00;
        fwd_b = 2'b00;

        if (ENABLE_FWD) begin
            // Operand A (rs1): EX/MEM has higher priority than MEM/WB
            if (mem_reg_write && (mem_rd != 5'd0) && (mem_rd == ex_rs1)) begin
                fwd_a = 2'b10;
            end else if (wb_reg_write && (wb_rd != 5'd0) && (wb_rd == ex_rs1)) begin
                fwd_a = 2'b01;
            end

            // Operand B (rs2): EX/MEM has higher priority than MEM/WB
            if (mem_reg_write && (mem_rd != 5'd0) && (mem_rd == ex_rs2)) begin
                fwd_b = 2'b10;
            end else if (wb_reg_write && (wb_rd != 5'd0) && (wb_rd == ex_rs2)) begin
                fwd_b = 2'b01;
            end
        end
    end

endmodule
