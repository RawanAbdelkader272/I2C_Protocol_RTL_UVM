////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Slave_base_sequence
// Helper tasks the slave sequences share: one write transfer, one read
// transfer, reset.
////////////////////////////////////////////////////////////////////////////////

package I2C_Slave_base_sequence_pkg;

    // Import UVM and related packages
    import uvm_pkg::*;
    import I2C_shared_pkg::*;
    import I2C_Slave_sequence_item_pkg::*;
    `include "uvm_macros.svh"

    // I2C_Slave base sequence class extending uvm_sequence
    class I2C_Slave_base_sequence_class extends uvm_sequence #(I2C_Slave_sequence_item_class);

        // Factory registration
        `uvm_object_utils(I2C_Slave_base_sequence_class)

        // Sequence item declaration (holds what happened after each transfer)
        I2C_Slave_sequence_item_class base_sequence_item;

        // Constructor
        function new(string name = "I2C_Slave_base_sequence_class");
            super.new(name);
        endfunction //new()

        // START, address + W, data_q bytes, STOP (or no STOP if restart = 1)
        task write_transfer(input bit [6:0] a,
                            input bit [7:0] data_q [$],
                            input bit       r = 1'b0);
            base_sequence_item = I2C_Slave_sequence_item_class::type_id::create("base_sequence_item");
            start_item(base_sequence_item);
            base_sequence_item.rst_n   = 1'b1;
            base_sequence_item.addr    = a;
            base_sequence_item.rw      = 1'b0;
            base_sequence_item.restart = r;
            base_sequence_item.data    = new[data_q.size()];
            foreach (data_q[i]) base_sequence_item.data[i] = data_q[i];
            finish_item(base_sequence_item);
        endtask

        // START, address + R, count bytes (last one NACKed), STOP (or no STOP if restart = 1)
        task read_transfer(input bit [6:0]    a,
                           input int unsigned count,
                           input bit          r = 1'b0);
            base_sequence_item = I2C_Slave_sequence_item_class::type_id::create("base_sequence_item");
            start_item(base_sequence_item);
            base_sequence_item.rst_n      = 1'b1;
            base_sequence_item.addr       = a;
            base_sequence_item.rw         = 1'b1;
            base_sequence_item.read_count = count;
            base_sequence_item.restart    = r;
            finish_item(base_sequence_item);
        endtask

        // Reset pulse
        task send_reset();
            base_sequence_item = I2C_Slave_sequence_item_class::type_id::create("base_sequence_item");
            start_item(base_sequence_item);
            base_sequence_item.rst_n = 1'b0;
            finish_item(base_sequence_item);
        endtask

        task body();
        endtask

    endclass //I2C_Slave_base_sequence_class

endpackage //I2C_Slave_base_sequence_pkg
