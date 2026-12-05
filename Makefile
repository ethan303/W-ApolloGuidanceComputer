DC		  := dc_shell
VCS       := vcs

ALU_SRCS	   := rtl/alu/wagc_alu.sv
MAD_SRCS	   := rtl/mad/wagc_mad.sv
CTRL_UNIT_SRCS := rtl/ctrl_unit/wagc_ctrl_unit.sv
RAM_SRCS	   := rtl/ram/wagc_ram.sv
ROM_SRCS	   := rtl/rom/wagc_rom.sv
TOP_SRCS	   := rtl/top/wagc_top.sv
REG_SRCS	   := rtl/reg_file/wagc_reg_file.sv
ALL_SRCS	   := $(ALU_SRCS) $(MAD_SRCS) $(CTRL_UNIT_SRCS) $(RAM_SRCS) $(ROM_SRCS) $(TOP_SRCS) $(REG_SRCS)

ALU_TB		   := rtl/alu/tb/wagc_alu_tb.sv
MAD_TB		   := rtl/mad/tb/wagc_mad_tb.sv
CTRL_UNIT_TB   := rtl/ctrl_unit/tb/wagc_ctrl_unit_tb.sv
RAM_TB   	   := rtl/ram/tb/wagc_ram_tb.sv
ROM_TB		   := rtl/rom/tb/wagc_rom_tb.sv
TOP_TB         := rtl/top/tb/wagc_top_tb.sv

BUILD_DIR      := ./build
VAGC_PATH	   := ./virtualagc
YUL_PATH	   := $(VAGC_PATH)/yaYUL
YUL_EXE		   := $(YUL_PATH)/yaYUL
YUL_BIN		   := $(BUILD_DIR)/wagc_program.agc.bin
AGC_PROG	   := rtl/top/wagc_program.agc
TOP_SIMV       := $(BUILD_DIR)/wagc_top_simv

.PHONY: all alu_tb mad_tb ctrl_unit_tb ram_tb rom_tb tests compile_top compile_asm

all: tests

# Top Testbench
$(BUILD_DIR):
	mkdir $(BUILD_DIR)

$(TOP_SIMV): | $(BUILD_DIR)
	$(VCS) -sverilog -full64 -debug_acc+all $(TOP_TB) $(ALL_SRCS) -o $(TOP_SIMV)

$(YUL_EXE):
	$(MAKE) -C $(VAGC_PATH) yaYUL

$(YUL_BIN): $(YUL_EXE) | $(BUILD_DIR) # ensure that yaYUL (assembler) is compiled
	$(YUL_EXE) $(AGC_PROG) > $(BUILD_DIR)/wagc_program.lst
	mv rtl/top/wagc_program.agc.* $(BUILD_DIR)

compile_top: $(TOP_SIMV)

compile_asm: $(YUL_BIN)
	
top_tb: compile_top compile_asm
	python scripts/wagc_prog_gen.py $(YUL_BIN)
	$(TOP_SIMV)

top_tb_gui: compile_top
	$(TOP_SIMV) -gui &



# Module Verification Testbenches
tests: alu_tb mad_tb ctrl_unit_tb ram_tb rom_tb

alu_tb:
	$(VCS) -sverilog -full64 -debug_acc+all $(ALU_TB) $(ALU_SRCS) -o build/alu_simv
	./build/alu_simv

mad_tb:
	$(VCS) -sverilog -full64 -debug_acc+all $(MAD_TB) $(MAD_SRCS) -o build/mad_simv
	./build/mad_simv

ctrl_unit_tb:
	$(VCS) -sverilog -full64 -debug_acc+all $(CTRL_UNIT_TB) $(CTRL_UNIT_SRCS) -o build/ctrl_unit_simv
	./build/ctrl_unit_simv

ram_tb:
	$(VCS) -sverilog -full64 -debug_acc+all $(RAM_TB) $(RAM_SRCS) -o build/ram_simv
	./build/ram_simv

rom_tb:
	$(VCS) -sverilog -full64 -debug_acc+all $(ROM_TB) $(ROM_SRCS) -o build/rom_simv
	./build/rom_simv

clean:
	rm -rf build
	