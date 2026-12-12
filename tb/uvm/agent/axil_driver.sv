class axil_driver extends uvm_driver #(axil_seq_item);
  `uvm_component_utils(axil_driver)

  virtual axil_if vif;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction


  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual axil_if)::get(this, "", "vif", vif)) begin
      `uvm_fatal(get_type_name(), "Didn't get handle to virtual interface vif")
    end
  endfunction


  virtual task run_phase(uvm_phase phase);
    vif.drv_cb.awvalid <= 1'b0;
    vif.drv_cb.wvalid  <= 1'b0;
    vif.drv_cb.bready  <= 1'b0;
    vif.drv_cb.arvalid <= 1'b0;
    vif.drv_cb.rready  <= 1'b0;

    wait (vif.aresetn == 1'b1);
    forever begin
      // 1. Get next item from the sequencer
      seq_item_port.get_next_item(req);
      if (req.kind == AXIL_READ) drive_read(req);
      else drive_write(req);

      seq_item_port.item_done();
    end

  endtask

  task drive_read(axil_seq_item t);
    @(vif.drv_cb);
    vif.drv_cb.araddr  <= t.addr;
    vif.drv_cb.arvalid <= 1'b1;

    do @(vif.drv_cb); while (!vif.drv_cb.arready);
    vif.drv_cb.arvalid <= 1'b0;
    vif.drv_cb.rready  <= 1'b1;


    do @(vif.drv_cb); while (!vif.drv_cb.rvalid);
    vif.drv_cb.rready <= 1'b0;
    t.data = vif.drv_cb.rdata;
    t.resp = vif.drv_cb.rresp;
  endtask

  task drive_write(axil_seq_item t);
    @(vif.drv_cb);
    // Present AW and W at the same time
    vif.drv_cb.awaddr  <= t.addr;
    vif.drv_cb.awvalid <= 1'b1;
    vif.drv_cb.wdata   <= t.data;
    vif.drv_cb.wstrb   <= t.strb;
    vif.drv_cb.wvalid  <= 1'b1;
    vif.drv_cb.bready  <= 1'b1;

    fork
      begin
        do @(vif.drv_cb); while (!vif.drv_cb.awready);
        vif.drv_cb.awvalid <= 1'b0;
      end
      begin
        do @(vif.drv_cb); while (!vif.drv_cb.wready);
        vif.drv_cb.wvalid <= 1'b0;
      end
    join

    do @(vif.drv_cb); while (!vif.drv_cb.bvalid);
    t.resp = vif.drv_cb.bresp;
    vif.drv_cb.bready <= 1'b0;

  endtask
endclass
