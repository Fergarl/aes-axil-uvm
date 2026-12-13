// TODO 1: the sequencer needs no code, only a typedef:
//   a uvm_sequencer parametrized with axil_seq_item, named axil_sequencer
typedef uvm_sequencer#(axil_seq_item) axil_sequencer;

class axil_agent extends uvm_agent;
  `uvm_component_utils(axil_agent)

  axil_sequencer sqr;
  axil_driver drv;
  axil_monitor mon;
  uvm_analysis_port #(axil_seq_item) ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction


  function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    if (get_is_active() == UVM_ACTIVE) begin
      drv = axil_driver::type_id::create("drv", this);
      sqr = axil_sequencer::type_id::create("sqr", this);
    end

    mon = axil_monitor::type_id::create("mon", this);

  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);

    if (get_is_active() == UVM_ACTIVE) begin

      drv.seq_item_port.connect(sqr.seq_item_export);

    end

    ap = mon.ap;
  endfunction


endclass
