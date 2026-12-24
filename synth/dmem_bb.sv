(* blackbox *)
module dmem #(
    parameter MEM_WORDS = 1024
) (
    input  logic        clk,
    input  logic        mem_write,
    input  logic [2:0]  funct3,
    input  logic [31:0] addr,
    input  logic [31:0] wdata,
    output logic [31:0] rdata
);
endmodule