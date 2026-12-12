//======================================================================
// tb_axil_smoke.sv
// Directed smoke test (no UVM): read NAME0/NAME1/VERSION through AXI4-Lite
//======================================================================
`timescale 1ns / 1ps

module tb_axil_smoke;

  // ---------------- clock & reset ----------------
  logic aclk = 1'b0;
  logic aresetn = 1'b0;
  always #5 aclk = ~aclk;  // 100 MHz

  // ---------------- AXI4-Lite signals ----------------
  logic [11:0] awaddr = '0;
  logic        awvalid = 1'b0;
  logic        awready;
  logic [31:0] wdata = '0;
  logic [ 3:0] wstrb = '0;
  logic        wvalid = 1'b0;
  logic        wready;
  logic [ 1:0] bresp;
  logic        bvalid;
  logic        bready = 1'b0;
  logic [11:0] araddr = '0;
  logic        arvalid = 1'b0;
  logic        arready;
  logic [31:0] rdata;
  logic [ 1:0] rresp;
  logic        rvalid;
  logic        rready = 1'b0;

  // ---------------- DUT ----------------
  aes_axil_top dut (
      .aclk(aclk),
      .aresetn(aresetn),
      .s_axil_awaddr(awaddr),
      .s_axil_awprot(3'b000),
      .s_axil_awvalid(awvalid),
      .s_axil_awready(awready),
      .s_axil_wdata(wdata),
      .s_axil_wstrb(wstrb),
      .s_axil_wvalid(wvalid),
      .s_axil_wready(wready),
      .s_axil_bresp(bresp),
      .s_axil_bvalid(bvalid),
      .s_axil_bready(bready),
      .s_axil_araddr(araddr),
      .s_axil_arprot(3'b000),
      .s_axil_arvalid(arvalid),
      .s_axil_arready(arready),
      .s_axil_rdata(rdata),
      .s_axil_rresp(rresp),
      .s_axil_rvalid(rvalid),
      .s_axil_rready(rready)
  );

  task automatic axi_read(input logic [11:0] addr, output logic [31:0] data,
                          output logic [1:0] resp);
    @(posedge aclk);
    araddr  <= addr;
    arvalid <= 1'b1;

    do @(posedge aclk); while (!arready);
    arvalid <= 1'b0;
    rready  <= 1'b1;

    do @(posedge aclk); while (!rvalid);
    rready <= 1'b0;
    data = rdata;
    resp = rresp;

  endtask

  // ---------------- test ----------------
  int errors = 0;

  task automatic check_read(input logic [11:0] addr, input logic [31:0] exp, input string name);
    logic [31:0] data;
    logic [ 1:0] resp;
    axi_read(addr, data, resp);
    if (data !== exp || resp !== 2'b00) begin
      $display("[FAIL] %-8s @0x%03h: got 0x%08h resp=%0d, expected 0x%08h resp=0", name, addr,
               data, resp, exp);
      errors++;
    end else begin
      $display("[PASS] %-8s @0x%03h: 0x%08h", name, addr, data);
    end
  endtask

  initial begin
    $dumpfile("axil_smoke.fst");
    $dumpvars(0, tb_axil_smoke);

    repeat (5) @(posedge aclk);
    aresetn <= 1'b1;
    repeat (2) @(posedge aclk);

    // NOTE: AXI uses BYTE addresses = secworks word address * 4
    check_read(12'h000, 32'h61657320, "NAME0");
    check_read(12'h004, 32'h20202020, "NAME1");
    check_read(12'h008, 32'h302e3630, "VERSION");

    if (errors == 0) $display("*** TEST PASSED ***");
    else $display("*** TEST FAILED: %0d error(s) ***", errors);
    $finish;
  end

  // Safety net: never hang forever
  initial begin
    #10us;
    $display("*** TIMEOUT ***");
    $finish;
  end

endmodule
