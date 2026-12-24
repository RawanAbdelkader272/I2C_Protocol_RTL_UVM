////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Master_directed_write_sequence
// Write transfers: all bytes ACKed, address NACKed, data byte NACKed.
////////////////////////////////////////////////////////////////////////////////

package I2C_Master_directed_write_sequence_pkg;

    // Import UVM and related packages
    import uvm_pkg::*;
    import I2C_shared_pkg::*;
    import I2C_Master_base_sequence_pkg::*;
    `include "uvm_macros.svh"

    // I2C_Master directed write sequence class
    class I2C_Master_directed_write_sequence_class extends I2C_Master_base_sequence_class;

        // Factory registration
        `uvm_object_utils(I2C_Master_directed_write_sequence_class)

        // Constructor
        function new(string name = "I2C_Master_directed_write_sequence_class");
            super.new(name);
        endfunction //new()

        // Body task
        task body();
            bit ack_bit;

            // address and four corner bytes, all ACKed
            send_start();
            send_byte({REG_ADDR, 1'b0}, ack_bit);
            send_byte(8'h00, ack_bit);
            send_byte(8'hFF, ack_bit);
            send_byte(8'h55, ack_bit);
            send_byte(8'hAA, ack_bit);
            send_stop();

            // nobody answers the address: NACK, then STOP
            send_start();
            send_byte({7'h11, 1'b0}, ack_bit, 1'b1);
            send_stop();

            // address ACKed, data byte NACKed (a full slave), then STOP
            send_start();
            send_byte({FIFO_ADDR, 1'b0}, ack_bit);
            send_byte(8'hC3, ack_bit, 1'b1);
            send_stop();
        endtask

    endclass //I2C_Master_directed_write_sequence_class

endpackage //I2C_Master_directed_write_sequence_pkg
