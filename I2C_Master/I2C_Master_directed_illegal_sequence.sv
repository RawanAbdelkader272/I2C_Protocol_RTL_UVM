////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Master_directed_illegal_sequence
// Commands in the wrong order and a reset in the middle of a transfer.
// Also used at subsystem level, where real slaves are on the bus.
////////////////////////////////////////////////////////////////////////////////

package I2C_Master_directed_illegal_sequence_pkg;

    // Import UVM and related packages
    import uvm_pkg::*;
    import I2C_shared_pkg::*;
    import I2C_Master_base_sequence_pkg::*;
    `include "uvm_macros.svh"

    // I2C_Master directed illegal sequence class
    class I2C_Master_directed_illegal_sequence_class extends I2C_Master_base_sequence_class;

        // Factory registration
        `uvm_object_utils(I2C_Master_directed_illegal_sequence_class)

        // Constructor
        function new(string name = "I2C_Master_directed_illegal_sequence_class");
            super.new(name);
        endfunction //new()

        // Body task
        task body();
            bit       ack_bit;
            bit [7:0] d;

            // WRITE, READ and STOP before any START are dropped
            send_byte(8'hA5, ack_bit);
            receive_byte(d, 1'b1);
            send_stop();

            // START then STOP, no byte
            send_start();
            send_stop();

            // two STARTs in a row (repeated START with no byte between)
            send_start();
            send_start();
            send_stop();

            // reset while the master owns the bus
            send_start();
            send_byte({REG_ADDR, 1'b0}, ack_bit);
            send_reset();

            // the reset cleared bus ownership: this byte is dropped
            send_byte(8'h00, ack_bit);
        endtask

    endclass //I2C_Master_directed_illegal_sequence_class

endpackage //I2C_Master_directed_illegal_sequence_pkg
