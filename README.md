# Asynchronous FIFO: design and verification

Two stages of one project, each in its own folder and each runnable on its
own.

| Folder | What it is |
|--------|------------|
| [`01_async_fifo_sv_dpi/`](01_async_fifo_sv_dpi/) | Cummings-style asynchronous FIFO (gray-code pointers, 2-flop synchronizers, almost-full / almost-empty) verified by a class-based SystemVerilog testbench (interfaces, transactions, mailboxes, monitors, scoreboard) whose scoreboard checks data and flags against a C golden model through DPI-C, with an SV queue model for cross-checking. |
| [`02_axis_fifo_uvm/`](02_axis_fifo_uvm/) | The same FIFO wrapped with AXI4-Stream ports (tlast plus optional tkeep / tstrb / tuser / tid / tdest) and a UVM testbench: source / sink agents, a self-checking scoreboard, directed and constrained-random tests, and a 31-run regression. |

Both folders have a Verilator + Surfer flow (`sim/verilator`) and a VCS +
Verdi flow (`sim/vcs`) with the same targets. For VCS, edit the paths and
license server in `sim/vcs/env_vcs.cshrc` and source it first;
`sim/verilator/env_verilator.sh` is only needed when verilator is not
already on PATH. Waveforms are FSDB on VCS and VCD on Verilator. Everything
was last run on Verilator 5.054; the VCS flows have not been run on this
version.

```bash
cd 01_async_fifo_sv_dpi/sim/verilator && make all         # all reference models + bug run
cd 02_axis_fifo_uvm/sim/verilator     && make regress_all # UVM regression
```

## Status

| Item | State |
|------|-------|
| Async FIFO RTL, class-based SV testbench with DPI-C golden model | done |
| AXI4-Stream wrapper, UVM testbench, regression | done |
| SVA, functional / code coverage, DPI-C golden model in the UVM scoreboard | ongoing |
| Packet mode (store-and-forward) | planned |
