`timescale 1ns/1ps

// -----------------------------------------------------------------------------
// fifo_model_pkg: DPI-C imports of the C golden model
// -----------------------------------------------------------------------------
// DPI-C imports of the C golden model (fifo_model.c).
// -----------------------------------------------------------------------------

package fifo_model_pkg;

    import "DPI-C" function void fifo_model_reset();
    import "DPI-C" function void fifo_model_push(input int data);
    import "DPI-C" function int  fifo_model_pop();
    import "DPI-C" function int  fifo_model_is_empty();
    import "DPI-C" function int  fifo_model_is_full();
    import "DPI-C" function int  fifo_model_count();

endpackage
