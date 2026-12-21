`include "riscv_defs.svh"

module imm_gen (
    input  logic [31:0] instr,
    output logic [31:0] imm
);

    logic [6:0] opcode;
    assign opcode = instr[6:0];

    always_comb begin
        imm = 32'd0; // Default for R-type or unrecognized opcodes

        case (opcode)
            // I-type: imm[11:0] = instr[31:20]
            OP_ITYPE,
            OP_LOAD,
            OP_JALR: begin
                imm = {{20{instr[31]}}, instr[31:20]};
            end

            // S-type: imm[11:5] = instr[31:25], imm[4:0] = instr[11:7]
            OP_STORE: begin
                imm = {{20{instr[31]}}, instr[31:25], instr[11:7]};
            end

            // B-type: imm[12|10:5|4:1|11] = instr[31|30:25|11:8|7], imm[0] = 0
            OP_BRANCH: begin
                imm = {{19{instr[31]}}, instr[31], instr[7], instr[30:25], instr[11:8], 1'b0};
            end

            // U-type: imm[31:12] = instr[31:12], imm[11:0] = 0
            OP_LUI,
            OP_AUIPC: begin
                imm = {instr[31:12], 12'd0};
            end

            // J-type: imm[20|10:1|11|19:12] = instr[31|30:21|20|19:12], imm[0] = 0
            OP_JAL: begin
                imm = {{11{instr[31]}}, instr[31], instr[19:12], instr[20], instr[30:21], 1'b0};
            end

            default: begin
                imm = 32'd0;
            end
        endcase
    end

endmodule
