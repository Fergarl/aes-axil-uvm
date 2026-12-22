class axil_monitor extends uvm_monitor;
  `uvm_component_utils(axil_monitor)

  virtual axil_if vif;
  uvm_analysis_port #(axil_seq_item) ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
    ap = new("ap", this);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual axil_if)::get(this, "", "vif", vif)) begin
      `uvm_fatal(get_type_name(), "Didn't get handle to virtual interface vif")
    end
  endfunction

  virtual task run_phase(uvm_phase phase);
    wait (vif.aresetn == 1'b1);
    fork
      monitor_reads();
      monitor_writes();
    join
  endtask

  // ---- READ: done, use it as a model ----
  task monitor_reads();
    axil_seq_item tr;
    forever begin
      // 1. Wait for the AR handshake and capture the address
      do @(vif.mon_cb); while (!(vif.mon_cb.arvalid && vif.mon_cb.arready));
      tr      = axil_seq_item::type_id::create("tr");
      tr.kind = AXIL_READ;
      tr.addr = vif.mon_cb.araddr;
      // 2. Wait for the R handshake and capture data/resp
      do @(vif.mon_cb); while (!(vif.mon_cb.rvalid && vif.mon_cb.rready));
      tr.data = vif.mon_cb.rdata;
      tr.resp = vif.mon_cb.rresp;
      // 3. Publish
      `uvm_info(get_type_name(), {"Observed: ", tr.convert2string()}, UVM_MEDIUM)
      ap.write(tr);
    end
  endtask

  // ---- WRITE: your turn ----
  task monitor_writes();
    axil_seq_item tr;

    forever begin
      tr = axil_seq_item::type_id::create("tr");
      tr.kind = AXIL_WRITE;
      fork
        begin
          do @(vif.mon_cb); while (!(vif.mon_cb.awvalid && vif.mon_cb.awready));
          tr.addr = vif.mon_cb.awaddr;
        end
        begin
          do @(vif.mon_cb); while (!(vif.mon_cb.wvalid && vif.mon_cb.wready));
          tr.data = vif.mon_cb.wdata;
          tr.strb = vif.mon_cb.wstrb;
        end
      join

      do @(vif.mon_cb); while (!(vif.mon_cb.bvalid && vif.mon_cb.bready));
      tr.resp = vif.mon_cb.bresp;

      `uvm_info(get_type_name(), {"Observed: ", tr.convert2string()}, UVM_MEDIUM)
      ap.write(tr);
    end

  endtask

endclass







