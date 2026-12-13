// TODO 1: the sequencer needs no code, only a typedef:
//   a uvm_sequencer parametrized with axil_seq_item, named axil_sequencer
typedef uvm_sequencer#(axil_seq_item) axil_sequencer;

class axil_agent extends uvm_agent;
  // TODO 2: factory registration (component)
  `uvm_component_utils(axil_agent)
  // TODO 3: handles for the sequencer (sqr), driver (drv) and monitor (mon)
  axil_sequencer sqr;
  axil_driver drv;
  axil_monitor mon;
  // Re-exported analysis port: the env connects here, not to the monitor
  uvm_analysis_port #(axil_seq_item) ap;

  // TODO 4: constructor (component: name + parent)
  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction
  // TODO 5: build_phase
  //   - always create the monitor
  //   - only if the agent is ACTIVE: create the sequencer and the driver
  //   (use type_id::create with "this" as parent)

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    if (get_is_active() == UVM_ACTIVE) begin
      drv = axil_driver::type_id::create("drv", this);
      sqr = axil_sequencer::type_id::create("sqr", this);
    end

    mon = axil_monitor::type_id::create("mon", this);

  endfunction

  // TODO 6: connect_phase
  //   - ap = mon.ap;
  //   - only if ACTIVE: connect the driver's seq_item_port
  //     to the sequencer's seq_item_export

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);

    if (get_is_active() == UVM_ACTIVE) begin

      drv.seq_item_port.connect(sqr.seq_item_export);

    end

    ap = mon.ap;
  endfunction


endclass
