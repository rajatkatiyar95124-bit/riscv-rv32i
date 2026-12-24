`timescale 1ns/1ps

module tb_cpu_pipe;

    logic clk;
    logic rst_g, rst_ts, rst_tf, rst_fs, rst_ff;

    // Golden single-cycle signals (test_rv32i.hex)
    logic [31:0] g_pc, g_instr, g_wb;

    // Pipeline signals: test_rv32i (Stall-Only & Forwarding)
    logic [31:0] ts_pc, ts_wb, tf_pc, tf_wb;
    logic        ts_ret, ts_stl, ts_fls, tf_ret, tf_stl, tf_fls;

    // Pipeline signals: fib(10) (Stall-Only & Forwarding)
    logic [31:0] fs_pc, fs_wb, ff_pc, ff_wb;
    logic        fs_ret, fs_stl, fs_fls, ff_ret, ff_stl, ff_fls;

    int i;
    logic [31:0] golden_regs [0:31];
    int cyc_g, cyc_ts, cyc_tf;
    int cyc_fs, ret_fs, stl_fs, fls_fs;
    int cyc_ff, ret_ff, stl_ff, fls_ff;
    int pass_count = 0;
    int fail_count = 0;

    // 1. Golden single-cycle reference on test_rv32i.hex
    cpu_top #(.IMEM_FILE("programs/test_rv32i.hex")) u_golden (
        .clk(clk), .rst(rst_g),
        .debug_pc(g_pc), .debug_instr(g_instr), .debug_wb_data(g_wb)
    );

    // 2. Stall-only pipeline on test_rv32i.hex
    cpu_pipe #(.IMEM_FILE("programs/test_rv32i.hex"), .ENABLE_FWD(1'b0)) u_pipe_ts (
        .clk(clk), .rst(rst_ts),
        .debug_pc(ts_pc), .debug_wb_data(ts_wb),
        .debug_retire(ts_ret), .debug_stall(ts_stl), .debug_flush(ts_fls)
    );

    // 3. Forwarding pipeline on test_rv32i.hex
    cpu_pipe #(.IMEM_FILE("programs/test_rv32i.hex"), .ENABLE_FWD(1'b1)) u_pipe_tf (
        .clk(clk), .rst(rst_tf),
        .debug_pc(tf_pc), .debug_wb_data(tf_wb),
        .debug_retire(tf_ret), .debug_stall(tf_stl), .debug_flush(tf_fls)
    );

    // 4. Stall-only pipeline on fib.hex
    cpu_pipe #(.IMEM_FILE("programs/fib.hex"), .ENABLE_FWD(1'b0)) u_pipe_fs (
        .clk(clk), .rst(rst_fs),
        .debug_pc(fs_pc), .debug_wb_data(fs_wb),
        .debug_retire(fs_ret), .debug_stall(fs_stl), .debug_flush(fs_fls)
    );

    // 5. Forwarding pipeline on fib.hex
    cpu_pipe #(.IMEM_FILE("programs/fib.hex"), .ENABLE_FWD(1'b1)) u_pipe_ff (
        .clk(clk), .rst(rst_ff),
        .debug_pc(ff_pc), .debug_wb_data(ff_wb),
        .debug_retire(ff_ret), .debug_stall(ff_stl), .debug_flush(ff_fls)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    initial begin
        $dumpfile("sim/cpu_pipe.vcd");
        $dumpvars(0, tb_cpu_pipe);

        // Hold all cores in reset initially
        for (i = 0; i < 32; i = i + 1) golden_regs[i] = u_golden.u_regfile.regs[i];
        rst_g = 1'b1; rst_ts = 1'b1; rst_tf = 1'b1; rst_fs = 1'b1; rst_ff = 1'b1;
        @(posedge clk); #1;

        // ---------------------------------------------------------------------
        // Run 1: Golden Single-Cycle on test_rv32i.hex
        // ---------------------------------------------------------------------
        rst_g = 1'b0;
        cyc_g = 0;
        while (g_pc !== 32'h0000_0058 && cyc_g < 500) begin
            @(posedge clk); #1;
            cyc_g = cyc_g + 1;
        end
        for (i = 0; i < 32; i = i + 1) golden_regs[i] = u_golden.u_regfile.regs[i];
        rst_g = 1'b1;

        // ---------------------------------------------------------------------
        // Run 2: Stall-Only Pipeline on test_rv32i.hex
        // ---------------------------------------------------------------------
        rst_ts = 1'b0;
        cyc_ts = 0;
        while (!(ts_ret && ts_pc === 32'h0000_0058) && cyc_ts < 1000) begin
            @(posedge clk); #1;
            cyc_ts = cyc_ts + 1;
        end
        for (i = 0; i < 32; i = i + 1) begin
            if (u_pipe_ts.u_regfile.regs[i] !== golden_regs[i]) begin
                $display("FAIL [test_rv32i STALL] x%0d = 0x%08h (golden 0x%08h)",
                         i, u_pipe_ts.u_regfile.regs[i], golden_regs[i]);
                fail_count++;
            end else begin
                pass_count++;
            end
        end
        rst_ts = 1'b1;

        // ---------------------------------------------------------------------
        // Run 3: Forwarding Pipeline on test_rv32i.hex
        // ---------------------------------------------------------------------
        rst_tf = 1'b0;
        cyc_tf = 0;
        while (!(tf_ret && tf_pc === 32'h0000_0058) && cyc_tf < 1000) begin
            @(posedge clk); #1;
            cyc_tf = cyc_tf + 1;
        end
        for (i = 0; i < 32; i = i + 1) begin
            if (u_pipe_tf.u_regfile.regs[i] !== golden_regs[i]) begin
                $display("FAIL [test_rv32i FWD] x%0d = 0x%08h (golden 0x%08h)",
                         i, u_pipe_tf.u_regfile.regs[i], golden_regs[i]);
                fail_count++;
            end else begin
                pass_count++;
            end
        end
        rst_tf = 1'b1;

        // ---------------------------------------------------------------------
        // Run 4: Stall-Only Pipeline on fib(10)
        // ---------------------------------------------------------------------
        $display("--- FIB(10) STALL-ONLY PIPELINE MMIO ---");
        rst_fs = 1'b0;
        cyc_fs = 0; ret_fs = 0; stl_fs = 0; fls_fs = 0;
        while (!(fs_ret && fs_pc === 32'h0000_0098) && cyc_fs < 15000) begin
            if (fs_ret) ret_fs = ret_fs + 1;
            if (fs_stl) stl_fs = stl_fs + 1;
            if (fs_fls) fls_fs = fls_fs + 1;
            @(posedge clk); #1;
            cyc_fs = cyc_fs + 1;
        end
        $display("----------------------------------------");
        if (fs_pc !== 32'h0000_0098 || u_pipe_fs.u_regfile.regs[18] !== 32'd55 ||
            u_pipe_fs.u_regfile.regs[2] !== 32'h0000_07FC) begin
            $display("FAIL [fib STALL]: pc=0x%08h s2=%0d sp=0x%08h",
                     fs_pc, u_pipe_fs.u_regfile.regs[18], u_pipe_fs.u_regfile.regs[2]);
            fail_count++;
        end else begin
            pass_count++;
        end
        rst_fs = 1'b1;

        // ---------------------------------------------------------------------
        // Run 5: Forwarding Pipeline on fib(10)
        // ---------------------------------------------------------------------
        $display("--- FIB(10) FORWARDING PIPELINE MMIO ---");
        rst_ff = 1'b0;
        cyc_ff = 0; ret_ff = 0; stl_ff = 0; fls_ff = 0;
        while (!(ff_ret && ff_pc === 32'h0000_0098) && cyc_ff < 15000) begin
            if (ff_ret) ret_ff = ret_ff + 1;
            if (ff_stl) stl_ff = stl_ff + 1;
            if (ff_fls) fls_ff = fls_ff + 1;
            @(posedge clk); #1;
            cyc_ff = cyc_ff + 1;
        end
        $display("----------------------------------------");
        if (ff_pc !== 32'h0000_0098 || u_pipe_ff.u_regfile.regs[18] !== 32'd55 ||
            u_pipe_ff.u_regfile.regs[2] !== 32'h0000_07FC) begin
            $display("FAIL [fib FWD]: pc=0x%08h s2=%0d sp=0x%08h",
                     ff_pc, u_pipe_ff.u_regfile.regs[18], u_pipe_ff.u_regfile.regs[2]);
            fail_count++;
        end else begin
            pass_count++;
        end

        // ---------------------------------------------------------------------
        // Summary Table
        // ---------------------------------------------------------------------
        $display("==================================================================");
        $display("PIPELINE BENCHMARK SUMMARY (fib(10) = 55)");
        $display("  Stall-Only : Cycles=%0d | Instret=%0d | Stalls=%0d | Flushes=%0d | CPI=%.2f",
                 cyc_fs, ret_fs, stl_fs, fls_fs, $itor(cyc_fs) / $itor(ret_fs));
        $display("  Forwarding : Cycles=%0d | Instret=%0d | Stalls=%0d | Flushes=%0d | CPI=%.2f",
                 cyc_ff, ret_ff, stl_ff, fls_ff, $itor(cyc_ff) / $itor(ret_ff));
        $display("PIPELINE TEST SUMMARY: %0d passed, %0d failed", pass_count, fail_count);
        $display("==================================================================");

        if (fail_count != 0) $fatal(1, "tb_cpu_pipe failed with %0d errors.", fail_count);
        $finish;
    end

endmodule