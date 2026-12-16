# =============================================================================
# AXI4-Stream async FIFO -- VCS flow (waveform viewer: Verdi)
#
#   make help              this text (default target)
#   make check             show tool paths and the UVM that VCS will use
#   make compile           build simv (rebuilds when a source changes)
#   make sim               compile if needed + run one test      -> sim.log
#   make sim_bug           same, with +bug_ready (expected FAIL)  -> sim_bug.log
#   make regress           run every seed in SEEDS               -> regress/*.log
#   make regress_all       every entry of TESTLIST + sim_bug -> regress/summary.txt
#   make wave              open tb_top.fsdb in Verdi
#   make wave_bug          open bug.fsdb in Verdi
#   make clean             remove everything this flow produced
#
# Variables (make <target> VAR=value):
#   UVM_TEST=<name>        UVM test name (default axis_fifo_smoke_test)
#   UVM_VERBOSITY=<level>  UVM_LOW / UVM_MEDIUM / UVM_HIGH
#   VCS_UVM=uvm-1.2        -ntb_opts value: VCS's built-in UVM
#   SEED=<n>               random seed (+ntb_random_seed)   (default 1)
#   SEEDS="1 2 3"          seeds for make regress
#   TESTLIST=<file>        test list for make regress_all (../common/testlist.txt)
#   NO_WAVE=1              do not dump a waveform
#   PLUSARGS="+a +b"       extra run-time plusargs
#   DEFINES="+define+X"    extra compile-time defines (e.g. +define+AXIS_SIDEBAND);
#                          each DEFINES value has its own simv<_X>
#
# Shared sources: ../common/rtl.f (DUT), ../common/tb_uvm.f (UVM testbench).
# Tool setup (tcsh): edit env_vcs.cshrc for your installation, then source it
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

COMMON  = ../common
RTL_F   = $(COMMON)/rtl.f
TB_F    = $(COMMON)/tb_uvm.f

TB_TOP   = tb_top
PASS_STR = TEST PASSED
TB_RUN   = +UVM_TESTNAME=$(UVM_TEST) +UVM_VERBOSITY=$(UVM_VERBOSITY)

# -----------------------------------------------------------------------------
# UVM library
# -----------------------------------------------------------------------------
# VCS compiles its own built-in UVM ($(VCS_HOME)/etc/uvm-1.2) when given
# -ntb_opts; ../../hvl/uvm_lib is for Verilator only and is not used here.
VCS_UVM ?= uvm-1.2

UVM_ARGS = -ntb_opts $(VCS_UVM)

# -----------------------------------------------------------------------------
# Build
# -----------------------------------------------------------------------------
VCS   = $(VCS_HOME)/bin/vcs
VERDI = $(VERDI_HOME)/bin/verdi

# one simv per DEFINES value, so a regression that
# mixes configurations does not rebuild over and over
EMPTY  :=
SPACE  := $(EMPTY) $(EMPTY)
CFG     = $(subst $(SPACE),,$(subst +,,$(subst +define+,_,$(strip $(DEFINES)))))
BIN     = ./simv$(CFG)

# every file named in the filelists (comments and +incdir lines skipped)
# plus the `include'd class files, for rebuilds
SRCS = $(shell grep -hvE '^[[:space:]]*(//|\+)' $(RTL_F) $(TB_F) 2>/dev/null) \
       $(wildcard ../../hvl/uvm/*/*.sv)

# +define+BUG_INJECT only compiles the bug logic in; it stays off until the
# run passes +bug_ready.
VCS_FLAGS = -full64 -sverilog -timescale=1ns/1ps \
            -debug_access+all -kdb -lca +vcs+lic+wait \
            +define+BUG_INJECT +define+FSDB $(DEFINES) \
            -top $(TB_TOP) -o $(BIN)

$(BIN): $(SRCS) $(RTL_F) $(TB_F)
	$(VCS) $(VCS_FLAGS) $(UVM_ARGS) -f $(RTL_F) -f $(TB_F) -l compile.log

compile: $(BIN)

# -----------------------------------------------------------------------------
# Run
# -----------------------------------------------------------------------------
RUN_ARGS = $(TB_RUN) +ntb_random_seed=$(SEED) $(PLUSARGS)

sim: $(BIN)
	$(BIN) $(RUN_ARGS) $(if $(filter 1,$(NO_WAVE)),+NO_WAVE,+WAVEFILE=tb_top.fsdb) -l sim.log
	@grep -q "$(PASS_STR)" sim.log && echo ">>> PASS (seed $(SEED), waveform tb_top.fsdb)" \
	    || (echo ">>> FAIL, see sim.log"; exit 1)

# bug run: expected to FAIL; waveform goes to bug.fsdb
sim_bug: $(BIN)
	-$(BIN) $(RUN_ARGS) +bug_ready +WAVEFILE=bug.fsdb -l sim_bug.log
	@grep -q "$(PASS_STR)" sim_bug.log && (echo ">>> bug NOT detected, see sim_bug.log"; exit 1) \
	    || echo ">>> bug detected as expected (sim_bug.log)"

regress: $(BIN)
	@mkdir -p regress; fail=0; \
	for s in $(SEEDS); do \
	    $(BIN) $(TB_RUN) +ntb_random_seed=$$s +NO_WAVE $(PLUSARGS) \
	        -l regress/seed_$$s.log > /dev/null; \
	    if grep -q "$(PASS_STR)" regress/seed_$$s.log; then echo "seed $$s: PASS"; \
	    else echo "seed $$s: FAIL (regress/seed_$$s.log)"; fail=1; fi; \
	done; exit $$fail

# every test list entry, then the bug check
regress_all:
	@bash ../common/regress.sh "$(MAKE) --no-print-directory" $(TESTLIST); st=$$?; \
	echo ">>> summary: regress/summary.txt"; exit $$st

# -----------------------------------------------------------------------------
# Waveform
# -----------------------------------------------------------------------------
wave:
	@test -f tb_top.fsdb || (echo "tb_top.fsdb not found, run 'make sim' first"; exit 1)
	$(VERDI) -sv -dbdir $(BIN).daidir -ssf tb_top.fsdb -nologo &

wave_bug:
	@test -f bug.fsdb || (echo "bug.fsdb not found, run 'make sim_bug' first"; exit 1)
	$(VERDI) -sv -dbdir $(BIN).daidir -ssf bug.fsdb -nologo &

check:
	@echo "VCS_HOME   : $${VCS_HOME:-NOT SET (source env_vcs.cshrc)}"
	@echo "VERDI_HOME : $${VERDI_HOME:-NOT SET (source env_vcs.cshrc)}"
	@test -x $(VCS) && $(VCS) -ID 2>/dev/null | head -3 || echo "vcs        : NOT FOUND at $(VCS)"
	@echo "UVM        : -ntb_opts $(VCS_UVM) (built-in, $${VCS_HOME}/etc/$(VCS_UVM))"
	@test -d "$${VCS_HOME}/etc/$(VCS_UVM)" && echo "             found" || echo "             not found, check VCS_UVM"
	@echo "TB         : top $(TB_TOP), $(TB_F)"

clean:
	rm -rf simv simv_* simv*.daidir csrc DVEfiles regress verdiLog
	rm -f ucli.key vc_hdrs.h tr_db.log *.log *.fsdb novas.conf novas.rc \
	      verdi_config_file

help:
	@awk 'NR > 1 && /^# =====/ { exit } NR > 1 { sub(/^# ?/, ""); print }' Makefile

.PHONY: help check compile sim sim_bug regress regress_all wave wave_bug clean
