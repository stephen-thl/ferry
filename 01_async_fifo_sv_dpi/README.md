# Asynchronous FIFO, class-based SV testbench with a DPI-C golden model

A Cummings-style asynchronous FIFO, verified by a class-based SystemVerilog
testbench whose scoreboard checks the DUT against a C golden model through
DPI-C (or an SV queue model, or both cross-checked).

## Directory layout

```
01_async_fifo_sv_dpi/
├── hdl/                        DUT
│   ├── fifo.sv                 top module
│   ├── fifomem.sv              dual-port memory (+ injected bug, see below)
│   ├── fifomem_if.sv           memory interface
│   ├── wptr_full.sv            write pointer, wfull, almost_full
│   ├── rptr_empty.sv           read pointer, rempty, almost_empty
│   ├── sync_r2w.sv             2-flop synchronizers
│   ├── sync_w2r.sv
│   └── gray2bin.sv
├── hvl/
│   ├── dpi/                    C golden model
│   │   ├── fifo_model.c
│   │   └── fifo_model_pkg.sv
│   └── sv/                     Testbench
│       ├── wr_if.sv            write / read interfaces
│       ├── rd_if.sv                  
│       ├── wr_transaction.sv
│       ├── rd_transaction.sv
│       ├── wr_monitor.sv       monitors -> mailboxes
│       ├── rd_monitor.sv        
│       ├── scoreboard.sv       reference model, data + all four flag checks
│       └── tb_top.sv           stimulus, tests 1-7, assertions
└── sim/
    ├── common/                 rtl.f, tb.f (filelists)
    ├── verilator/              Makefile, env_verilator.sh
    └── vcs/                    Makefile, env_vcs.cshrc
```

## DUT

- Write and read sides run on their own clocks (`wclk`, `rclk`) with their
  own active-low resets.
- Pointers are binary internally and cross clock domains as gray code
  through 2-flop synchronizers.
- `wfull` / `rempty` are registered and set on the same edge the FIFO
  becomes full / empty; they clear a few cycles late because the other
  side's pointer goes through the synchronizer.
- `almost_full` when at least 3/4 full, `almost_empty` when at most 1/4
  full.

### Bug injection (simulation only)

Compile with `+define+BUG_INJECT` (both Makefiles do) and run with
`+drop_nth=N`: every Nth accepted write is dropped (the write pointer
advances but the word is not stored). `make sim_bug` uses N = 5 and must
FAIL. Without the define the logic does not exist, so synthesis never sees
it.

## Testbench

```
        +---------+      +-----------------+      +---------+
        |         |      |      DUT        |      |         |
        |  wr_if  |----->|                 |----->|  rd_if  |
        |         |      |     (fifo)      |      |         |
        +---------+      +-----------------+      +---------+
           ^   |                                     ^   |
     drive |   | mon                           drive |   | mon
           |   v                                     |   v
 +-----------------------+                 +-----------------------+
 | tb_top tests 1-7      |                 | tb_top tests 1-7      |
 |   write tasks: winc,  |                 |   read tasks: rinc    |
 |                wdata  |                 |                       |
 | wr_monitor            |                 | rd_monitor            |
 +-----------------------+                 +-----------------------+
             | writes                                  | reads
             v                                         v
 +-----------------------------------------------------------------+
 | scoreboard (accepted writes / reads via mailboxes)              |
 |   reference model: C (DPI-C) / SV queue / both                  |
 |   checks: data, wfull, almost_full, rempty, almost_empty        |
 +-----------------------------------------------------------------+
```

- The write and read monitors turn accepted writes and reads into
  transactions and send them through mailboxes to the scoreboard.
- Reference model, chosen at run time with `+REF_MODEL=`:
  - `c` (default): the C golden model `hvl/dpi/fifo_model.c`, called
    through DPI-C (`fifo_model_pkg`);
  - `sv`: an SV queue;
  - `both`: both are updated and must agree on every read (cross-check of
    the two models), the DUT is checked against the C model.
- Data: every accepted read must match the model; a write while the model
  is full or a read while it is empty is an error.
