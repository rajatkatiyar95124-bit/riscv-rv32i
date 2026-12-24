IVERILOG := iverilog -g2012 -Wall -I rtl
VVP      := vvp
SIM_DIR  := sim

RTL_CORE := rtl/alu.sv rtl/regfile.sv rtl/imm_gen.sv rtl/control.sv rtl/alu_control.sv rtl/imem.sv rtl/dmem.sv
RTL_ALL  := $(RTL_CORE) rtl/cpu_top.sv
RTL_PIPE := $(RTL_CORE) rtl/forwarding_unit.sv rtl/hazard_unit.sv rtl/cpu_pipe.sv

.PHONY: all test wave lint synth clean

all: test

test:
	$(IVERILOG) -o $(SIM_DIR)/alu.vvp        rtl/alu.sv tb/tb_alu.sv
	$(VVP) $(SIM_DIR)/alu.vvp
	$(IVERILOG) -o $(SIM_DIR)/regfile.vvp    rtl/regfile.sv tb/tb_regfile.sv
	$(VVP) $(SIM_DIR)/regfile.vvp
	$(IVERILOG) -o $(SIM_DIR)/imm_gen.vvp    rtl/imm_gen.sv tb/tb_imm_gen.sv
	$(VVP) $(SIM_DIR)/imm_gen.vvp
	$(IVERILOG) -o $(SIM_DIR)/control.vvp    rtl/control.sv rtl/alu_control.sv tb/tb_control.sv
	$(VVP) $(SIM_DIR)/control.vvp
	$(IVERILOG) -o $(SIM_DIR)/dmem.vvp       rtl/dmem.sv tb/tb_dmem.sv
	$(VVP) $(SIM_DIR)/dmem.vvp
	$(IVERILOG) -o $(SIM_DIR)/cpu_top.vvp    $(RTL_ALL) tb/tb_cpu_top.sv
	$(VVP) $(SIM_DIR)/cpu_top.vvp
	$(IVERILOG) -o $(SIM_DIR)/fib.vvp        $(RTL_ALL) tb/tb_fib.sv
	$(VVP) $(SIM_DIR)/fib.vvp
	$(IVERILOG) -o $(SIM_DIR)/hazard_fwd.vvp rtl/forwarding_unit.sv rtl/hazard_unit.sv tb/tb_hazard_fwd.sv
	$(VVP) $(SIM_DIR)/hazard_fwd.vvp
	$(IVERILOG) -o $(SIM_DIR)/cpu_pipe.vvp   $(RTL_ALL) rtl/forwarding_unit.sv rtl/hazard_unit.sv rtl/cpu_pipe.sv tb/tb_cpu_pipe.sv
	$(VVP) $(SIM_DIR)/cpu_pipe.vvp

wave:
	gtkwave $(SIM_DIR)/cpu_pipe.vcd &

lint:
	verilator --lint-only -Wall -Irtl --top-module cpu_top $(RTL_ALL)
	verilator --lint-only -Wall -Irtl --top-module cpu_pipe $(RTL_PIPE)

synth:
	yosys -s synth/synth.ys
	yosys -s synth/synth_pipe.ys

clean:
	rm -f $(SIM_DIR)/*.vvp $(SIM_DIR)/*.vcd