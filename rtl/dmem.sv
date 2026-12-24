module dmem #(
    parameter int MEM_WORDS = 1024
) (
    input  logic        clk,
    input  logic        mem_write,
    input  logic [2:0]  funct3,    // Load/store width & signedness
    /* verilator lint_off UNUSEDSIGNAL */
    input  logic [31:0] addr,      // Byte address from ALU
    /* verilator lint_on UNUSEDSIGNAL */
    input  logic [31:0] wdata,     // Write data from rs2
    output logic [31:0] rdata      // Sign/zero-extended read data
);

    logic [31:0] mem [0:MEM_WORDS-1];

    logic [9:0]  word_addr;
    logic [1:0]  byte_off;
    logic [31:0] word_val;
    logic [7:0]  byte_val;
    logic [15:0] half_val;

    assign word_addr = addr[11:2];
    assign byte_off  = addr[1:0];
    assign word_val  = mem[word_addr];

`ifndef SYNTHESIS
    integer i;
    initial begin
        for (i = 0; i < MEM_WORDS; i = i + 1) begin
            mem[i] = 32'd0;
        end
    end
`endif

    // Synchronous little-endian writes (sb, sh, sw) + MMIO console
    always_ff @(posedge clk) begin
        if (mem_write) begin
`ifndef SYNTHESIS
            if (addr == 32'h1000_0000) begin
                $write("%c", wdata[7:0]);
            end else
`endif
            case (funct3)
                3'b000: begin // sb (store byte)
                    case (byte_off)
                        2'b00: mem[word_addr][7:0]   <= wdata[7:0];
                        2'b01: mem[word_addr][15:8]  <= wdata[7:0];
                        2'b10: mem[word_addr][23:16] <= wdata[7:0];
                        2'b11: mem[word_addr][31:24] <= wdata[7:0];
                    endcase
                end
                3'b001: begin // sh (store halfword)
                    if (byte_off[1] == 1'b0)
                        mem[word_addr][15:0]  <= wdata[15:0];
                    else
                        mem[word_addr][31:16] <= wdata[15:0];
                end
                3'b010: begin // sw (store word)
                    mem[word_addr] <= wdata;
                end
                default: begin
                    // Ignore invalid store funct3
                end
            endcase
        end
    end

    // Combinational little-endian reads (lb, lh, lw, lbu, lhu)
    always_comb begin
        case (byte_off)
            2'b00: byte_val = word_val[7:0];
            2'b01: byte_val = word_val[15:8];
            2'b10: byte_val = word_val[23:16];
            2'b11: byte_val = word_val[31:24];
        endcase

        half_val = (byte_off[1] == 1'b0) ? word_val[15:0] : word_val[31:16];

        case (funct3)
            3'b000:  rdata = {{24{byte_val[7]}}, byte_val};  // lb  (signed)
            3'b001:  rdata = {{16{half_val[15]}}, half_val}; // lh  (signed)
            3'b010:  rdata = word_val;                       // lw
            3'b100:  rdata = {24'd0, byte_val};              // lbu (unsigned)
            3'b101:  rdata = {16'd0, half_val};              // lhu (unsigned)
            default: rdata = word_val;
        endcase
    end

endmodule
