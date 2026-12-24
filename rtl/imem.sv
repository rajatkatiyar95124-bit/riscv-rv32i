module imem #(
    parameter int MEM_WORDS = 1024,
    parameter     INIT_FILE = ""
) (
    /* verilator lint_off UNUSEDSIGNAL */
    input  logic [31:0] addr,
    /* verilator lint_on UNUSEDSIGNAL */
    output logic [31:0] instr
);

    logic [31:0] mem [0:MEM_WORDS-1];
    integer i;

    initial begin
        // Fill memory with RISC-V NOP (addi x0, x0, 0)
        for (i = 0; i < MEM_WORDS; i = i + 1) begin
            mem[i] = 32'h0000_0013;
        end
        if (INIT_FILE != "") begin
            $readmemh(INIT_FILE, mem);
        end
    end

    // Word-aligned combinational instruction fetch (byte addr / 4)
    assign instr = mem[addr[11:2]];

endmodule
