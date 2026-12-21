module regfile (
    input  logic        clk,
    input  logic        rst,
    input  logic        we,        // Write enable
    input  logic [4:0]  rs1_addr,  // Read port 1 address
    input  logic [4:0]  rs2_addr,  // Read port 2 address
    input  logic [4:0]  rd_addr,   // Write port address
    input  logic [31:0] rd_data,   // Data to write
    output logic [31:0] rs1_data,  // Read port 1 data
    output logic [31:0] rs2_data   // Read port 2 data
);

    // 32 registers, each 32 bits wide
    logic [31:0] regs [0:31];
    integer i;

    // Synchronous write on rising clock edge
    always_ff @(posedge clk) begin
        if (rst) begin
            for (i = 0; i < 32; i = i + 1) begin
                regs[i] <= 32'd0;
            end
        end else if (we && (rd_addr != 5'd0)) begin
            regs[rd_addr] <= rd_data;
        end
    end

    // Combinational reads (x0 hardwired to zero)
    assign rs1_data = (rs1_addr == 5'd0) ? 32'd0 : regs[rs1_addr];
    assign rs2_data = (rs2_addr == 5'd0) ? 32'd0 : regs[rs2_addr];

endmodule
