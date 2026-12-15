# =============================================================================
# Async FIFO -- VCS flow (waveform viewer: Verdi)
# Class-based SV testbench, scoreboard with a DPI-C golden model
#
#   make help              this text (default target)
#   make check             show tool paths
#   make compile           build simv (rebuilds when a source changes)
#   make sim               compile if needed + run tests 1-7      -> sim.log
#   make sim_bug           same, with +drop_nth=5 (expected FAIL) -> sim_bug.log
#   make all               sim with REF_MODEL=c, sv and both, then sim_bug
#   make wave              open the waveform in Verdi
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
# Tool setup (tcsh): edit env_vcs.cshrc for your installation, then source it.
# Shared sources: ../common/rtl.f (DUT), ../common/tb.f (testbench),
# ../../hvl/dpi/fifo_model.c (C golden model).
# =============================================================================

REF_MODEL ?= c
LOG_LEVEL ?= 0
NO_WAVE   ?= 0
PLUSARGS  ?=
DEFINES   ?=

COMMON = ../common
TB_TOP = tb_top
BIN    = ./simv
WAVE   = tb.fsdb
SRCS   = $(wildcard ../../hdl/*.sv ../../hvl/*/*.sv ../../hvl/dpi/*.c)

VCS   = $(VCS_HOME)/bin/vcs
VERDI = $(VERDI_HOME)/bin/verdi

VCS_FLAGS = -full64 -sverilog -debug_access+all -kdb +vcs+lic+wait \
            -override_timescale=1ns/10ps +define+FSDB +define+BUG_INJECT $(DEFINES)

RUN_ARGS = +REF_MODEL=$(REF_MODEL) +LOG_LEVEL=$(LOG_LEVEL) $(PLUSARGS)

.DEFAULT_GOAL := help

compile: $(BIN)

$(BIN): $(SRCS) $(COMMON)/rtl.f $(COMMON)/tb.f
	$(VCS) $(VCS_FLAGS) -top $(TB_TOP) -o $(BIN) -f $(COMMON)/rtl.f -f $(COMMON)/tb.f \
	    ../../hvl/dpi/fifo_model.c -l compile.log

sim: $(BIN)
	$(BIN) $(RUN_ARGS) $(if $(filter 1,$(NO_WAVE)),+NO_WAVE) +fsdbfile+$(WAVE) -l sim.log
	@grep -q "TEST PASSED" sim.log && echo ">>> PASS (REF_MODEL=$(REF_MODEL))" \
	    || (echo ">>> FAIL (REF_MODEL=$(REF_MODEL)), see sim.log"; exit 1)

sim_bug: $(BIN)
	$(BIN) $(RUN_ARGS) +drop_nth=5 +NO_WAVE -l sim_bug.log
	@grep -q "TEST FAILED" sim_bug.log && echo ">>> bug caught (expected)" \
	    || (echo ">>> bug NOT caught, see sim_bug.log"; exit 1)

all:
	@for m in c sv both; do $(MAKE) --no-print-directory sim REF_MODEL=$$m NO_WAVE=1 || exit 1; done
	@$(MAKE) --no-print-directory sim_bug

wave:
	@test -f $(WAVE) || (echo "$(WAVE) not found, run 'make sim' first"; exit 1)
	$(VERDI) -sv -dbdir ./simv.daidir -ssf $(WAVE) &

check:
	@echo "VCS_HOME   : $${VCS_HOME:-NOT SET (source env_vcs.cshrc)}"
	@echo "VERDI_HOME : $${VERDI_HOME:-NOT SET (source env_vcs.cshrc)}"
	@test -x $(VCS) && $(VCS) -ID 2>/dev/null | head -3 || echo "vcs        : NOT FOUND at $(VCS)"

clean:
	rm -rf simv simv.daidir csrc ucli.key DVEfiles verdiLog novas.* verdi_config_file
	rm -f *.log *.fsdb

help:
	@awk 'NR > 1 && /^# =====/ { exit } NR > 1 { sub(/^# ?/, ""); print }' Makefile

.PHONY: help check compile sim sim_bug all wave clean
