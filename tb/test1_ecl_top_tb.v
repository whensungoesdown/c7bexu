`timescale 1ns/1ps

module top_tb();

// ===========================================
// Clock and Reset Generation
// ===========================================
reg clk;
reg resetn;

initial begin
    clk = 0;
    forever #5 clk = ~clk;
end

initial begin
    resetn = 0;
    #17 resetn = 1;
end

// ===========================================
// Test Variables and Coverage
// ===========================================
integer test_count = 0;
integer pass_count = 0;
integer fail_count = 0;

// ===========================================
// DUT Interface
// ===========================================
wire stall_ifu;
wire stall_reg_mw;

reg lsu_vld_e;
reg lsu_except_ale_e;
reg lsu_except_buserr_ls3;
reg lsu_except_ecc_ls3;
reg lsu_except_tlb_related_ls2;   // Combined TLB exception (TLBR/PIL/PIS/PPI/PME)
reg lsu_data_valid_ls3;
reg lsu_wr_fin_ls3;
reg csr_vld_e;
reg div_vld_e;
reg div_complete_m;
reg mul_vld_e;
reg mul_complete_m;
reg tlb_vld_e;

// Signals for dbar/ibar/sc
reg lsu_ecl_ibar_fin_e;
reg lsu_ecl_dbar_fin_e;
reg lsu_ecl_sc_fin_e;

c7bexu_ecl dut (
    .clk(clk),
    .resetn(resetn),
    .stall_ifu(stall_ifu),
    .stall_reg_mw(stall_reg_mw),
    .lsu_vld_e(lsu_vld_e),
    .lsu_except_ale_e(lsu_except_ale_e),
    .lsu_except_buserr_ls3(lsu_except_buserr_ls3),
    .lsu_except_ecc_ls3(lsu_except_ecc_ls3),
    .lsu_except_tlb_related_ls2(lsu_except_tlb_related_ls2),
    .lsu_data_valid_ls3(lsu_data_valid_ls3),
    .lsu_wr_fin_ls3(lsu_wr_fin_ls3),
    .csr_vld_e(csr_vld_e),
    .div_vld_e(div_vld_e),
    .div_complete_m(div_complete_m),
    .mul_vld_e(mul_vld_e),
    .mul_complete_m(mul_complete_m),
    .lsu_ecl_ibar_fin_e(lsu_ecl_ibar_fin_e),
    .lsu_ecl_dbar_fin_e(lsu_ecl_dbar_fin_e),
    .lsu_ecl_sc_fin_e(lsu_ecl_sc_fin_e),
    .tlb_vld_e(tlb_vld_e)
);

// ===========================================
// Initialization Task
// ===========================================
task init_signals;
begin
    lsu_vld_e = 0;
    lsu_except_ale_e = 0;
    lsu_except_buserr_ls3 = 0;
    lsu_except_ecc_ls3 = 0;
    lsu_except_tlb_related_ls2 = 0;
    lsu_data_valid_ls3 = 0;
    lsu_wr_fin_ls3 = 0;
    csr_vld_e = 0;
    div_vld_e = 0;
    div_complete_m = 0;
    mul_vld_e = 0;
    mul_complete_m = 0;
    lsu_ecl_ibar_fin_e = 0;
    lsu_ecl_dbar_fin_e = 0;
    lsu_ecl_sc_fin_e = 0;
    tlb_vld_e = 0;
end
endtask

// ===========================================
// Test Case 1: No Operation
// ===========================================
task test_no_operation;
begin
    $display("[%0t] Test 1: No operation", $time);
    test_count = test_count + 1;
    init_signals;
    #20;
    if (stall_ifu === 1'b0) begin
        $display("Test 1: No operation  -> PASS");
        pass_count = pass_count + 1;
    end else begin
        $display("Test 1: No operation  -> FAIL: stall_ifu should be 0");
        fail_count = fail_count + 1;
    end
end
endtask

// ===========================================
// Test Case 2: CSR Operation Triggers Stall
// ===========================================
task test_csr_stall_ifu;
begin
    $display("[%0t] Test 2: CSR stall_ifu", $time);
    test_count = test_count + 1;
    init_signals;
    @(posedge clk);
    csr_vld_e = 1;
    @(posedge clk);
    csr_vld_e = 0;
    #10;
    // Stall should be asserted for 2 cycles after csr_vld_e
    if (stall_ifu === 1'b1) begin
        $display("Test 2: CSR stall_ifu  -> PASS");
        pass_count = pass_count + 1;
    end else begin
        $display("Test 2: CSR stall_ifu  -> FAIL: stall_ifu should be 1 for two cycles");
        fail_count = fail_count + 1;
    end
end
endtask

// ===========================================
// Test Case 3: LSU Start Triggers Stall
// ===========================================
task test_lsu_start_stall_ifu;
begin
    $display("[%0t] Test 3: LSU start stall_ifu", $time);
    test_count = test_count + 1;
    init_signals;
    @(posedge clk);
    lsu_vld_e = 1;
    @(posedge clk);
    lsu_vld_e = 0;
    #10;
    // Stall should be asserted after LSU start
    if (stall_ifu === 1'b1) begin
        $display("Test 3: LSU start stall_ifu  -> PASS");
        pass_count = pass_count + 1;
    end else begin
        $display("Test 3: LSU start stall_ifu  -> FAIL: stall_ifu should be 1 after LSU start");
        fail_count = fail_count + 1;
    end
end
endtask

// ===========================================
// Test Case 4: LSU Exception (ALE) Ends Stall
// ===========================================
task test_lsu_except_ale;
begin
    $display("[%0t] Test 4: LSU exception (ALE) end stall_ifu", $time);
    test_count = test_count + 1;
    init_signals;
    @(posedge clk);
    lsu_vld_e = 1;
    @(posedge clk);
    lsu_vld_e = 0;
    lsu_except_ale_e = 1;
    @(posedge clk);
    lsu_except_ale_e = 0;
    #10;
    // Stall should be de-asserted after LSU exception
    if (stall_ifu === 1'b0) begin
        $display("Test 4: LSU exception (ALE) end stall_ifu  -> PASS");
        pass_count = pass_count + 1;
    end else begin
        $display("Test 4: LSU exception (ALE) end stall_ifu  -> FAIL: stall_ifu should be 0 after LSU exception");
        fail_count = fail_count + 1;
    end
end
endtask

// ===========================================
// Test Case 5: LSU Normal Completion Ends Stall
// ===========================================
task test_lsu_normal_end;
begin
    $display("[%0t] Test 5: LSU normal end stall_ifu", $time);
    test_count = test_count + 1;
    init_signals;
    @(posedge clk);
    lsu_vld_e = 1;
    @(posedge clk);
    lsu_vld_e = 0;
    lsu_data_valid_ls3 = 1;
    @(posedge clk);
    lsu_data_valid_ls3 = 0;
    #10;
    // Stall should be de-asserted after LSU normal completion
    if (stall_ifu === 1'b0) begin
        $display("Test 5: LSU normal end stall_ifu  -> PASS");
        pass_count = pass_count + 1;
    end else begin
        $display("Test 5: LSU normal end stall_ifu  -> FAIL: stall_ifu should be 0 after LSU normal end");
        fail_count = fail_count + 1;
    end
end
endtask

// ===========================================
// Test Case 6: LSU SC Completion Ends Stall
// ===========================================
task test_lsu_sc_fin_end;
begin
    $display("[%0t] Test 6: LSU SC finish ends stall_ifu", $time);
    test_count = test_count + 1;
    init_signals;
    @(posedge clk);
    lsu_vld_e = 1;
    @(posedge clk);
    lsu_vld_e = 0;
    lsu_ecl_sc_fin_e = 1;
    @(posedge clk);
    lsu_ecl_sc_fin_e = 0;
    #10;
    if (stall_ifu === 1'b0) begin
        $display("Test 6: LSU SC finish end stall_ifu  -> PASS");
        pass_count = pass_count + 1;
    end else begin
        $display("Test 6: LSU SC finish end stall_ifu  -> FAIL: stall_ifu should be 0 after SC finish");
        fail_count = fail_count + 1;
    end
end
endtask

// ===========================================
// Test Case 7: TLB Operation Triggers Stall
// ===========================================
task test_tlb_stall;
begin
    $display("[%0t] Test 7: TLB operation stall_ifu", $time);
    test_count = test_count + 1;
    init_signals;
    @(posedge clk);
    tlb_vld_e = 1;
    #10;
    // Stall should be asserted while tlb_vld_e is high (combinational)
    if (stall_ifu === 1'b1) begin
        $display("Test 7: TLB operation stall_ifu  -> PASS");
        pass_count = pass_count + 1;
    end else begin
        $display("Test 7: TLB operation stall_ifu  -> FAIL: stall_ifu should be 1 during TLB operation");
        fail_count = fail_count + 1;
    end
    @(posedge clk);
    tlb_vld_e = 0;
end
endtask

// ===========================================
// Test Case 8: MUL Operation Triggers Two-Cycle Stall
// ===========================================
task test_mul_stall;
integer errs;
begin
    $display("[%0t] Test 8: MUL stall", $time);
    test_count = test_count + 1;
    errs = 0;
    init_signals;
    repeat (2) @(negedge clk);
    mul_vld_e = 1;
    #1;
    // cycle 0 (E): stall_ifu asserted, M/W still move
    if (stall_ifu !== 1'b1 || stall_reg_mw !== 1'b0) errs = errs + 1;
    @(negedge clk);
    mul_vld_e = 0;
    #1;
    // cycle 1: multiplier running, stall_ifu and stall_reg_mw both asserted
    if (stall_ifu !== 1'b1 || stall_reg_mw !== 1'b1) errs = errs + 1;
    // cycle 2: mul_complete_m high, stalls released, result captured
    mul_complete_m = 1;
    #1;
    if (stall_ifu !== 1'b0 || stall_reg_mw !== 1'b0) errs = errs + 1;
    @(negedge clk);
    mul_complete_m = 0;
    #1;
    if (stall_ifu !== 1'b0 || stall_reg_mw !== 1'b0) errs = errs + 1;
    if (errs == 0) begin
        $display("Test 8: MUL stall  -> PASS");
        pass_count = pass_count + 1;
    end else begin
        $display("Test 8: MUL stall  -> FAIL (%0d errors)", errs);
        fail_count = fail_count + 1;
    end
end
endtask

// ===========================================
// Main Test Sequence
// ===========================================
initial begin
    // Wait for reset to complete
    #20;
    $display("===========================================");
    $display("Starting Testbench for c7bexu_ecl");
    $display("===========================================");

    // Execute test cases
    test_no_operation;
    test_csr_stall_ifu;
    test_lsu_start_stall_ifu;
    test_lsu_except_ale;
    test_lsu_normal_end;
    test_lsu_sc_fin_end;
    test_tlb_stall;
    test_mul_stall;

    // Display test summary
    #10;
    $display("===========================================");
    $display("Test Summary");
    $display("  Total Tests : %0d", test_count);
    $display("  PASS        : %0d", pass_count);
    $display("  FAIL        : %0d", fail_count);
    $display("===========================================");

    if (fail_count == 0) begin
        $display("ALL TESTS PASSED!");
        $display("\nPASS!\n");
        $display("\033[0;32m");
        $display("**************************************************");
        $display("*                                                *");
        $display("*      * * *       *        * * *     * * *      *");
        $display("*      *    *     * *      *         *           *");
        $display("*      * * *     *   *      * * *     * * *      *");
        $display("*      *        * * * *          *         *     *");
        $display("*      *       *       *    * * *     * * *      *");
        $display("*                                                *");
        $display("**************************************************");
        $display("\n");
        $display("\033[0m");
    end else begin
        $display("SOME TESTS FAILED!");
        $display("\nFAIL!\n");
        $display("\033[0;31m");
        $display("**************************************************");
        $display("*                                                *");
        $display("*      * * *       *         ***      *          *");
        $display("*      *          * *         *       *          *");
        $display("*      * * *     *   *        *       *          *");
        $display("*      *        * * * *       *       *          *");
        $display("*      *       *       *     ***      * * *      *");
        $display("*                                                *");
        $display("**************************************************");
        $display("\n");
        $display("\033[0m");
    end

    // End simulation
    $finish;
end

endmodule
