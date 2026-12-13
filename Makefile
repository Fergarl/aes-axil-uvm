# ======================================================================
#  aes-axil-uvm Makefile
# ======================================================================

# ---------------- configuration ----------------
UVM_HOME ?= $(HOME)/tools/1800.2-2017-1.0/src
SEED     ?= 1
TOP      ?= tb_top
TEST     ?= hello_test
UTEST    ?= aes_read_id_test

# ---------------- common Verilator flags ----------------
VCOMMON  = -j 0 -Wno-fatal --timescale 1ns/1ps
UVM_DEFS = +define+UVM_NO_DPI +incdir+$(UVM_HOME)
TB_INC   = +incdir+tb/uvm +incdir+tb/uvm/agent +incdir+tb/uvm/env \
           +incdir+tb/uvm/seq +incdir+tb/uvm/tests

# ---------------- sources ----------------
AES_RTL  = $(wildcard third_party/aes/src/rtl/*.v)
RTL      = rtl/aes_axil_bridge.sv rtl/aes_axil_top.sv $(AES_RTL)
UVM_PKGS = $(UVM_HOME)/uvm_pkg.sv tb/uvm/agent/axil_if.sv \
           tb/uvm/agent/axil_pkg.sv tb/uvm/aes_tb_pkg.sv

.PHONY: smoke axil_smoke lint uvm clean

# ---------------- 1. UVM hello smoke test ----------------
smoke:
	verilator --binary $(VCOMMON) $(UVM_DEFS) -Mdir obj_dir --top-module $(TOP) \
	  $(UVM_HOME)/uvm_pkg.sv tb/smoke/tb_top.sv
	./obj_dir/V$(TOP) +UVM_TESTNAME=$(TEST) +verilator+seed+$(SEED)

# ---------------- 2. directed AXI smoke test (no UVM) ----------------
axil_smoke:
	verilator --binary $(VCOMMON) --trace-fst -Mdir obj_axil --top-module tb_axil_smoke \
	  $(RTL) tb/smoke/tb_axil_smoke.sv
	./obj_axil/Vtb_axil_smoke

# ---------------- 3. lint of the whole UVM testbench ----------------
lint:
	verilator --lint-only --timing $(VCOMMON) $(UVM_DEFS) $(TB_INC) $(UVM_PKGS)

# ---------------- 4. full UVM simulation ----------------
#   make uvm                      -> default test
#   make uvm UTEST=xxx SEED=42    -> another test / seed
uvm:
	verilator --binary $(VCOMMON) --trace-fst $(UVM_DEFS) $(TB_INC) -Mdir obj_uvm \
	  --top-module tb_uvm_top $(UVM_PKGS) $(RTL) tb/uvm/tb_uvm_top.sv
	./obj_uvm/Vtb_uvm_top +UVM_TESTNAME=$(UTEST) +verilator+seed+$(SEED)

clean:
	rm -rf obj_dir obj_axil obj_uvm *.fst