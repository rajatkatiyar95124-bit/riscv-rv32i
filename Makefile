IVERILOG = iverilog -g2012 -Wall -I rtl
VVP      = vvp
SIM_DIR  = sim

RTL_ALL  = rtl/alu.sv rtl/regfile.sv rtl/imm_gen.sv rtl/control.sv \
           rtl/alu_control.sv rtl/imem.sv rtl/dmem.sv rtl/cpu_top.sv

.PHONY: all test wave lint synth clean

all: test

test:
	$(IVERILOG) -o $(SIM_DIR)/alu.vvp     rtl/alu.sv tb/tb_alu.sv
	$(VVP) $(SIM_DIR)/alu.vvp
	$(IVERILOG) -o $(SIM_DIR)/regfile.vvp rtl/regfile.sv tb/tb_regfile.sv
	$(VVP) $(SIM_DIR)/regfile.vvp
	$(IVERILOG) -o $(SIM_DIR)/imm_gen.vvp rtl/imm_gen.sv tb/tb_imm_gen.sv
	$(VVP) $(SIM_DIR)/imm_gen.vvp
	$(IVERILOG) -o $(SIM_DIR)/control.vvp rtl/control.sv rtl/alu_control.sv tb/tb_control.sv
	$(VVP) $(SIM_DIR)/control.vvp
	$(IVERILOG) -o $(SIM_DIR)/dmem.vvp    rtl/dmem.sv tb/tb_dmem.sv
	$(VVP) $(SIM_DIR)/dmem.vvp
	$(IVERILOG) -o $(SIM_DIR)/cpu_top.vvp $(RTL_ALL) tb/tb_cpu_top.sv
	$(VVP) $(SIM_DIR)/cpu_top.vvp
	$(IVERILOG) -o $(SIM_DIR)/fib.vvp     $(RTL_ALL) tb/tb_fib.sv
	$(VVP) $(SIM_DIR)/fib.vvp

wave:
	gtkwave $(SIM_DIR)/cpu_top.vcd

lint:
	verilator --lint-only -Wall -Irtl --top-module cpu_top $(RTL_ALL)

synth:
	yosys -s synth/synth.ys

clean:
	rm -f $(SIM_DIR)/*.vvp $(SIM_DIR)/*.vcd