VERILOG_FILES = file.f
MODULE_NAME = tb_apb_slave
OUTPUT_NAME = tb_apb_slave

all: compile simulate view

compile:
	iverilog -g2012 -o $(OUTPUT_NAME).vvp -f $(VERILOG_FILES)
	@echo "Compilation finished."

simulate:
	vvp $(OUTPUT_NAME).vvp
	@echo "Simulation finished."

view: simulate
	gtkwave ${OUTPUT_NAME}.vcd &
	@echo "Waveform viewer opened."

clean:
	rm -f $(OUTPUT_NAME).vvp $(OUTPUT_NAME).vcd
	@echo "Cleaned up generated files."

.PHONY: all compile simulate view clean