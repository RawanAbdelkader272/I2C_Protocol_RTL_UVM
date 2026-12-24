////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Master_directed_stretch_sequence
// The slave holds SCL low at the start of every command (byte, repeated
// START, STOP), once for a very long time.
////////////////////////////////////////////////////////////////////////////////

package I2C_Master_directed_stretch_sequence_pkg;

    // Import UVM and related packages
    import uvm_pkg::*;
    import I2C_shared_pkg::*;
    import I2C_Master_base_sequence_pkg::*;
    `include "uvm_macros.svh"

    // I2C_Master directed stretch sequence class
    class I2C_Master_directed_stretch_sequence_class extends I2C_Master_base_sequence_class;

        // Factory registration
        `uvm_object_utils(I2C_Master_directed_stretch_sequence_class)

        // Constructor
        function new(string name = "I2C_Master_directed_stretch_sequence_class");
            super.new(name);
        endfunction //new()

        // Body task
        task body();
            bit       ack_bit;
            bit [7:0] d;

            send_start();
            send_byte({FIFO_ADDR, 1'b0}, ack_bit, 1'b0, 10*Q);
            send_byte(8'h3C, ack_bit, 1'b0, 10*Q);
            send_start(10*Q);                                   // stretched repeated START
            send_byte({FIFO_ADDR, 1'b1}, ack_bit, 1'b0, 4*Q);
            receive_byte(d, 1'b1, 8'h96, 40*Q);                 // very long stretch
            send_stop(10*Q);                                    // stretched STOP
        endtask

    endclass //I2C_Master_directed_stretch_sequence_class

endpackage //I2C_Master_directed_stretch_sequence_pkg
