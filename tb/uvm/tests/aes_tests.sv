class aes_base_test extends uvm_test;
  `uvm_component_utils(aes_base_test)

  aes_env env;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    env = aes_env::type_id::create("env", this);
  endfunction

  function void end_of_elaboration_phase(uvm_phase phase);
    super.end_of_elaboration_phase(phase);
    uvm_root::get().print_topology();
  endfunction


endclass

class aes_read_id_test extends aes_base_test;
  `uvm_component_utils(aes_read_id_test)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  virtual task run_phase(uvm_phase phase);

    aes_read_id_seq id_seq;

    id_seq = aes_read_id_seq::type_id::create("id_seq");
    phase.raise_objection(this);
    id_seq.start(env.agent.sqr);
    #100ns;
    phase.drop_objection(this);

  endtask

endclass

class aes_f2_test extends aes_base_test;
  `uvm_component_utils(aes_f2_test)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  virtual task run_phase(uvm_phase phase);

    aes_f2_config_readback_seq readback_seq;

    readback_seq = aes_f2_config_readback_seq::type_id::create("readback_seq");
    phase.raise_objection(this);
    readback_seq.start(env.agent.sqr);
    #100ns;
    phase.drop_objection(this);


  endtask

endclass
