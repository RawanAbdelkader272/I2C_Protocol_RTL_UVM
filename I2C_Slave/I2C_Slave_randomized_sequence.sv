////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Slave_randomized_sequence
// One fully random transfer per start (device, direction, length, data,
// STOP or repeated START), with a rare reset instead.
////////////////////////////////////////////////////////////////////////////////

package I2C_Slave_randomized_sequence_pkg;

    // Import UVM and related packages
    import uvm_pkg::*;
    import I2C_Slave_sequence_item_pkg::*;
    import I2C_Slave_base_sequence_pkg::*;
    `include "uvm_macros.svh"

    // I2C_Slave randomized sequence class
    class I2C_Slave_randomized_sequence_class extends I2C_Slave_base_sequence_class;

        // Factory registration
        `uvm_object_utils(I2C_Slave_randomized_sequence_class)

        rand bit do_reset;

        constraint c_reset {
            do_reset dist {1'b0 := 99, 1'b1 := 1};
        }

        // Constructor
        function new(string name = "I2C_Slave_randomized_sequence_class");
            super.new(name);
        endfunction //new()

        // Body task
        task body();
            if (do_reset) begin
                send_reset();
                return;
            end
            base_sequence_item = I2C_Slave_sequence_item_class::type_id::create("base_sequence_item");
            start_item(base_sequence_item);
            if (!base_sequence_item.randomize())
                `uvm_error("body", "randomization of the transfer failed")
            finish_item(base_sequence_item);
        endtask

    endclass //I2C_Slave_randomized_sequence_class

endpackage //I2C_Slave_randomized_sequence_pkg
