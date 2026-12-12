typedef enum bit {
  AXIL_READ,
  AXIL_WRITE
} axil_kind_e;

class axil_seq_item extends uvm_sequence_item;

  rand axil_kind_e kind;
  rand bit [11:0] addr;
  rand bit [31:0] data;
  rand bit [3:0] strb;

  logic [1:0] resp;


  `uvm_object_utils(axil_seq_item)

  function new(string name = "axil_seq_item");
    super.new(name);
  endfunction

  constraint c_align {addr[1:0] == 2'b00;}
  constraint c_range {soft addr < 12'h400;}
  constraint c_strb {soft strb == 4'hF;}

  virtual function string convert2string();
    return $sformatf("%s addr=0x%03h data=0x%08h strb=0x%h resp=%0d", kind.name(), addr, data, strb,
                     resp);
  endfunction


endclass
