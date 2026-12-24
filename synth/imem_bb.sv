(* blackbox *)
module imem #(
    parameter MEM_WORDS = 1024,
    parameter INIT_FILE = ""
) (
    input  logic [31:0] addr,
    output logic [31:0] instr
);
endmodule