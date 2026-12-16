# =============================================================================
# AXI4-Stream async FIFO -- Verilator flow (waveform viewer: Surfer)
#
#   make help              this text (default target)
#   make check             show tool / UVM library versions and paths
#   make compile           build the simulator (rebuilds when a source changes)
#   make sim               compile if needed + run one test      -> sim.log
#   make sim_bug           same, with +bug_ready (expected FAIL)  -> sim_bug.log
#   make regress           run every seed in SEEDS               -> regress/*.log
#   make regress_all       every entry of TESTLIST + sim_bug -> regress/summary.txt
#   make wave              open the waveform in Surfer
#   make clean             remove everything this flow produced
#
# Variables (make <target> VAR=value):
#   UVM_TEST=<name>        UVM test name (default axis_fifo_smoke_test)
#   UVM_VERBOSITY=<level>  UVM_LOW / UVM_MEDIUM / UVM_HIGH
#   UVM_VER=v2020_3_1      packed UVM in ../../hvl/uvm_lib (v2017_1_0, v2020_3_1,
#                          v2020_3_2); the no-DPI variant is always used
#   SEED=<n>               random seed                      (default 1)
#   SEEDS="1 2 3"          seeds for make regress
#   TESTLIST=<file>        test list for make regress_all (../common/testlist.txt)
#   NO_WAVE=1              do not dump a waveform
#   WAVE_FMT=vcd|fst       waveform format (default vcd; fst falls back to vcd when
#                          lz4.h is not found, see below)
#   PLUSARGS="+a +b"       extra run-time plusargs
#   DEFINES="+define+X"    extra compile-time defines (e.g. +define+AXIS_SIDEBAND)
#   JOBS=<n>               parallel C++ build jobs          (default 8)
#
# Shared sources: ../common/rtl.f (DUT), ../common/tb_uvm.f (UVM testbench).
# ../../hvl/uvm_lib is the UVM packed for Verilator 5.054; use that version.
# The UVM TB randomizes with constraints, which Verilator solves with z3:
# z3 must be on PATH (brew install z3).
#
# Waveforms are VCD by default. WAVE_FMT=fst is smaller, but Verilator
# 5.054's FST writer needs lz4, which the Homebrew formula does not install:
# run 'brew install lz4' once first (the Makefile adds the Homebrew paths).
# =============================================================================

.DEFAULT_GOAL := help

# -----------------------------------------------------------------------------
# Test selection
# -----------------------------------------------------------------------------
UVM_TEST      ?= axis_fifo_smoke_test
UVM_VERBOSITY ?= UVM_MEDIUM
SEED          ?= 1
SEEDS         ?= 1 2 3 4 5
TESTLIST      ?= ../common/testlist.txt
NO_WAVE       ?= 0
PLUSARGS      ?=
DEFINES       ?=
JOBS          ?= 8
WAVE_FMT      ?= vcd

COMMON  = ../common
RTL_F   = $(COMMON)/rtl.f
TB_F    = $(COMMON)/tb_uvm.f

TB_TOP   = tb_top
PASS_STR = TEST PASSED
TB_RUN   = +UVM_TESTNAME=$(UVM_TEST) +UVM_VERBOSITY=$(UVM_VERBOSITY)

# -----------------------------------------------------------------------------
# UVM library
# -----------------------------------------------------------------------------
# Verilator cannot use a simulator vendor's UVM, so it compiles the packed,
# no-DPI UVM that ships with Verilator 5.054 (copied into ../../hvl/uvm_lib).
# With no DPI only +UVM_TESTNAME and +UVM_VERBOSITY work on the command line.
UVM_LIB  ?= $(abspath ../../hvl/uvm_lib)
UVM_VER  ?= v2020_3_1
UVM_PKG   = $(UVM_LIB)/uvm_pkg_all_$(UVM_VER)_nodpi.svh
VL_WANT   = 5.054

UVM_ARGS = +define+UVM_NO_DPI +incdir+$(UVM_LIB) $(UVM_PKG)

# -----------------------------------------------------------------------------
# Build
# -----------------------------------------------------------------------------
VERILATOR = verilator
SURFER    = surfer

# Homebrew (macOS): its headers/libraries are not on the compiler's default
# path, so hand them to the C++ build.
BREW_PREFIX := $(shell brew --prefix 2>/dev/null)
ifneq ($(BREW_PREFIX),)
  VL_CXX_PATHS = -CFLAGS -I$(BREW_PREFIX)/include -LDFLAGS -L$(BREW_PREFIX)/lib
endif

# FST needs lz4.h; without it fall back to VCD instead of failing the build
LZ4_H := $(firstword $(wildcard $(BREW_PREFIX)/include/lz4.h /usr/include/lz4.h /usr/local/include/lz4.h))
ifeq ($(WAVE_FMT),fst)
  ifeq ($(LZ4_H),)
    $(warning lz4.h not found, using VCD waveforms. For FST: brew install lz4 (macOS) or install liblz4-dev)
    override WAVE_FMT := vcd
  endif
endif

ifeq ($(WAVE_FMT),fst)
  VL_TRACE = --trace-fst +define+VCD
