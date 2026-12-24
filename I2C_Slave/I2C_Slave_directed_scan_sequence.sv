////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Slave_directed_scan_sequence
// Bus scan like i2cdetect: address + W and STOP for every normal address
// 0x08..0x77. Only REG_ADDR and FIFO_ADDR may ACK.
////////////////////////////////////////////////////////////////////////////////

package I2C_Slave_directed_scan_sequence_pkg;

    // Import UVM and related packages
    import uvm_pkg::*;
    import I2C_shared_pkg::*;
    import I2C_Slave_base_sequence_pkg::*;
    `include "uvm_macros.svh"

    // I2C_Slave directed scan sequence class
    class I2C_Slave_directed_scan_sequence_class extends I2C_Slave_base_sequence_class;

        // Factory registration
        `uvm_object_utils(I2C_Slave_directed_scan_sequence_class)

        // Constructor
        function new(string name = "I2C_Slave_directed_scan_sequence_class");
            super.new(name);
        endfunction //new()

        // Body task
        task body();
            bit [7:0] no_data [$];
            for (int a = 'h08; a <= 'h77; a++) begin
                write_transfer(a[6:0], no_data);
            end
        endtask

    endclass //I2C_Slave_directed_scan_sequence_class

endpackage //I2C_Slave_directed_scan_sequence_pkg
