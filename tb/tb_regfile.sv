`timescale 1ns/1ps

module tb_regfile;

    logic        clk;
    logic        rst;
    logic        we;
    logic [4:0]  rs1_addr;
    logic [4:0]  rs2_addr;
    logic [4:0]  rd_addr;
    logic [31:0] rd_data;
    logic [31:0] rs1_data;
    logic [31:0] rs2_data;

    logic [31:0] golden [0:31];
    int pass_count = 0;
    int fail_count = 0;
    int i;

    logic        r_we;
    logic [4:0]  r_rd, r_rs1, r_rs2;
    logic [31:0] r_data;

    regfile dut (
        .clk      (clk),
        .rst      (rst),
        .we       (we),
        .rs1_addr (rs1_addr),
        .rs2_addr (rs2_addr),
        .rd_addr  (rd_addr),
        .rd_data  (rd_data),
        .rs1_data (rs1_data),
        .rs2_data (rs2_data)
    );

    // 10ns clock period (100 MHz)
    initial clk = 1'b0;
    always #5 clk = ~clk;

    task check_reads(
        input logic [4:0]  r1,
        input logic [4:0]  r2,
        input logic [31:0] exp1,
        input logic [31:0] exp2
    );
        begin
            rs1_addr = r1;
            rs2_addr = r2;
            #1; // Let combinational read ports settle

            if (rs1_data !== exp1 || rs2_data !== exp2) begin
                $display("FAIL: rs1(x%0d)=0x%08h (exp 0x%08h) | rs2(x%0d)=0x%08h (exp 0x%08h)",
                         r1, rs1_data, exp1, r2, rs2_data, exp2);
                fail_count++;
            end else begin
                pass_count++;
            end
        end
    endtask

    initial begin
        $dumpfile("sim/regfile.vcd");
        $dumpvars(0, tb_regfile);

        // Initialize signals
        rst      = 1'b1;
        we       = 1'b0;
        rs1_addr = 5'd0;
        rs2_addr = 5'd0;
        rd_addr  = 5'd0;
        rd_data  = 32'd0;
        for (i = 0; i < 32; i = i + 1) golden[i] = 32'd0;

        // 1. Hold reset across one rising edge
        @(posedge clk);
        #1;
        rst = 1'b0;

        // Verify all 32 registers are 0 after reset
        for (i = 0; i < 32; i = i + 1) begin
            check_reads(i[4:0], i[4:0], 32'd0, 32'd0);
        end

        // 2. Try writing to x0 (must stay 0)
        @(negedge clk);
        we      = 1'b1;
        rd_addr = 5'd0;
        rd_data = 32'hDEAD_BEEF;
        @(posedge clk);
        #1;
        check_reads(5'd0, 5'd0, 32'd0, 32'd0);

        // 3. Try writing with we = 0 (must be ignored)
        @(negedge clk);
        we      = 1'b0;
        rd_addr = 5'd5;
        rd_data = 32'h1234_5678;
        @(posedge clk);
        #1;
        check_reads(5'd5, 5'd5, 32'd0, 32'd0);

        // 4. Write x1 and x31, then read both simultaneously
        @(negedge clk);
        we      = 1'b1;
        rd_addr = 5'd1;
        rd_data = 32'hCAFE_BABE;
        @(posedge clk);

        @(negedge clk);
        rd_addr = 5'd31;
        rd_data = 32'h1122_3344;
        @(posedge clk);
        #1;
        check_reads(5'd1, 5'd31, 32'hCAFE_BABE, 32'h1122_3344);

        // 5. Overwrite x1
        @(negedge clk);
        rd_addr = 5'd1;
        rd_data = 32'hA5A5_5A5A;
        @(posedge clk);
        #1;
        check_reads(5'd1, 5'd31, 32'hA5A5_5A5A, 32'h1122_3344);

        // 6. Reset mid-operation (must clear x1 and x31 back to 0)
        @(negedge clk);
        we  = 1'b0;
        rst = 1'b1;
        @(posedge clk);
        #1;
        rst = 1'b0;
        check_reads(5'd1, 5'd31, 32'd0, 32'd0);

        // 7. Randomized self-checking test (500 cycles)
        for (i = 0; i < 500; i = i + 1) begin
            r_we   = $urandom % 2;
            r_rd   = $urandom % 32;
            r_rs1  = $urandom % 32;
            r_rs2  = $urandom % 32;
            r_data = $urandom;

            @(negedge clk);
            we      = r_we;
            rd_addr = r_rd;
            rd_data = r_data;
            @(posedge clk);
            #1;

            if (r_we && (r_rd != 5'd0)) begin
                golden[r_rd] = r_data;
            end

            check_reads(r_rs1, r_rs2, golden[r_rs1], golden[r_rs2]);
        end

        $display("============================================");
        $display("REGFILE TEST SUMMARY: %0d passed, %0d failed", pass_count, fail_count);
        $display("============================================");

        if (fail_count != 0)
            $fatal(1, "tb_regfile failed with %0d errors.", fail_count);

        $finish;
    end

endmodule