else ifeq ($(WAVE_FMT),vcd)
  # --trace-vcd on newer Verilator, --trace on older ones
  VL_TRACE = $(shell $(VERILATOR) --help 2>/dev/null | grep -q -- '--trace-vcd' && echo --trace-vcd || echo --trace) +define+VCD
else
  $(error WAVE_FMT must be fst or vcd, got '$(WAVE_FMT)')
endif

# one build dir per waveform / defines combination
BUILD = obj_dir/uvm_$(WAVE_FMT)$(if $(DEFINES),_$(subst +,,$(subst +define+,_,$(DEFINES))))
BIN   = $(BUILD)/V$(TB_TOP)
WAVE  = $(TB_TOP).$(WAVE_FMT)

# every file named in the filelists (comments and +incdir lines skipped)
# plus the `include'd class files, for rebuilds
SRCS = $(shell grep -hvE '^[[:space:]]*(//|\+)' $(RTL_F) $(TB_F) 2>/dev/null) \
       $(wildcard ../../hvl/uvm/*/*.sv)

# +define+BUG_INJECT only compiles the bug logic in; it stays off until
# the run passes +bug_ready.
VL_FLAGS = --timing --assert $(VL_TRACE) -j $(JOBS) \
           --timescale 1ns/1ps --top-module $(TB_TOP) --Mdir $(BUILD) \
           -Wno-fatal -Wno-lint -Wno-style \
           +define+BUG_INJECT $(DEFINES) $(VL_CXX_PATHS) --binary

$(BIN): $(SRCS) $(RTL_F) $(TB_F)
	@mkdir -p $(BUILD)
	$(VERILATOR) $(VL_FLAGS) $(UVM_ARGS) -f $(RTL_F) -f $(TB_F) > compile.log 2>&1 \
	    || (tail -30 compile.log; echo ">>> compile FAILED, see compile.log"; exit 1)
	@echo ">>> build OK: $(BIN)"

compile: $(BIN)

# -----------------------------------------------------------------------------
# Run
# -----------------------------------------------------------------------------
RUN_ARGS = $(TB_RUN) +verilator+seed+$(SEED) +verilator+error+limit+100000 \
           $(PLUSARGS)

sim: $(BIN)
	$(BIN) $(RUN_ARGS) $(if $(filter 1,$(NO_WAVE)),+NO_WAVE,+WAVEFILE=$(WAVE)) > sim.log 2>&1; cat sim.log
	@grep -q "$(PASS_STR)" sim.log && echo ">>> PASS (seed $(SEED), waveform $(WAVE))" \
	    || (echo ">>> FAIL, see sim.log"; exit 1)

# bug run: expected to FAIL; +NO_WAVE keeps the clean run's waveform
sim_bug: $(BIN)
	-$(BIN) $(RUN_ARGS) +bug_ready +NO_WAVE > sim_bug.log 2>&1
	@grep -q "$(PASS_STR)" sim_bug.log && (echo ">>> bug NOT detected, see sim_bug.log"; exit 1) \
	    || echo ">>> bug detected as expected (sim_bug.log)"

regress: $(BIN)
	@mkdir -p regress; fail=0; \
	for s in $(SEEDS); do \
	    $(BIN) $(TB_RUN) +verilator+seed+$$s +verilator+error+limit+100000 +NO_WAVE \
	        $(PLUSARGS) > regress/seed_$$s.log 2>&1; \
	    if grep -q "$(PASS_STR)" regress/seed_$$s.log; then echo "seed $$s: PASS"; \
	    else echo "seed $$s: FAIL (regress/seed_$$s.log)"; fail=1; fi; \
	done; exit $$fail

# every test list entry, then the bug check
regress_all:
	@bash ../common/regress.sh "$(MAKE) --no-print-directory" $(TESTLIST); st=$$?; \
	echo ">>> summary: regress/summary.txt"; exit $$st

wave:
	@test -f $(WAVE) || (echo "$(WAVE) not found, run 'make sim' first"; exit 1)
	$(SURFER) $(WAVE) &

check:
	@echo "verilator : $$($(VERILATOR) --version 2>/dev/null || echo 'NOT FOUND on PATH')"
	@$(VERILATOR) --version 2>/dev/null | grep -q " $(VL_WANT) " \
	    || echo "            warning: ../../hvl/uvm_lib was packed for Verilator $(VL_WANT)"
	@echo "surfer    : $$(command -v $(SURFER) || echo 'NOT FOUND on PATH')"
	@echo "z3        : $$(command -v z3 || echo 'NOT FOUND on PATH (needed for randomize() with constraints)')"
	@echo "waveform  : $(WAVE_FMT)$(if $(LZ4_H), (lz4: $(LZ4_H)), (lz4.h not found: FST unavailable))"
	@echo "UVM_LIB   : $(UVM_LIB)"
	@test -f $(UVM_PKG) && echo "UVM_PKG   : $(UVM_PKG) (ok)" || echo "UVM_PKG   : $(UVM_PKG) (MISSING)"
	@echo "TB        : top $(TB_TOP), $(TB_F)"

clean:
	rm -rf obj_dir regress
	rm -f *.log *.fst *.vcd

help:
	@awk 'NR > 1 && /^# =====/ { exit } NR > 1 { sub(/^# ?/, ""); print }' Makefile

.PHONY: help check compile sim sim_bug regress regress_all wave clean
