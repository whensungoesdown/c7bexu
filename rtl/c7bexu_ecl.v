module c7bexu_ecl (
   input              clk,
   input              resetn,

   output             stall_ifu,
   output             stall_reg_mw,

   input              lsu_vld_e,
   input              lsu_except_ale_e,
   input              lsu_except_buserr_ls3,
   input              lsu_except_ecc_ls3, // NOT IMPLEMENTED
   //input              lsu_except_tlbr_ls2,
   input              lsu_except_tlb_related_ls2,
   input              lsu_data_valid_ls3,
   input              lsu_wr_fin_ls3,

   input              lsu_ecl_ibar_fin_e,
   input              lsu_ecl_dbar_fin_e,
   input              lsu_ecl_sc_fin_e,

   input              csr_vld_e,

   input              div_vld_e,
   input              div_complete_m,

   input              mul_vld_e,
   input              mul_complete_m,

   input              tlb_vld_e
);

   wire lsu_stall_ifu;
   wire lsu_stall_reg_mw;
   wire lsu_stall_in;
   wire lsu_stall_q;

   wire lsu_bgn = lsu_vld_e;
   //wire lsu_end = lsu_except_ale_e | lsu_data_valid_ls3 | lsu_wr_fin_ls3 | lsu_except_buserr_ls3;
   //wire lsu_end = lsu_except_ale_e | lsu_data_valid_ls3 | lsu_wr_fin_ls3 | lsu_except_buserr_ls3 | lsu_ecl_ibar_fin_e | lsu_ecl_dbar_fin_e | lsu_ecl_sc_fin_e;
   //wire lsu_end = lsu_except_ale_e | lsu_data_valid_ls3 | lsu_wr_fin_ls3 | lsu_except_buserr_ls3 | lsu_except_tlbr_ls2 | lsu_ecl_ibar_fin_e | lsu_ecl_dbar_fin_e | lsu_ecl_sc_fin_e;
   wire lsu_end = lsu_except_ale_e | lsu_data_valid_ls3 | lsu_wr_fin_ls3 | lsu_except_buserr_ls3 | lsu_except_tlb_related_ls2 | lsu_ecl_ibar_fin_e | lsu_ecl_dbar_fin_e | lsu_ecl_sc_fin_e;

   // lsu_bgn            : _-______
   // lsu_end            : ______-_
   //
   // lsu_stall_in       : _-----__
   // lsu_stall_q        : __-----_
   // lsu_stall_ifu      : _------_
   // lsu_stall_reg_mw   : __-----_

   //assign lsu_stall_in = (lsu_stall_q & ~lsu_end) | lsu_bgn;
   
   assign lsu_stall_in = (~lsu_end) & (lsu_bgn | lsu_stall_q);

   dffrl_ns #(1) lsu_stall_reg (
      .din   (lsu_stall_in),
      .clk   (clk),
      .rst_l (resetn),
      .q     (lsu_stall_q));

   //assign lsu_stall_ifu = lsu_bgn | lsu_stall_q; 
   assign lsu_stall_ifu = lsu_stall_in; 
   //assign lsu_stall = lsu_stall_in; 
   assign lsu_stall_reg_mw = lsu_stall_q & ~lsu_end; 


   // Enforced Two-Cycle Stall

   // This logic enforces a mandatory two-cycle pipeline stall. The stall is
   // not required by the CSR operations themselves but is a workaround for
   // the current lack of CSR register bypass logic. Since CSR instructions
   // are infrequent, this fixed stall penalty is acceptable.
   wire csr_stall_ifu;
   //wire csr_stall_reg_mw;
   wire csr_stall_in = csr_vld_e;
   wire csr_stall_q;

   dffrl_ns #(1) csr_stall_reg (
      .din   (csr_stall_in),
      .clk   (clk),
      .rst_l (resetn),
      .q     (csr_stall_q));

   assign csr_stall_ifu = csr_vld_e | csr_stall_q;
   //assign csr_stall_reg_mw = csr_stall_q;


   // div 32 cycles
   wire div_stall_ifu;
   wire div_stall_reg_mw;
   wire div_stall_in;
   wire div_stall_q;

   wire div_bgn = div_vld_e;
   wire div_end = div_complete_m;

   // div_bgn            : _-______
   // div_end            : ______-_
   //
   // div_stall_in       : _-----__
   // div_stall_q        : __-----_
   // div_stall_ifu      : _------_
   // div_stall_reg_mw   : __-----_

   assign div_stall_in = (~div_end) & (div_bgn | div_stall_q);

   dffrl_ns #(1) div_stall_reg (
      .din   (div_stall_in),
      .clk   (clk),
      .rst_l (resetn),
      .q     (div_stall_q));

   assign div_stall_ifu = div_stall_in; 
   assign div_stall_reg_mw = div_stall_q & ~div_end; 


   // mul: pipelined, fixed 2-cycle stall. mul_vld_e starts it in E (operands
   // are captured at the end of E). mul_complete_m (mul_done) is high in the
   // second cycle, when the multiplier's result is in rd_data_m.
   wire mul_stall_ifu;
   wire mul_stall_reg_mw;
   wire mul_stall_in;
   wire mul_stall_q;

   wire mul_bgn = mul_vld_e;
   wire mul_end = mul_complete_m;

   assign mul_stall_in = (~mul_end) & (mul_bgn | mul_stall_q);

   dffrl_ns #(1) mul_stall_reg (
      .din   (mul_stall_in),
      .clk   (clk),
      .rst_l (resetn),
      .q     (mul_stall_q));

   assign mul_stall_ifu = mul_stall_in;
   assign mul_stall_reg_mw = mul_stall_q & ~mul_end;


   // TLB instructions stall IFU for 2 cycles.
   // Cycle 1 (E) lets TLBSRCH take the TLB search port. TLBSRCH writes its
   // result (TLBIDX.NE / INDEX) in M, so cycle 2 keeps the next instruction
   // in D until then; otherwise a csrrd TLBIDX right after tlbsrch reads the
   // value from before the search.
   wire tlb_stall_ifu;
   wire tlb_stall_q;

   dffrl_ns #(1) tlb_stall_reg (
      .din   (tlb_vld_e),
      .clk   (clk),
      .rst_l (resetn),
      .q     (tlb_stall_q));

   //assign tlb_stall_ifu = tlb_vld_e;
   assign tlb_stall_ifu = tlb_vld_e | tlb_stall_q;


   // CSR instructions stall IFU for 2 cycles only,
   // but complete execution within the main pipeline.
   // tlb do not write rf, so no need to stall reg_mw
   assign stall_ifu = lsu_stall_ifu | csr_stall_ifu | div_stall_ifu | mul_stall_ifu | tlb_stall_ifu;
   //assign stall_reg_mw = lsu_stall_reg_mw | csr_stall_reg_mw;
   assign stall_reg_mw = lsu_stall_reg_mw | div_stall_reg_mw | mul_stall_reg_mw;

endmodule
