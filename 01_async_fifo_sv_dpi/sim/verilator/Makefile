# =============================================================================
# Async FIFO -- Verilator flow (waveform viewer: Surfer)
# Class-based SV testbench, scoreboard with a DPI-C golden model
#
#   make help              this text (default target)
#   make check             show tool versions and paths
#   make compile           build the simulator (rebuilds when a source changes)
#   make sim               compile if needed + run tests 1-7      -> sim.log
#   make sim_bug           same, with +drop_nth=5 (expected FAIL) -> sim_bug.log
#   make all               sim with REF_MODEL=c, sv and both, then sim_bug
#   make wave              open the waveform in Surfer
#   make clean             remove everything this flow produced
#
# Variables (make <target> VAR=value):
#   REF_MODEL=c|sv|both    C model through DPI-C (default), SV queue, or both
#                          cross-checked
#   LOG_LEVEL=0|1|2        monitor printing                 (default 0)
#   NO_WAVE=1              do not dump a waveform
#   PLUSARGS="+a +b"       extra run-time plusargs
#   DEFINES="+define+X"    extra compile-time defines
#
# Shared sources: ../common/rtl.f (DUT), ../common/tb.f (testbench),
# ../../hvl/dpi/fifo_model.c (C golden model).
# =============================================================================

VERILATOR ?= verilator
SURFER    ?= surfer
REF_MODEL ?= c
LOG_LEVEL ?= 0
NO_WAVE   ?= 0
PLUSARGS  ?=
DEFINES   ?=

COMMON = ../common
TB_TOP = tb_top
BIN    = obj_dir/V$(TB_TOP)
WAVE   = tb.vcd
SRCS   = $(wildcard ../../hdl/*.sv ../../hvl/*/*.sv ../../hvl/dpi/*.c)

VL_FLAGS = --binary --timing --trace -j 0 -Wno-fatal -Wno-lint -Wno-style \
           --timescale 1ns/1ps +define+VCD +define+BUG_INJECT $(DEFINES)

RUN_ARGS = +verilator+error+limit+100000 +REF_MODEL=$(REF_MODEL) \
           +LOG_LEVEL=$(LOG_LEVEL) $(PLUSARGS)

.DEFAULT_GOAL := help

compile: $(BIN)

$(BIN): $(SRCS) $(COMMON)/rtl.f $(COMMON)/tb.f
	$(VERILATOR) $(VL_FLAGS) --top-module $(TB_TOP) --Mdir obj_dir -o V$(TB_TOP) \
	    -f $(COMMON)/rtl.f -f $(COMMON)/tb.f ../../hvl/dpi/fifo_model.c > compile.log 2>&1 \
	    || (tail -30 compile.log; exit 1)

sim: $(BIN)
	@$(BIN) $(RUN_ARGS) $(if $(filter 1,$(NO_WAVE)),+NO_WAVE,+WAVEFILE=$(WAVE)) > sim.log 2>&1; \
	grep "SCB\] [0-9]* reads" sim.log; \
	grep -q "TEST PASSED" sim.log && echo ">>> PASS (REF_MODEL=$(REF_MODEL))" \
	    || (echo ">>> FAIL (REF_MODEL=$(REF_MODEL)), see sim.log"; exit 1)

sim_bug: $(BIN)
	@$(BIN) $(RUN_ARGS) +drop_nth=5 +NO_WAVE > sim_bug.log 2>&1; \
	grep "SCB\] [0-9]* reads" sim_bug.log; \
	grep -q "TEST FAILED" sim_bug.log && echo ">>> bug caught (expected)" \
	    || (echo ">>> bug NOT caught, see sim_bug.log"; exit 1)

all:
	@for m in c sv both; do $(MAKE) --no-print-directory sim REF_MODEL=$$m NO_WAVE=1 || exit 1; done
	@$(MAKE) --no-print-directory sim_bug

wave:
	@test -f $(WAVE) || (echo "$(WAVE) not found, run 'make sim' first"; exit 1)
	$(SURFER) $(WAVE) &

check:
	@echo "verilator : $$($(VERILATOR) --version 2>/dev/null || echo 'NOT FOUND on PATH')"
	@echo "surfer    : $$(command -v $(SURFER) || echo 'NOT FOUND on PATH')"
	@echo "TB        : top $(TB_TOP), $(COMMON)/tb.f, ../../hvl/dpi/fifo_model.c"

clean:
	rm -rf obj_dir
	rm -f *.log *.vcd

help:
	@awk 'NR > 1 && /^# =====/ { exit } NR > 1 { sub(/^# ?/, ""); print }' Makefile

.PHONY: help check compile sim sim_bug all wave clean
