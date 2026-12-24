////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Master_reset_sequence
////////////////////////////////////////////////////////////////////////////////

package I2C_Master_reset_sequence_pkg;

    // Import UVM and related packages
    import uvm_pkg::*;
    import I2C_Master_base_sequence_pkg::*;
    `include "uvm_macros.svh"

    // I2C_Master reset sequence class
    class I2C_Master_reset_sequence_class extends I2C_Master_base_sequence_class;

        // Factory registration
        `uvm_object_utils(I2C_Master_reset_sequence_class)

        // Constructor
        function new(string name = "I2C_Master_reset_sequence_class");
            super.new(name);
        endfunction //new()

        // Body task
        task body();
            send_reset();
        endtask

    endclass //I2C_Master_reset_sequence_class

endpackage //I2C_Master_reset_sequence_pkg
