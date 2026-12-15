// UVM testbench, top: tb_top
// Paths are relative to the simulator directory (sim/vcs or sim/verilator).
// The UVM library itself is added by each Makefile (VCS: built-in,
// sim/verilator: ../../hvl/uvm_lib).
+incdir+../../hvl/uvm
+incdir+../../hvl/uvm/axis_vip
+incdir+../../hvl/uvm/env
+incdir+../../hvl/uvm/seq
+incdir+../../hvl/uvm/tests
../../hvl/uvm/axis_fifo_params_pkg.sv
../../hvl/uvm/axis_vip/axis_if.sv
../../hvl/uvm/axis_fifo_rst_if.sv
../../hvl/uvm/axis_vip/axis_pkg.sv
../../hvl/uvm/env/axis_fifo_env_pkg.sv
../../hvl/uvm/seq/axis_fifo_seq_pkg.sv
../../hvl/uvm/tests/axis_fifo_test_pkg.sv
../../hvl/uvm/tb_top.sv
