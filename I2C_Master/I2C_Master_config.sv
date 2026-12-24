////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Master_config
////////////////////////////////////////////////////////////////////////////////

package I2C_Master_config_pkg;

    // Import UVM and related packages
    import uvm_pkg::*;
    `include "uvm_macros.svh"

    // I2C_Master configuration object
    class I2C_Master_config_class extends uvm_object;

        // Factory registration
        `uvm_object_utils(I2C_Master_config_class)

        virtual I2C_Master_interface vif;
        uvm_active_passive_enum is_active = UVM_ACTIVE;
        bit is_top = 0;     // 1 = real slaves are on the bus (subsystem level): the driver does not emulate one

        // Constructor
        function new(string name = "I2C_Master_config_class");
            super.new(name);
        endfunction

    endclass //I2C_Master_config_class

endpackage //I2C_Master_config_pkg
