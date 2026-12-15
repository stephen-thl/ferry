// golden reference model of the async fifo, called from the scoreboard (hvl/sv/scoreboard.sv) through DPI-C.
// depth must match the DUT (1 << ADDRSIZE in hvl/sv/tb_top.sv).

#define DEPTH 16

// Verilator builds this file as C++: keep the DPI symbols unmangled.
#ifdef __cplusplus
extern "C" {
#endif

static int mem[DEPTH];   // stored data, one word per entry
static int wr_ptr = 0;   // next slot to write
static int rd_ptr = 0;   // next slot to read
static int count  = 0;   // number of entries currently stored

// clear the model; called whenever the dut is reset
void fifo_model_reset(void) {
    wr_ptr = 0;
    rd_ptr = 0;
    count  = 0;
}

// store one word. the scoreboard only calls this when the dut accepts a write
void fifo_model_push(int data) {
    mem[wr_ptr] = data;
    wr_ptr = (wr_ptr + 1) % DEPTH;
    count++;
}

// remove and return the oldest word. the scoreboard only calls this when the dut accepts a read
int fifo_model_pop(void) {
    int data = mem[rd_ptr];
    rd_ptr = (rd_ptr + 1) % DEPTH;
    count--;
    return data;
}

int fifo_model_is_empty(void) {
    return count == 0;
}

int fifo_model_count(void) {
    return count;
}

int fifo_model_is_full(void) {
    return count == DEPTH;
}

#ifdef __cplusplus
}
#endif
