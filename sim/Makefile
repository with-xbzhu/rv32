.DEFAULT_GOAL := test

TEST ?= sanity

# Use TEST.srcs when present; otherwise use TEST.S.
ifndef SRCS
SRC_LIST := sim/tests/$(TEST).srcs
ifneq ($(wildcard $(SRC_LIST)),)
SRCS := $(shell cat $(SRC_LIST))
else
SRCS := sim/tests/$(TEST).S
endif
endif

# Toolchain
CROSS   ?= riscv-none-embed-
CC      := $(CROSS)gcc
OBJCOPY := $(CROSS)objcopy
OBJDUMP := $(CROSS)objdump
SIZE    := $(CROSS)size

# RISC-V configuration 
ARCH ?= rv32i
ABI  ?= ilp32

CFLAGS := \
	-march=$(ARCH) \
	-mabi=$(ABI) \
	-ffreestanding \
	-fno-builtin \
	-fno-pic \
	-mno-relax \
	-Wall \
	-Wextra

LDFLAGS := \
	-nostdlib \
	-nostartfiles \
	-Wl,--build-id=none,--no-relax,-T,sim/linker.ld

# VCS / Verdi configuration
VCS         ?= vcs
VERDI       ?= verdi
VCS_FLAGS   ?= -full64 -sverilog -debug_access+all -kdb
FSDB        ?= 1
DUMP        ?= 1
TRACE       ?= 1
UART_TEST   ?= 0
MAX_CYCLES  ?= 500000

# Output files 
BUILD_DIR   := sim/build
LOG_DIR     := sim/logs
WAVE_DIR    := sim/waves
HEX_DIR     := sim/hex
VCS_DIR     := sim/vcs
ELF         := $(BUILD_DIR)/$(TEST).elf
BIN         := $(BUILD_DIR)/$(TEST).bin
HEX         := $(HEX_DIR)/$(TEST).hex
SIMV        := $(VCS_DIR)/simv
FILELIST    := $(VCS_DIR)/soc.f

# Runtime arguments
FSDB_DEFINE := $(if $(filter 1,$(FSDB)),+define+FSDB,)
DUMP_ARG    := $(if $(filter 1,$(DUMP)),+DUMP,)
TRACE_ARG   := $(if $(filter 1,$(TRACE)),+TRACE,)
UART_ARG    := $(if $(filter 1,$(UART_TEST)),+UART_TEST,)


#########################################################################################
.PHONY: all dirs elf bin hex compile run test disasm wave clean

all: test

dirs:
	mkdir -p $(BUILD_DIR) $(LOG_DIR) $(WAVE_DIR) $(HEX_DIR) $(VCS_DIR)

# 测试程序 -> elf
elf: dirs
	@echo "[ELF] Sources: $(SRCS)"
	$(CC) $(CFLAGS) $(LDFLAGS) -o $(ELF) $(SRCS)

# elf -> bin.
bin: elf
	$(OBJCOPY) -O binary $(ELF) $(BIN)

# bin -> hex
hex: bin
	python3 sim/scripts/bin2hex.py $(BIN) $(HEX)

# 反编译
disasm: elf
	$(OBJDUMP) -d -M no-aliases $(ELF) \
		> $(BUILD_DIR)/$(TEST).dis
	cat $(BUILD_DIR)/$(TEST).dis

# RTL编译
compile: dirs
	python3 sim/scripts/gen_vcs_filelist.py filelist/soc.f $(FILELIST)
	cd $(VCS_DIR) && \
	$(VCS) \
		$(VCS_FLAGS) \
		$(FSDB_DEFINE) \
		-f $(abspath $(FILELIST)) \
		$(abspath sim/tb/tb_soc.sv) \
		-top tb_soc \
		-timescale=1ns/1ps \
		-o simv \
		-l $(abspath $(LOG_DIR)/compile.log)

# 仿真
run: dirs
	@echo "[RUN] TEST=$(TEST)"
	cd $(VCS_DIR) && \
	./simv \
		+HEX=$(abspath $(HEX)) \
		+REF=$(abspath sim/ref/$(TEST).ref) \
		+WAVE=$(abspath $(WAVE_DIR)/$(TEST).fsdb) \
		+MAX_CYCLES=$(MAX_CYCLES) \
		$(DUMP_ARG) \
		$(TRACE_ARG) \
		$(UART_ARG) \
		-l $(abspath $(LOG_DIR)/$(TEST).log)

# 测试全流程
test: hex compile
	$(MAKE) -f sim/Makefile run \
		TEST=$(TEST) \
		HEX=$(HEX) \
		DUMP=$(DUMP) \
		TRACE=$(TRACE) \
		UART_TEST=$(UART_TEST) \
		MAX_CYCLES=$(MAX_CYCLES)

# verdi
wave:
	cd $(VCS_DIR) && \
	$(VERDI) \
		-dbdir simv.daidir \
		-ssf $(abspath $(WAVE_DIR)/$(TEST).fsdb) &

clean:
	rm -rf $(BUILD_DIR) $(LOG_DIR) $(WAVE_DIR) $(VCS_DIR)