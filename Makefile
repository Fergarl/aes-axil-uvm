UVM_HOME ?= $(HOME)/tools/1800.2-2017-1.0/src
TOP      ?= tb_top
TEST     ?= hello_test
SEED     ?= 1

VFLAGS = --binary -j 0 -Wno-fatal \
         +define+UVM_NO_DPI \
         +incdir+$(UVM_HOME) \
         --top-module $(TOP)

SRCS = $(UVM_HOME)/uvm_pkg.sv \
       tb/smoke/tb_top.sv

.PHONY: smoke clean

smoke: obj_dir/V$(TOP)
	./obj_dir/V$(TOP) +UVM_TESTNAME=$(TEST) +verilator+seed+$(SEED)

obj_dir/V$(TOP): $(SRCS)
	verilator $(VFLAGS) $(SRCS)

clean:
	rm -rf obj_dir obj_axil *.fst


AES_RTL = $(wildcard third_party/aes/src/rtl/*.v)
RTL     = rtl/aes_axil_bridge.sv rtl/aes_axil_top.sv $(AES_RTL)

.PHONY: axil_smoke
axil_smoke:
	verilator --binary -j 0 -Wno-fatal --trace-fst -Mdir obj_axil --top-module tb_axil_smoke $(RTL) tb/smoke/tb_axil_smoke.sv
	./obj_axil/Vtb_axil_smoke

	.PHONY: lint
lint:
	verilator --lint-only --timing --timescale 1ns/1ps -Wno-fatal +define+UVM_NO_DPI +incdir+$(UVM_HOME) +incdir+tb/uvm/agent $(UVM_HOME)/uvm_pkg.sv tb/uvm/agent/axil_if.sv tb/uvm/agent/axil_pkg.sv