- Flags: all four flags are checked on each falling edge of their own
  clock against the model's count:

  | Flag           | Condition                          |
  |----------------|------------------------------------|
  | `wfull`        | count == 16                        |
  | `almost_full`  | count >= 12 (3/4 depth)            |
  | `rempty`       | count == 0                         |
  | `almost_empty` | count <= 4 (1/4 depth)             |

  A flag must be set whenever its condition holds (it sets on the same
  edge). It may also be set when the condition would hold without the
  other side's accesses of the last 3 edges: each side sees the other
  side's pointer late (2 synchronizer flops + 1 flag register), so under
  continuous writes the read side keeps seeing the count a few writes low,
  and `almost_empty` can stay high while the true count is above 4.
  Negative checks: shifting either almost threshold in the RTL by one, or
  shrinking the 3-edge window to 2, makes the test fail.
- Reset: either reset clears the model and drops queued transactions.
  Concurrent assertions in `tb_top.sv` check the flags during reset.

All tests run in one simulation, in this order, with a reset before each
(`hvl/sv/tb_top.sv`). They only drive stimulus; the scoreboard checks data
and flags.

| Test                            | What it does                                              |
|---------------------------------|-----------------------------------------------------------|
| `test_filling_empty_fifo`       | 16 writes into an empty FIFO: almost_full at 12, full at 16 |
| `test_emptying_full_fifo`       | fill, then 16 reads: almost_empty at 4, empty at 0        |
| `test_simultaneous_write_read`  | 64 words written at 100 MHz and read at ~67 MHz at the same time |
| `test_write_then_read`          | write N then read N, for N = 1..16, with a reset before each N |
| `test_write_when_full`          | one extra write while full must be rejected, then drain   |
| `test_read_when_empty`          | one extra read while empty must be rejected, then fill    |
| `test_reset_during_traffic`     | reset at a random point of simultaneous traffic; empty set, full / almost_full clear afterwards |

The C model's depth is fixed at 16 (`DEPTH` in `fifo_model.c`); change it
together with `ADDRSIZE` in `tb_top.sv`.

## Running

Two flows with the same targets: `sim/vcs` (VCS + Verdi) and
`sim/verilator` (Verilator + Surfer). Both read their sources from
`sim/common/rtl.f`, `sim/common/tb.f` and `hvl/dpi/fifo_model.c`.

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
make check                   # tool paths / versions

make sim                     # tests 1-7, C model (REF_MODEL=c)   -> sim.log
make sim REF_MODEL=sv        # SV queue model
make sim REF_MODEL=both      # C and SV models cross-checked
make sim_bug                 # +drop_nth=5, must FAIL             -> sim_bug.log
make all                     # sim with c, sv, both, then sim_bug

make wave                    # Surfer (tb.vcd) / Verdi (tb.fsdb)
make sim NO_WAVE=1           # skip the waveform dump
make sim LOG_LEVEL=2         # monitors print every access
make clean
```

| Variable    | Default | Notes                                              |
|-------------|---------|----------------------------------------------------|
| `REF_MODEL` | `c`     | `c` (C model through DPI-C), `sv` or `both`        |
| `LOG_LEVEL` | `0`     | monitor printing: `1` time only, `2` data + flags  |
| `NO_WAVE`   | `0`     | `1` skips the waveform dump                        |
| `PLUSARGS`  | empty   | extra run-time plusargs                            |
| `DEFINES`   | empty   | extra compile-time defines                         |

Example `make all` output (Verilator 5.054):

```
[   SCB] 237 reads checked, 0 scoreboard errors
>>> PASS (REF_MODEL=c)
[   SCB] 237 reads checked, 0 scoreboard errors
>>> PASS (REF_MODEL=sv)
[   SCB] 237 reads checked, 0 scoreboard errors
>>> PASS (REF_MODEL=both)
[   SCB] 237 reads checked, 47 scoreboard errors
>>> bug caught (expected)
```

- Verilator builds `fifo_model.c` as C++, so the model keeps its DPI
  functions in an `extern "C"` block.
- VCS builds with `+define+FSDB` and dumps FSDB for Verdi. The VCS flow has
  not been run on this version yet.
