//======================================================================
// aes_tb_pkg.sv : env + sequences + tests
//======================================================================
package aes_tb_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"
  import axil_pkg::*;

  `include "aes_env.sv"
  `include "aes_seqs.sv"
  `include "aes_tests.sv"
endpackage
