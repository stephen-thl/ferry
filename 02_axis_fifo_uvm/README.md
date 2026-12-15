# AXI4-Stream Asynchronous FIFO, UVM testbench

A Cummings-style asynchronous FIFO wrapped with an AXI4-Stream slave port (write side, `s_aclk`) and an
AXI4-Stream master port (read side, `m_aclk`).

## Directory layout

```
02_axis_fifo_uvm/
├── hdl/                              DUT
│   ├── axis_async_fifo.sv            AXI4-Stream wrapper (top)
│   └── fifo.sv ...                   async FIFO core: fifomem, wptr_full, rptr_empty,
│                                     sync_r2w, sync_w2r, gray2bin, fifomem_if
├── hvl/
│   ├── uvm/                          UVM testbench
│   │   ├── axis_fifo_params_pkg.sv   widths + DUT options, one place
│   │   ├── axis_vip/                 AXI4-Stream VIP: if, item, cfgs, source / sink
│   │   │                             drivers, monitor, source / sink agents, axis_pkg
│   │   ├── env/                      scoreboard, env, axis_fifo_env_pkg
│   │   ├── seq/                      axis_packet_seq, axis_fifo_seq_pkg
│   │   ├── tests/                    base test + smoke, fill_drain, backpressure, stream,
│   │   │                             reset, random tests, test pkg
│   │   ├── axis_fifo_rst_if.sv       resets of both sides
│   │   └── tb_top.sv
│   └── uvm_lib/                      UVM packed for Verilator 5.054 (Verilator only)
└── sim/
    ├── common/                       filelists shared by both simulators
    │   ├── rtl.f                     DUT sources
    │   ├── tb_uvm.f                  Testbench sources
    │   ├── testlist.txt              regression list (make regress_all)
    │   └── regress.sh                regression runner used by both Makefiles
    ├── verilator/                    Makefile, env_verilator.sh
    └── vcs/                          Makefile, env_vcs.cshrc
```

## DUT

| Parameter                     | Default | Meaning                                  |
|-------------------------------|---------|------------------------------------------|
| `DATA_W`                      | 8       | tdata width                              |
| `ADDR_W`                      | 4       | depth = 2^ADDR_W (at least 2)            |
| `KEEP_EN`, `STRB_EN`          | 0       | carry tkeep / tstrb (DATA_W/8 bits)      |
| `USER_EN` + `USER_W`          | 0, 1    | carry tuser                              |
| `ID_EN` + `ID_W`              | 0, 1    | carry tid                                |
| `DEST_EN` + `DEST_W`          | 0, 1    | carry tdest                              |

- tlast and every enabled sideband are stored next to tdata in one FIFO word:
  `{tdest, tid, tuser, tstrb, tkeep, tlast, tdata}`.
- A disabled sideband keeps its ports. Its input is ignored and its output is
  the AXI4-Stream default: tkeep all ones, tstrb = tkeep, tuser/tid/tdest 0.
- `s_axis_tready = s_aresetn && !wfull`: low during reset, so nothing is
  accepted or written while the write side is in reset.
- `m_axis_tvalid = !rempty`; the memory is read asynchronously, so the head
  word is already on `m_axis_t*` (first-word fall-through).
- `s_aresetn` and `m_aresetn` are expected to be asserted together and
  released synchronously to their own clock.
- `s_almost_full` (fill >= 3/4 depth) and `m_almost_empty` (fill <= 1/4).

### Bug injection (simulation only)

Compile with `+define+BUG_INJECT` (both Makefiles do) and run with
`+bug_ready`: `s_axis_tready` ignores full, so beats are dropped silently.
Without the define the logic does not exist, so synthesis never sees it.

## UVM testbench

```
        +---------+      +-----------------+      +---------+
        |         |      |       DUT       |      |         |
        |  s_if   |----->|                 |----->|   m_if  |
        |         |      |(axis_async_fifo)|      |         |
        +---------+      +-----------------+      +---------+
           ^   |                                     ^   |
     drive |   | mon                           drive |   | mon
           |   v                                     |   v
 +-----------------------+                 +-----------------------+
 | env.s_agt             |                 | env.m_agt             |
 | (axis_source_agent)   |                 | (axis_sink_agent)     |
 |   sqr -> drv: tvalid, |                 |   drv: tready         |
 |              payload  |                 |                       |
 |   mon                 |                 |   mon                 |
 +-----------------------+                 +-----------------------+
             | beats                                   | beats
             v                                         v
 +-----------------------------------------------------------------+
 | env.scb                                                         |
 |   reference model: SV queue                                     |
 |   checks: every beat in order (tdata, tlast, sideband)          |
 +-----------------------------------------------------------------+
```

