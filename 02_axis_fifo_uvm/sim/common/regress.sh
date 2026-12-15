#!/usr/bin/env bash
# ----------------------------------------------------
# Project : Asynchronous FIFO with AXI4-Stream ports
# File    : regress.sh
# ----------------------------------------------------
# Runs every entry of the test list with the simulator flow of the current
# directory (sim/vcs or sim/verilator), then the bug-injection check.
# Called by "make regress_all"; not meant to be run by hand, but it can be:
#
#   bash ../common/regress.sh <make command> <test list> [make args...]
#
# Each run:  make sim UVM_TEST=... SEED=... PLUSARGS=... DEFINES=... NO_WAVE=1
# Logs:      regress/<tag>_s<seed>.log  (simulation)
#            regress/<tag>_s<seed>.make.log (make output, incl. compile)
# Summary:   regress/summary.txt; exit status 1 if anything failed.
# Works with the bash 3.2 that ships with macOS.
# ----------------------------------------------------

MAKE_CMD=${1:-make}
LIST=${2:-../common/testlist.txt}
shift 2
EXTRA="$*"

if [ ! -f "$LIST" ]; then
    echo "test list $LIST not found"
    exit 2
fi

mkdir -p regress
SUMMARY=regress/summary.txt
: > "$SUMMARY"
n_pass=0
n_fail=0
start=$(date +%s)

trim() { echo "$1" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//'; }

while IFS='|' read -r tag test seeds plus defs; do
    tag=$(trim "$tag")
    case "$tag" in ''|'#'*) continue ;; esac
    test=$(trim "$test")
    seeds=$(trim "$seeds")
    plus=$(trim "$plus")
    defs=$(trim "$defs")
    [ "$plus" = "-" ] && plus=""
    [ "$defs" = "-" ] && defs=""

    for s in $seeds; do
        name="${tag}_s${s}"
        t0=$(date +%s)
        $MAKE_CMD sim UVM_TEST="$test" SEED="$s" PLUSARGS="$plus" DEFINES="$defs" \
            NO_WAVE=1 $EXTRA \
            > "regress/$name.make.log" 2>&1 < /dev/null
        if [ -f sim.log ]; then cp sim.log "regress/$name.log"; fi
        dt=$(( $(date +%s) - t0 ))
        if grep -q "TEST PASSED" "regress/$name.log" 2>/dev/null; then
            res=PASS; n_pass=$((n_pass + 1))
        else
            res=FAIL; n_fail=$((n_fail + 1))
        fi
        rm -f sim.log
        line=$(printf "%-4s  %-24s %-30s seed %-3s %4ss  %s" "$res" "$tag" "$test" "$s" "$dt" "$plus $defs")
        echo "$line"
        echo "$line" >> "$SUMMARY"
    done
done < "$LIST"

# the bug must be caught
$MAKE_CMD sim_bug $EXTRA > regress/sim_bug.make.log 2>&1 < /dev/null
if grep -q "bug detected as expected" regress/sim_bug.make.log; then
    line="PASS  sim_bug                  (+bug_ready caught)"
    n_pass=$((n_pass + 1))
else
    line="FAIL  sim_bug                  (+bug_ready NOT caught, see regress/sim_bug.make.log)"
    n_fail=$((n_fail + 1))
fi
echo "$line"
echo "$line" >> "$SUMMARY"

total=$((n_pass + n_fail))
line="regression: $n_pass/$total passed, $n_fail failed, $(( $(date +%s) - start ))s"
echo "----------------------------------------------------------------"
echo "$line"
echo "----------------------------------------------------------------" >> "$SUMMARY"
echo "$line" >> "$SUMMARY"

[ "$n_fail" -eq 0 ]
