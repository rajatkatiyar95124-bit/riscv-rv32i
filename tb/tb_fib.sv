`timescale 1ns/1ps

module tb_fib;

    logic        clk;
    logic        rst;
    logic [31:0] debug_pc;
    logic [31:0] debug_instr;
    logic [31:0] debug_wb_data;

    int cycles = 0;
    int pass_count = 0;
    int fail_count = 0;

    cpu_top #(
        .IMEM_FILE ("programs/fib.hex")
    ) dut (
        .clk           (clk),
        .rst           (rst),
        .debug_pc      (debug_pc),
        .debug_instr   (debug_instr),
        .debug_wb_data (debug_wb_data)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    initial begin
        $dumpfile("sim/fib.vcd");
        $dumpvars(0, tb_fib);

        rst = 1'b1;
        @(posedge clk);
        #1;
        rst = 1'b0;

        $display("--- CPU MMIO CONSOLE OUTPUT ---");

        // Run until CPU reaches halt label (PC = 0x98) or timeout
        while (debug_pc !== 32'h0000_0098 && cycles < 5000) begin
            @(posedge clk);
            #1;
            cycles = cycles + 1;
        end

        $display("-------------------------------");

        // 1. Check halt PC reached before timeout
        if (debug_pc !== 32'h0000_0098) begin
            $display("FAIL: CPU did not halt at 0x98 (PC=0x%08h after %0d cycles)", debug_pc, cycles);
            fail_count++;
        end else begin
            pass_count++;
        end

        // 2. Check fib(10) result in s2 (x18) == 55
        if (dut.u_regfile.regs[18] !== 32'd55) begin
            $display("FAIL: s2 (x18) = %0d (expected 55)", dut.u_regfile.regs[18]);
            fail_count++;
        end else begin
            pass_count++;
        end

        // 3. Check stack pointer sp (x2) balanced back to 0x7FC
        if (dut.u_regfile.regs[2] !== 32'h0000_07FC) begin
            $display("FAIL: sp (x2) = 0x%08h (expected 0x000007FC)", dut.u_regfile.regs[2]);
            fail_count++;
        end else begin
            pass_count++;
        end

        $display("============================================");
        $display("FIB(10) DEMO: %0d passed, %0d failed | Cycles = %0d (CPI = 1.00)",
                 pass_count, fail_count, cycles);
        $display("============================================");

        if (fail_count != 0)
            $fatal(1, "tb_fib failed with %0d errors.", fail_count);

        $finish;
    end

endmodule