- Two AXI4-Stream agents, named by what the testbench does on the channel
  (source / sink), so they do not clash with the DUT's slave (`s_*`) and
  master (`m_*`) port names. Both reuse `axis_monitor`.
  - `axis_source_agent` (cfg `axis_source_cfg`): `axis_source_driver`
    drives tvalid + payload from the sequencer; back-to-back beats keep
    tvalid high. Before each beat it idles 1..`max_idle` cycles with
    probability `idle_pct` %.
  - `axis_sink_agent` (cfg `axis_sink_cfg`): `axis_sink_driver` only
    drives tready from `ready_pct` / `max_stall`. It takes no sequence
    items, so it is a plain `uvm_component`.
  - Both cfgs extend `axis_agent_cfg` (vif, is_active). A test may change
    the timing knobs while traffic runs.
  - Drivers write with nonblocking assignments right after a rising edge.
- `axis_item` is one AXI4-Stream beat and nothing else (no stimulus delay,
  no observed timing). `do_compare()` defines beat equality, and the
  scoreboard uses `compare()`.
- Widths and DUT options live in `hvl/uvm/axis_fifo_params_pkg.sv`; the
  classes use a plain `virtual axis_if` so the same code builds on VCS and
  Verilator. `DEFINES=+define+AXIS_SIDEBAND` switches to DATA_W = 32 with
  every sideband enabled.
- Scoreboard: every beat accepted on the slave port must come out of the
  master port in order and equal (`axis_item::compare`) to the reference.
  - Reference model: a SystemVerilog queue bounded to DEPTH beats, like the
    DUT. Each accepted beat is stored as the DUT must give it back: a
    disabled sideband gets its AXI4-Stream default (tkeep all ones,
    tstrb = tkeep, tuser / tid / tdest zero).
  - A push while the queue is full means the DUT accepted a beat it had no
    room for and is reported at once as `overflow` (this is how
    `make sim_bug` is caught).
  - A reset empties the queue. The reset notice comes from the slave
    monitor's `rst_ap`, in order with the slave beats.
  - Every beat must be pushed strictly before it is popped, and after each
    reset the first packet out must be a whole packet when the test sets
    `scb.expect_pkt_len`.
- Constrained random: sequence knobs are `rand` with legality constraints
  (tests pin them with `seq.randomize() with {...}`), and every beat is an
  item randomized with inline constraints. On Verilator this needs `z3` on
  PATH (`brew install z3`; `make check` shows it).
- Verilator 5.054 ignores `dist` weights (all values come out equally
  often), so weighted choices such as "idle before this beat" (source
  driver) or "tready this cycle" (sink driver) use a uniform roll in
  [0:99] compared with a percentage. This behaves the same on VCS and
  Verilator.
- Each test overrides `run_traffic()`; the base test waits for reset, runs
  it, waits until the FIFO has drained, and prints `TEST PASSED` /
  `TEST FAILED`.

| Test                          | What it does                                              |
|-------------------------------|-----------------------------------------------------------|
| `axis_fifo_base_test`         | builds everything, sends nothing                          |
| `axis_fifo_smoke_test`        | one 4-beat packet, then 20 random packets (1..32 beats), source idle 30 %, sink ready 70 % |
| `axis_fifo_fill_drain_test`   | sink stopped until the FIFO is full and the source waits, then drained at 100 % / 50 %; also fill to DEPTH-1 |
| `axis_fifo_backpressure_test` | sink ready 10 % against a slow source (gaps up to 16) and a fast one, then 50 % with stalls <= 4 |
| `axis_fifo_stream_test`       | full rate: 40 one-beat packets, DEPTH and DEPTH+1..2*DEPTH packets, 2*DEPTH+1..4*DEPTH packets, single beats into an empty FIFO |
| `axis_fifo_reset_test`        | reset while full, at a random point in the traffic, while idle; normal traffic afterwards |
| `axis_fifo_random_test`       | `+ROUNDS=<n>` rounds (default 8), each with random packet count / lengths / source idle / sink ready / max stall |

Helpers in the base test: `send_packets(.n_packets(), .min_len(), .max_len(),
.idle_pct(), .max_idle(), .incr_data())` (called with named arguments; it
sets the source cfg and runs `axis_packet_seq`),
`set_sink(ready_pct, max_stall)`, `wait_backpressure(n)` (the source has
waited n cycles for tready, i.e. the FIFO is full), `reset_dut()` and
`wait_drained()`. Resets come from `axis_fifo_rst_if` (tb_top's power-on
reset, and `rst_vif` in the config db for tests). A reset drops the whole
packet it cuts: the source driver completes the rest of that packet's
beats without driving them, the scoreboard empties its queue, and the
sequence goes on with its next packet. `reset_dut()` asserts the reset just
after a falling s_aclk edge, never on a clock edge.

Run-time plusargs: `+PRINT_TOPOLOGY`, `+PRINT_ITEM` (every monitored beat),
`+S_PERIOD_PS=<ps>` / `+M_PERIOD_PS=<ps>` (clock periods, default 10000 /
15000), `+NO_WAVE`, `+ROUNDS=<n>` (random test).

