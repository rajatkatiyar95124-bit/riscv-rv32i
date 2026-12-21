`include "riscv_defs.svh"

module alu_control (
    input  logic [1:0] alu_op_type,
    input  logic [2:0] funct3,
    input  logic       funct7_5,    // instr[30]
    output logic [3:0] alu_op
);

    always_comb begin
        alu_op = ALU_ADD; // Safe default

        case (alu_op_type)
            ALU_OP_ADD: begin
                alu_op = ALU_ADD;
            end

            ALU_OP_BRANCH: begin
                case (funct3)
                    3'b000, 3'b001: alu_op = ALU_SUB;  // beq, bne
                    3'b100, 3'b101: alu_op = ALU_SLT;  // blt, bge
                    3'b110, 3'b111: alu_op = ALU_SLTU; // bltu, bgeu
                    default:        alu_op = ALU_SUB;
                endcase
            end

            ALU_OP_RTYPE: begin
                case (funct3)
                    3'b000: alu_op = funct7_5 ? ALU_SUB : ALU_ADD;
                    3'b001: alu_op = ALU_SLL;
                    3'b010: alu_op = ALU_SLT;
                    3'b011: alu_op = ALU_SLTU;
                    3'b100: alu_op = ALU_XOR;
                    3'b101: alu_op = funct7_5 ? ALU_SRA : ALU_SRL;
                    3'b110: alu_op = ALU_OR;
                    3'b111: alu_op = ALU_AND;
                    default: alu_op = ALU_ADD;
                endcase
            end

            ALU_OP_ITYPE: begin
                case (funct3)
                    3'b000: alu_op = ALU_ADD; // addi (never sub!)
                    3'b001: alu_op = ALU_SLL; // slli
                    3'b010: alu_op = ALU_SLT; // slti
                    3'b011: alu_op = ALU_SLTU;// sltiu
                    3'b100: alu_op = ALU_XOR; // xori
                    3'b101: alu_op = funct7_5 ? ALU_SRA : ALU_SRL; // srli, srai
                    3'b110: alu_op = ALU_OR;  // ori
                    3'b111: alu_op = ALU_AND; // andi
                    default: alu_op = ALU_ADD;
                endcase
            end

            default: begin
                alu_op = ALU_ADD;
            end
        endcase
    end

endmodule
