`timescale 1ns/1ps

module tb_dmem;

    logic        clk;
    logic        mem_write;
    logic [2:0]  funct3;
    logic [31:0] addr;
    logic [31:0] wdata;
    logic [31:0] rdata;

    int pass_count = 0;
    int fail_count = 0;

    dmem dut (
        .clk       (clk),
        .mem_write (mem_write),
        .funct3    (funct3),
        .addr      (addr),
        .wdata     (wdata),
        .rdata     (rdata)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    task do_write(
        input logic [31:0] in_addr,
        input logic [31:0] in_data,
        input logic [2:0]  in_f3
    );
        begin
            @(negedge clk);
            mem_write = 1'b1;
            addr      = in_addr;
            wdata     = in_data;
            funct3    = in_f3;
            @(posedge clk);
            #1;
            mem_write = 1'b0;
        end
    endtask

    task check_read(
        input logic [31:0] in_addr,
        input logic [2:0]  in_f3,
        input logic [31:0] exp_data
    );
        begin
            addr   = in_addr;
            funct3 = in_f3;
            #1;
            if (rdata !== exp_data) begin
                $display("FAIL: addr=0x%08h f3=%b | got=0x%08h | exp=0x%08h",
                         in_addr, in_f3, rdata, exp_data);
                fail_count++;
            end else begin
                pass_count++;
            end
        end
    endtask

    initial begin
        $dumpfile("sim/dmem.vcd");
        $dumpvars(0, tb_dmem);

        mem_write = 1'b0;
        funct3    = 3'b010;
        addr      = 32'd0;
        wdata     = 32'd0;

        // 1. Store a 32-bit word with both positive and negative bytes/halfwords
        do_write(32'h0000_0000, 32'h807F_FE12, 3'b010); // sw

        // Full word read (lw)
        check_read(32'h0000_0000, 3'b010, 32'h807F_FE12);

        // Signed byte reads (lb) across all 4 byte lanes
        check_read(32'h0000_0000, 3'b000, 32'h0000_0012);
        check_read(32'h0000_0001, 3'b000, 32'hFFFF_FFFE);
        check_read(32'h0000_0002, 3'b000, 32'h0000_007F);
        check_read(32'h0000_0003, 3'b000, 32'hFFFF_FF80);

        // Unsigned byte reads (lbu) across all 4 byte lanes
        check_read(32'h0000_0000, 3'b100, 32'h0000_0012);
        check_read(32'h0000_0001, 3'b100, 32'h0000_00FE);
        check_read(32'h0000_0002, 3'b100, 32'h0000_007F);
        check_read(32'h0000_0003, 3'b100, 32'h0000_0080);

        // Signed halfword reads (lh)
        check_read(32'h0000_0000, 3'b001, 32'hFFFF_FE12);
        check_read(32'h0000_0002, 3'b001, 32'hFFFF_807F);

        // Unsigned halfword reads (lhu)
        check_read(32'h0000_0000, 3'b101, 32'h0000_FE12);
        check_read(32'h0000_0002, 3'b101, 32'h0000_807F);

        // 2. Partial byte stores (sb) must preserve the other 3 bytes
        do_write(32'h0000_0001, 32'h0000_00AA, 3'b000); // sb lane 1
        check_read(32'h0000_0000, 3'b010, 32'h807F_AA12);

        do_write(32'h0000_0003, 32'h0000_0055, 3'b000); // sb lane 3
        check_read(32'h0000_0000, 3'b010, 32'h557F_AA12);

        // 3. Partial halfword stores (sh) must preserve the other halfword
        do_write(32'h0000_0000, 32'h0000_1234, 3'b001); // sh lower half
        check_read(32'h0000_0000, 3'b010, 32'h557F_1234);

        do_write(32'h0000_0002, 32'h0000_CAFE, 3'b001); // sh upper half
        check_read(32'h0000_0000, 3'b010, 32'hCAFE_1234);

        // 4. Write-enable gating (mem_write = 0 must not overwrite)
        @(negedge clk);
        mem_write = 1'b0;
        addr      = 32'h0000_0000;
        wdata     = 32'h0000_0000;
        funct3    = 3'b010;
        @(posedge clk);
        #1;
        check_read(32'h0000_0000, 3'b010, 32'hCAFE_1234);

        // 5. Independent word address check
        do_write(32'h0000_0040, 32'hDEAD_BEEF, 3'b010);
        check_read(32'h0000_0040, 3'b010, 32'hDEAD_BEEF);
        check_read(32'h0000_0000, 3'b010, 32'hCAFE_1234);

        $display("============================================");
        $display("DMEM TEST SUMMARY: %0d passed, %0d failed", pass_count, fail_count);
        $display("============================================");

        if (fail_count != 0)
            $fatal(1, "tb_dmem failed with %0d errors.", fail_count);

        $finish;
    end

endmodule