## Regression

`sim/common/testlist.txt` lists every run: tag, test, seeds, plusargs
(clock ratios) and defines (sideband build). `make regress_all` runs them
all through `sim/common/regress.sh`, then `make sim_bug` (must be caught).
Results go to `regress/summary.txt` (one line per run) and
`regress/<tag>_s<seed>.log`.

The list is 30 runs: every directed test, the random test with 10 seeds,
five clock ratios (write faster 10/15 ns, read faster 20/7 and 25/6 ns,
equal 10/10 ns, write 4x faster 4/16 ns, write 4x slower 40/10 ns) and the
sideband build (DATA_W 32, all sideband on).

Last result (Verilator 5.054): 31/31 passed (30 runs + sim_bug). VCS has
not been run on this version yet.

## Running

Two flows with the same targets: `sim/vcs` (VCS + Verdi) and
`sim/verilator` (Verilator + Surfer). Both read their sources from
`sim/common/rtl.f` and `sim/common/tb_uvm.f`.

```bash
# VCS (tcsh): edit the paths and license server in env_vcs.cshrc first
cd sim/vcs
source env_vcs.cshrc

# Verilator (bash / zsh): only if verilator is not already on PATH
cd sim/verilator
source env_verilator.sh
```

```bash
make help                    # targets and variables
make check                   # tool paths / versions, UVM path

make sim                     # compile if needed + run one test   -> sim.log
make sim UVM_TEST=axis_fifo_reset_test SEED=7
make sim_bug                 # +bug_ready, must FAIL              -> sim_bug.log
make regress SEEDS="1 2 3"   # one run per seed                   -> regress/
make regress_all             # full test list + sim_bug           -> regress/summary.txt

make wave                    # Surfer (.vcd) / Verdi (.fsdb)
make sim NO_WAVE=1           # skip the waveform dump
make sim DEFINES=+define+AXIS_SIDEBAND   # DATA_W 32, every sideband on
make clean
```

| Variable        | Default               | Notes                                  |
|-----------------|-----------------------|----------------------------------------|
| `UVM_TEST`      | `axis_fifo_smoke_test`| test class                             |
| `UVM_VERBOSITY` | `UVM_MEDIUM`          |                                        |
| `SEED`          | `1`                   | VCS `+ntb_random_seed`, Verilator `+verilator+seed` |
| `SEEDS`         | `1 2 3 4 5`           | `make regress`                         |
| `TESTLIST`      | `../common/testlist.txt` | `make regress_all`                  |
| `NO_WAVE`       | `0`                   | `1` skips the waveform dump            |
| `WAVE_FMT`      | `vcd`                 | Verilator only: `vcd` or `fst` (fst needs `brew install lz4`) |
| `PLUSARGS`      | empty                 | extra run-time plusargs                |
| `DEFINES`       | empty                 | extra compile defines, e.g. `+define+AXIS_SIDEBAND` |

Example `make regress_all` output (Verilator 5.054, last lines):

```
PASS  sim_bug                  (+bug_ready caught)
----------------------------------------------------------------
regression: 31/31 passed, 0 failed, 77s
>>> summary: regress/summary.txt
```

- Each `DEFINES` value has its own build (`obj_dir/uvm_<fmt>_<define>` for
  Verilator, `simv<_X>` for VCS), so switching it does not force a
  recompile of the default build.
- VCS uses its built-in UVM through `-ntb_opts uvm-1.2` (`VCS_UVM` to
  change). The VCS flow has not been run on this version yet.
- Verilator: use 5.054, since `hvl/uvm_lib/` is the UVM packed for that
  version (`make check` warns on any other version). The package is
  `hvl/uvm_lib/uvm_pkg_all_v2020_3_1_nodpi.svh` (`UVM_VER` to change). Its
  two start-up warnings, `NO_DPI_USED` and `NO_VISIT_CHECK`, come from the
  no-DPI build and are expected; only `+UVM_TESTNAME` and `+UVM_VERBOSITY`
  work on the command line.

## Status

The full version of this project also has SVA checkers bound into the DUT,
functional and code coverage with a coverage report, and a DPI-C golden
model. They are left out of this version while they are being reworked.

| Phase | Content                                                   | State |
|-------|-----------------------------------------------------------|-------|
| P0    | HDL parameter names, reset tready, BUG_INJECT, sideband   | done  |
| P1    | sim/vcs + sim/verilator, shared filelists                 | done  |
| P2    | UVM AXIS agent, env, scoreboard, smoke test               | done  |
| P3    | full test list, regression (SV queue reference model)     | done  |
| —     | SVA (bind into the DUT): AXI4-Stream rules, pointer / flag checks | ongoing |
| —     | functional + code coverage, coverage report               | ongoing |
| —     | DPI-C golden model                                        | ongoing |
| —     | packet mode (store-and-forward)                           |       |
