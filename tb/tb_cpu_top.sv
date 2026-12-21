`timescale 1ns/1ps

module tb_cpu_top;

    logic        clk;
    logic        rst;
    logic [31:0] debug_pc;
    logic [31:0] debug_instr;
    logic [31:0] debug_wb_data;

    int pass_count = 0;
    int fail_count = 0;
    int cycle;

    cpu_top #(
        .IMEM_FILE ("programs/test_rv32i.hex")
    ) dut (
        .clk           (clk),
        .rst           (rst),
        .debug_pc      (debug_pc),
        .debug_instr   (debug_instr),
        .debug_wb_data (debug_wb_data)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    task check_reg(
        input int          reg_num,
        input logic [31:0] exp_val
    );
        begin
            if (dut.u_regfile.regs[reg_num] !== exp_val) begin
                $display("FAIL: x%0d = 0x%08h (expected 0x%08h)",
                         reg_num, dut.u_regfile.regs[reg_num], exp_val);
                fail_count++;
            end else begin
                pass_count++;
            end
        end
    endtask

    initial begin
        $dumpfile("sim/cpu_top.vcd");
        $dumpvars(0, tb_cpu_top);

        // Hold reset for 1 clock edge
        rst = 1'b1;
        @(posedge clk);
        #1;
        rst = 1'b0;

        // Run for 60 cycles (program finishes and halts at PC = 0x58)
        for (cycle = 0; cycle < 60; cycle = cycle + 1) begin
            @(posedge clk);
            #1;
        end

        // Check final halt PC
        if (debug_pc !== 32'h0000_0058) begin
            $display("FAIL: final PC = 0x%08h (expected 0x00000058)", debug_pc);
            fail_count++;
        end else begin
            pass_count++;
        end

        // Check all expected register results
        check_reg(1,  32'h0000_0054); // return address from jal
        check_reg(2,  32'd20);
        check_reg(3,  32'd30);        // add
        check_reg(4,  32'd10);        // sub
        check_reg(5,  32'd0);         // slt false
        check_reg(6,  32'd1);         // slt true
        check_reg(7,  32'h1234_5000); // lui
        check_reg(8,  32'h0000_101C); // auipc
        check_reg(9,  32'd30);        // sw + lw
        check_reg(10, 32'hFFFF_FFFB); // addi -5
        check_reg(11, 32'hFFFF_FFFB); // sb + lb  (sign-extended)
        check_reg(12, 32'h0000_00FB); // sb + lbu (zero-extended)
        check_reg(13, 32'd15);        // loop sum 1+2+3+4+5
        check_reg(14, 32'd6);         // final loop counter
        check_reg(15, 32'd6);         // loop limit
        check_reg(16, 32'd115);       // function result (15 + 100)
        check_reg(17, 32'd1);         // post-jalr return check

        $display("============================================");
        $display("CPU TEST SUMMARY: %0d passed, %0d failed", pass_count, fail_count);
        $display("============================================");

        if (fail_count != 0)
            $fatal(1, "tb_cpu_top failed with %0d errors.", fail_count);

        $finish;
    end

endmodule
