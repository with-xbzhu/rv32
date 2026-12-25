# Run from the RV32 root (where soc.f is).
TEST ?= sanity
CROSS ?= riscv-none-elf-
MARCH ?= rv32i_zicsr
FSDB ?= 1
DUMP ?= $(FSDB)
TRACE ?= 1
MAX_CYCLES ?= 10000
VCS ?= vcs
VERDI ?= verdi
VCS_FLAGS ?= -full64 -sverilog -debug_access+all -kdb
SIMV = sim/build/simv

ifeq ($(FSDB),1)
FSDB_ARG = +define+FSDB
endif
ifeq ($(DUMP),1)
DUMP_ARG = +DUMP
endif
ifeq ($(TRACE),1)
TRACE_ARG = +TRACE
endif

.PHONY: dirs compile hex run test wave clean

dirs:
	mkdir -p sim/build sim/logs sim/waves sim/hex

compile: dirs
	$(VCS) $(VCS_FLAGS) $(FSDB_ARG) -f filelist/soc.f sim/tb/tb_soc.sv -top tb_soc -timescale=1ns/1ps -o $(SIMV) -l sim/logs/compile.log

hex: dirs
	$(CROSS)gcc -march=$(MARCH) -mabi=ilp32 -nostdlib -nostartfiles -Wl,--build-id=none,--no-relax,-T,sim/linker.ld -o sim/build/$(TEST).elf sim/tests/$(TEST).S
	$(CROSS)objcopy -O binary sim/build/$(TEST).elf sim/build/$(TEST).bin
	python3 sim/scripts/bin2hex.py sim/build/$(TEST).bin sim/hex/$(TEST).hex

run: dirs
	./$(SIMV) +HEX=sim/hex/$(TEST).hex +REF=sim/ref/$(TEST).ref +WAVE=sim/waves/$(TEST).fsdb +MAX_CYCLES=$(MAX_CYCLES) $(DUMP_ARG) $(TRACE_ARG) -l sim/logs/$(TEST).log

test: hex compile
	$(MAKE) -f sim/Makefile run TEST=$(TEST) DUMP=$(DUMP) TRACE=$(TRACE) MAX_CYCLES=$(MAX_CYCLES)

wave:
	$(VERDI) -dbdir $(SIMV).daidir -ssf sim/waves/$(TEST).fsdb &

clean:
	rm -rf sim/build sim/logs sim/waves
