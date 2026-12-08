module tb_top;

  import uvm_pkg::*;
  `include "uvm_macros.svh"

  class hello_test extends uvm_test;
    `uvm_component_utils(hello_test)

    function new(string name = "hello_test", uvm_component parent = null);
      super.new(name, parent);
    endfunction

    virtual task run_phase(uvm_phase phase);
      //      phase.raise_objection(this);
      #100ns;
      `uvm_info(get_type_name(), "Hello, UVM World!", UVM_LOW)

      //      phase.drop_objection(this);
    endtask

  endclass

  initial run_test();

endmodule
