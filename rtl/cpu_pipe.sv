`include "riscv_defs.svh"

module cpu_pipe #(
    parameter     IMEM_FILE  = "",
    parameter bit ENABLE_FWD = 1'b1
) (
    input  logic        clk,
    input  logic        rst,
    output logic [31:0] debug_pc,
    output logic [31:0] debug_wb_data,
    output logic        debug_retire,
    output logic        debug_stall,
    output logic        debug_flush
);

    // =========================================================================
    // Hazard & Forwarding Control Wires
    // =========================================================================
    logic       stall_if, stall_id, flush_id, flush_ex;
    logic [1:0] fwd_a, fwd_b;

    // =========================================================================
    // IF Stage
    // =========================================================================
    logic [31:0] if_pc, if_pc_next, if_pc_plus4, if_instr;
    logic        ex_pc_redirect;
    logic [31:0] ex_redirect_pc;

    assign if_pc_plus4 = if_pc + 32'd4;
    assign if_pc_next  = ex_pc_redirect ? ex_redirect_pc : if_pc_plus4;

    always_ff @(posedge clk) begin
        if (rst)
            if_pc <= 32'd0;
        else if (!stall_if)
            if_pc <= if_pc_next;
    end

    imem #(
        .INIT_FILE (IMEM_FILE)
    ) u_imem (
        .addr  (if_pc),
        .instr (if_instr)
    );

    // =========================================================================
    // IF/ID Pipeline Register
    // =========================================================================
    logic [31:0] id_pc, id_pc_plus4, id_instr;
    logic        id_valid;

    always_ff @(posedge clk) begin
        if (rst || flush_id) begin
            id_pc       <= 32'd0;
            id_pc_plus4 <= 32'd0;
            id_instr    <= 32'h0000_0013; // NOP (addi x0, x0, 0)
            id_valid    <= 1'b0;
        end else if (!stall_id) begin
            id_pc       <= if_pc;
            id_pc_plus4 <= if_pc_plus4;
            id_instr    <= if_instr;
            id_valid    <= 1'b1;
        end
    end

    // =========================================================================
    // ID Stage
    // =========================================================================
    logic [6:0]  id_opcode;
    logic [4:0]  id_rd, id_rs1, id_rs2;
    logic [2:0]  id_funct3;
    logic        id_funct7_5;

    logic        id_reg_write, id_mem_read, id_mem_write;
    logic [1:0]  id_alu_src_a, id_wb_src, id_alu_op_type;
    logic        id_alu_src_b, id_branch, id_jump, id_jalr;
    logic [3:0]  id_alu_op;
    logic [31:0] id_imm;

    logic [31:0] rf_rs1_data, rf_rs2_data;
    logic [31:0] id_rs1_data, id_rs2_data;
    logic        id_uses_rs1, id_uses_rs2;

    // WB signals declared early for regfile write + WB-to-ID bypass
    logic [4:0]  wb_rd;
    logic        wb_reg_write;
    logic [31:0] wb_data;

    assign id_opcode   = id_instr[6:0];
    assign id_rd       = id_instr[11:7];
    assign id_funct3   = id_instr[14:12];
    assign id_rs1      = id_instr[19:15];
    assign id_rs2      = id_instr[24:20];
    assign id_funct7_5 = id_instr[30];

    control u_control (
        .opcode      (id_opcode),
        .reg_write   (id_reg_write),
        .mem_read    (id_mem_read),
        .mem_write   (id_mem_write),
        .alu_src_a   (id_alu_src_a),
        .alu_src_b   (id_alu_src_b),
        .wb_src      (id_wb_src),
        .branch      (id_branch),
        .jump        (id_jump),
        .jalr        (id_jalr),
        .alu_op_type (id_alu_op_type)
    );

    alu_control u_alu_control (
        .alu_op_type (id_alu_op_type),
        .funct3      (id_funct3),
        .funct7_5    (id_funct7_5),
        .alu_op      (id_alu_op)
    );

    imm_gen u_imm_gen (
        .instr (id_instr),
        .imm   (id_imm)
    );

    regfile u_regfile (
        .clk      (clk),
        .rst      (rst),
        .we       (wb_reg_write),
        .rs1_addr (id_rs1),
        .rs2_addr (id_rs2),
        .rd_addr  (wb_rd),
        .rd_data  (wb_data),
        .rs1_data (rf_rs1_data),
        .rs2_data (rf_rs2_data)
    );

    // Same-cycle WB-to-ID register bypass
    assign id_rs1_data = (wb_reg_write && (wb_rd != 5'd0) && (wb_rd == id_rs1)) ? wb_data : rf_rs1_data;
    assign id_rs2_data = (wb_reg_write && (wb_rd != 5'd0) && (wb_rd == id_rs2)) ? wb_data : rf_rs2_data;

    // Exact operand usage flags (prevents false stalls on LUI/AUIPC/JAL)
    assign id_uses_rs1 = id_valid &&
                         ((id_alu_src_a == ALU_SRC_A_RS1) || id_jalr || id_branch || id_mem_read || id_mem_write);
    assign id_uses_rs2 = id_valid &&
                         ((id_reg_write && !id_alu_src_b && !id_jump) || id_mem_write || id_branch);

    // =========================================================================
    // ID/EX Pipeline Register
    // =========================================================================
    logic [31:0] ex_pc, ex_pc_plus4, ex_rs1_data, ex_rs2_data, ex_imm;
    logic [4:0]  ex_rs1, ex_rs2, ex_rd;
    logic [2:0]  ex_funct3;
    logic [3:0]  ex_alu_op;
    logic [1:0]  ex_alu_src_a, ex_wb_src;
    logic        ex_alu_src_b, ex_reg_write, ex_mem_read, ex_mem_write;
    logic        ex_branch, ex_jump, ex_jalr, ex_valid;

    always_ff @(posedge clk) begin
        if (rst || flush_ex) begin
            ex_pc        <= 32'd0;
            ex_pc_plus4  <= 32'd0;
            ex_rs1_data  <= 32'd0;
            ex_rs2_data  <= 32'd0;
            ex_imm       <= 32'd0;
            ex_rs1       <= 5'd0;
            ex_rs2       <= 5'd0;
            ex_rd        <= 5'd0;
            ex_funct3    <= 3'd0;
            ex_alu_op    <= ALU_ADD;
            ex_alu_src_a <= ALU_SRC_A_RS1;
            ex_alu_src_b <= 1'b0;
            ex_wb_src    <= WB_ALU;
            ex_reg_write <= 1'b0;
            ex_mem_read  <= 1'b0;
            ex_mem_write <= 1'b0;
            ex_branch    <= 1'b0;
            ex_jump      <= 1'b0;
            ex_jalr      <= 1'b0;
            ex_valid     <= 1'b0;
        end else begin
            ex_pc        <= id_pc;
            ex_pc_plus4  <= id_pc_plus4;
            ex_rs1_data  <= id_rs1_data;
            ex_rs2_data  <= id_rs2_data;
            ex_imm       <= id_imm;
            ex_rs1       <= id_rs1;
            ex_rs2       <= id_rs2;
            ex_rd        <= id_rd;
            ex_funct3    <= id_funct3;
            ex_alu_op    <= id_alu_op;
            ex_alu_src_a <= id_alu_src_a;
            ex_alu_src_b <= id_alu_src_b;
            ex_wb_src    <= id_wb_src;
            ex_reg_write <= id_reg_write & id_valid;
            ex_mem_read  <= id_mem_read  & id_valid;
            ex_mem_write <= id_mem_write & id_valid;
            ex_branch    <= id_branch    & id_valid;
            ex_jump      <= id_jump      & id_valid;
            ex_jalr      <= id_jalr      & id_valid;
            ex_valid     <= id_valid;
        end
    end

    // =========================================================================
    // EX Stage
    // =========================================================================
    logic [31:0] mem_fwd_data;
    logic [4:0]  mem_rd;
    logic        mem_reg_write;

    logic [31:0] ex_rs1_fwd, ex_rs2_fwd;
    logic [31:0] ex_alu_a, ex_alu_b, ex_alu_result;
    logic        ex_alu_zero, ex_branch_cond, ex_branch_taken;
    logic [31:0] ex_pc_target;

    forwarding_unit #(
        .ENABLE_FWD (ENABLE_FWD)
    ) u_fwd (
        .ex_rs1        (ex_rs1),
        .ex_rs2        (ex_rs2),
        .mem_rd        (mem_rd),
        .mem_reg_write (mem_reg_write),
        .wb_rd         (wb_rd),
        .wb_reg_write  (wb_reg_write),
        .fwd_a         (fwd_a),
        .fwd_b         (fwd_b)
    );

    always_comb begin
        case (fwd_a)
            2'b10:   ex_rs1_fwd = mem_fwd_data;
            2'b01:   ex_rs1_fwd = wb_data;
            default: ex_rs1_fwd = ex_rs1_data;
        endcase
        case (fwd_b)
            2'b10:   ex_rs2_fwd = mem_fwd_data;
            2'b01:   ex_rs2_fwd = wb_data;
            default: ex_rs2_fwd = ex_rs2_data;
        endcase
    end

    always_comb begin
        case (ex_alu_src_a)
            ALU_SRC_A_RS1:  ex_alu_a = ex_rs1_fwd;
            ALU_SRC_A_PC:   ex_alu_a = ex_pc;
            ALU_SRC_A_ZERO: ex_alu_a = 32'd0;
            default:        ex_alu_a = ex_rs1_fwd;
        endcase
    end

    assign ex_alu_b = ex_alu_src_b ? ex_imm : ex_rs2_fwd;

    alu u_alu (
        .a      (ex_alu_a),
        .b      (ex_alu_b),
        .alu_op (ex_alu_op),
        .result (ex_alu_result),
        .zero   (ex_alu_zero)
    );

    always_comb begin
        case (ex_funct3)
            3'b000:  ex_branch_cond = ex_alu_zero;      // beq
            3'b001:  ex_branch_cond = ~ex_alu_zero;     // bne
            3'b100:  ex_branch_cond = ex_alu_result[0]; // blt
            3'b101:  ex_branch_cond = ~ex_alu_result[0];// bge
            3'b110:  ex_branch_cond = ex_alu_result[0]; // bltu
            3'b111:  ex_branch_cond = ~ex_alu_result[0];// bgeu
            default: ex_branch_cond = 1'b0;
        endcase
    end

    assign ex_branch_taken = ex_branch & ex_branch_cond;
    assign ex_pc_redirect  = ex_branch_taken || ex_jump || ex_jalr;
    assign ex_pc_target    = ex_pc + ex_imm;
    assign ex_redirect_pc  = ex_jalr ? {ex_alu_result[31:1], 1'b0} : ex_pc_target;

    hazard_unit #(
        .ENABLE_FWD (ENABLE_FWD)
    ) u_hazard (
        .id_rs1         (id_rs1),
        .id_rs2         (id_rs2),
        .id_uses_rs1    (id_uses_rs1),
        .id_uses_rs2    (id_uses_rs2),
        .ex_rd          (ex_rd),
        .ex_mem_read    (ex_mem_read),
        .ex_reg_write   (ex_reg_write),
        .mem_rd         (mem_rd),
        .mem_reg_write  (mem_reg_write),
        .ex_pc_redirect (ex_pc_redirect),
        .stall_if       (stall_if),
        .stall_id       (stall_id),
        .flush_id       (flush_id),
        .flush_ex       (flush_ex)
    );

    // =========================================================================
    // EX/MEM Pipeline Register
    // =========================================================================
    logic [31:0] mem_pc, mem_pc_plus4, mem_alu_result, mem_rs2_data;
    logic [2:0]  mem_funct3;
    logic [1:0]  mem_wb_src;
    logic        mem_mem_write, mem_valid;

    always_ff @(posedge clk) begin
        if (rst) begin
            mem_pc         <= 32'd0;
            mem_pc_plus4   <= 32'd0;
            mem_alu_result <= 32'd0;
            mem_rs2_data   <= 32'd0;
            mem_rd         <= 5'd0;
            mem_funct3     <= 3'd0;
            mem_wb_src     <= WB_ALU;
            mem_reg_write  <= 1'b0;
            mem_mem_write  <= 1'b0;
            mem_valid      <= 1'b0;
        end else begin
            mem_pc         <= ex_pc;
            mem_pc_plus4   <= ex_pc_plus4;
            mem_alu_result <= ex_alu_result;
            mem_rs2_data   <= ex_rs2_fwd; // Forwarded store data
            mem_rd         <= ex_rd;
            mem_funct3     <= ex_funct3;
            mem_wb_src     <= ex_wb_src;
            mem_reg_write  <= ex_reg_write;
            mem_mem_write  <= ex_mem_write;
            mem_valid      <= ex_valid;
        end
    end

    // =========================================================================
    // MEM Stage
    // =========================================================================
    logic [31:0] mem_dmem_rdata;

    assign mem_fwd_data = (mem_wb_src == WB_PC4) ? mem_pc_plus4 : mem_alu_result;

    dmem u_dmem (
        .clk       (clk),
        .mem_write (mem_mem_write),
        .funct3    (mem_funct3),
        .addr      (mem_alu_result),
        .wdata     (mem_rs2_data),
        .rdata     (mem_dmem_rdata)
    );

    // =========================================================================
    // MEM/WB Pipeline Register
    // =========================================================================
    logic [31:0] wb_pc, wb_pc_plus4, wb_alu_result, wb_dmem_rdata;
    logic [1:0]  wb_wb_src;
    logic        wb_valid;

    always_ff @(posedge clk) begin
        if (rst) begin
            wb_pc         <= 32'd0;
            wb_pc_plus4   <= 32'd0;
            wb_alu_result <= 32'd0;
            wb_dmem_rdata <= 32'd0;
            wb_rd         <= 5'd0;
            wb_wb_src     <= WB_ALU;
            wb_reg_write  <= 1'b0;
            wb_valid      <= 1'b0;
        end else begin
            wb_pc         <= mem_pc;
            wb_pc_plus4   <= mem_pc_plus4;
            wb_alu_result <= mem_alu_result;
            wb_dmem_rdata <= mem_dmem_rdata;
            wb_rd         <= mem_rd;
            wb_wb_src     <= mem_wb_src;
            wb_reg_write  <= mem_reg_write;
            wb_valid      <= mem_valid;
        end
    end

    // =========================================================================
    // WB Stage
    // =========================================================================
    always_comb begin
        case (wb_wb_src)
            WB_ALU:  wb_data = wb_alu_result;
            WB_MEM:  wb_data = wb_dmem_rdata;
            WB_PC4:  wb_data = wb_pc_plus4;
            default: wb_data = wb_alu_result;
        endcase
    end

    assign debug_pc      = wb_pc;
    assign debug_wb_data = wb_data;
    assign debug_retire  = wb_valid;
    assign debug_stall   = stall_if;
    assign debug_flush   = flush_id;

endmodule
