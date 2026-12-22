//======================================================================
// aes_seqs.sv : sequences
//======================================================================

// ---------------------------------------------------------------------
// Base sequence: register access helpers used by every other sequence
// ---------------------------------------------------------------------
class aes_base_seq extends uvm_sequence #(axil_seq_item);
  `uvm_object_utils(aes_base_seq)

  function new(string name = "aes_base_seq");
    super.new(name);
  endfunction

  // Write one 32-bit register through AXI
  task write_reg(input bit [11:0] a, input bit [31:0] d, output logic [1:0] resp);
    axil_seq_item tr = axil_seq_item::type_id::create("tr");
    start_item(tr);
    if (!tr.randomize() with {
          kind == AXIL_WRITE;
          addr == a;
          data == d;
          strb == 4'hF;
        })
      `uvm_fatal(get_type_name(), "randomize() failed in write_reg")
    finish_item(tr);  // returns after the driver's item_done()
    resp = tr.resp;
  endtask

  // Read one 32-bit register through AXI
  task read_reg(input bit [11:0] a, output bit [31:0] d, output logic [1:0] resp);
    axil_seq_item tr = axil_seq_item::type_id::create("tr");
    start_item(tr);
    if (!tr.randomize() with {
          kind == AXIL_READ;
          addr == a;
        })
      `uvm_fatal(get_type_name(), "randomize() failed in read_reg")
    finish_item(tr);
    d    = tr.data;  // filled in by the driver
    resp = tr.resp;
  endtask

  // Read a register and compare against an expected value
  task check_reg(input bit [11:0] a, input bit [31:0] exp, input string name);
    bit   [31:0] d;
    logic [ 1:0] r;
    read_reg(a, d, r);
    if (d !== exp || r !== 2'b00)
      `uvm_error(get_type_name(), $sformatf(
                 "%s @0x%03h: got 0x%08h resp=%0d, expected 0x%08h", name, a, d, r, exp))
    else `uvm_info(get_type_name(), $sformatf("%s @0x%03h: 0x%08h OK", name, a, d), UVM_LOW)
  endtask

endclass

// ---------------------------------------------------------------------
// First real sequence: read the identification registers
// ---------------------------------------------------------------------
class aes_read_id_seq extends aes_base_seq;
  `uvm_object_utils(aes_read_id_seq)

  function new(string name = "aes_read_id_seq");
    super.new(name);
  endfunction

  virtual task body();
    // AXI byte address = secworks word address * 4
    check_reg(12'h000, 32'h61657320, "NAME0");
    check_reg(12'h004, 32'h20202020, "NAME1");
    check_reg(12'h008, 32'h302e3630, "VERSION");
  endtask

endclass


class aes_f2_config_readback_seq extends aes_base_seq;
  `uvm_object_utils(aes_f2_config_readback_seq)

  function new(string name = "aes_f2_config_readback_seq");
    super.new(name);
  endfunction

  virtual task body();

    bit   [31:0] data;
    logic [ 1:0] resp;

    write_reg(12'h028, 32'h00000001, resp);
    check_reg(12'h028, 32'h00000001, "CONFIG");
    read_reg(12'h020, data, resp);

    `uvm_info(get_type_name(), $sformatf("CTRL = 0x%08h (ENCDEC is mirrored here)", data), UVM_LOW)
  endtask

endclass
