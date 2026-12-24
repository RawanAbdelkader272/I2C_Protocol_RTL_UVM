////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Master_directed_read_sequence
// Read transfers: four corner bytes, and a register read with a pointer write
// followed by a repeated START.
////////////////////////////////////////////////////////////////////////////////

package I2C_Master_directed_read_sequence_pkg;

    // Import UVM and related packages
    import uvm_pkg::*;
    import I2C_shared_pkg::*;
    import I2C_Master_base_sequence_pkg::*;
    `include "uvm_macros.svh"

    // I2C_Master directed read sequence class
    class I2C_Master_directed_read_sequence_class extends I2C_Master_base_sequence_class;

        // Factory registration
        `uvm_object_utils(I2C_Master_directed_read_sequence_class)

        // Constructor
        function new(string name = "I2C_Master_directed_read_sequence_class");
            super.new(name);
        endfunction //new()

        // Body task
        task body();
            bit       ack_bit;
            bit [7:0] d;

            // four bytes, the last one NACKed
            send_start();
            send_byte({REG_ADDR, 1'b1}, ack_bit);
            receive_byte(d, 1'b0, 8'h00);
            receive_byte(d, 1'b0, 8'hFF);
            receive_byte(d, 1'b0, 8'h55);
            receive_byte(d, 1'b1, 8'hAA);
            send_stop();

            // pointer write, repeated START, one byte read
            send_start();
            send_byte({REG_ADDR, 1'b0}, ack_bit);
            send_byte(8'h03, ack_bit);
            send_start();
            send_byte({REG_ADDR, 1'b1}, ack_bit);
            receive_byte(d, 1'b1, 8'h81);
            send_stop();
        endtask

    endclass //I2C_Master_directed_read_sequence_class

endpackage //I2C_Master_directed_read_sequence_pkg
