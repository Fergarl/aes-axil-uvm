//======================================================================
// tb_uvm_top.sv : UVM top module
//   clock, reset, interface, DUT, config_db and run_test()
//======================================================================
`timescale 1ns/1ps

module tb_uvm_top;
  import uvm_pkg::*;
  `include "uvm_macros.svh"
  import aes_tb_pkg::*;

  // ---------------- clock & reset ----------------
  logic aclk    = 1'b0;
  logic aresetn = 1'b0;
  always #5 aclk = ~aclk;   // 100 MHz

  initial begin
    repeat (5) @(posedge aclk);
    aresetn <= 1'b1;
  end

  // ---------------- interface ----------------
  axil_if axil_vif (.aclk(aclk), .aresetn(aresetn));

  // ---------------- DUT ----------------
  aes_axil_top dut (
    .aclk           (aclk),
    .aresetn        (aresetn),
    .s_axil_awaddr  (axil_vif.awaddr),
    .s_axil_awprot  (3'b000),
    .s_axil_awvalid (axil_vif.awvalid),
    .s_axil_awready (axil_vif.awready),
    .s_axil_wdata   (axil_vif.wdata),
    .s_axil_wstrb   (axil_vif.wstrb),
    .s_axil_wvalid  (axil_vif.wvalid),
    .s_axil_wready  (axil_vif.wready),
    .s_axil_bresp   (axil_vif.bresp),
    .s_axil_bvalid  (axil_vif.bvalid),
    .s_axil_bready  (axil_vif.bready),
    .s_axil_araddr  (axil_vif.araddr),
    .s_axil_arprot  (3'b000),
    .s_axil_arvalid (axil_vif.arvalid),
    .s_axil_arready (axil_vif.arready),
    .s_axil_rdata   (axil_vif.rdata),
    .s_axil_rresp   (axil_vif.rresp),
    .s_axil_rvalid  (axil_vif.rvalid),
    .s_axil_rready  (axil_vif.rready)
  );

  // ---------------- UVM ----------------
  initial begin
    // Give the virtual interface to every component that asks for "vif"
    uvm_config_db#(virtual axil_if)::set(null, "*", "vif", axil_vif);
    $dumpfile("uvm.fst");
    $dumpvars(0, tb_uvm_top);
    run_test();
  end

  // Safety net
  initial begin
    #1ms;
    `uvm_fatal("TIMEOUT", "Simulation did not finish in 1 ms")
  end

endmodule
