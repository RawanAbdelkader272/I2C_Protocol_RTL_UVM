////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Subsystem_register_sequence
// Register slave through the DUT master: address only, burst write of all
// registers (and the read-only ID), repeated-START read with pointer wrap,
// then a write and read-back at every pointer value.
////////////////////////////////////////////////////////////////////////////////

package I2C_Subsystem_register_sequence_pkg;

    // Import UVM and related packages
    import uvm_pkg::*;
    import I2C_shared_pkg::*;
    import I2C_Master_base_sequence_pkg::*;
    `include "uvm_macros.svh"

    // I2C_Subsystem register sequence class
    class I2C_Subsystem_register_sequence_class extends I2C_Master_base_sequence_class;

        // Factory registration
        `uvm_object_utils(I2C_Subsystem_register_sequence_class)

        // Constructor
        function new(string name = "I2C_Subsystem_register_sequence_class");
            super.new(name);
        endfunction //new()

        // Body task
        task body();
            bit [7:0] rd_q [$];
            bit [7:0] no_data [$];
            bit [7:0] p;

            // address and STOP, no data: the slave must ACK
            write_transfer(REG_ADDR, no_data);

            // pointer 0, registers 0..6, 8'h88 to the ID (ignored), no STOP
            write_transfer(REG_ADDR, '{8'h00, 8'h11, 8'h22, 8'h33, 8'h44, 8'h55, 8'h66, 8'h77, 8'h88}, 1'b0);
            // repeated START, read 9: registers 0..6, the ID, register 0 again
            read_transfer(REG_ADDR, 9, rd_q);

            // write one register, then pointer write + repeated START + read it back
            for (int i = 0; i < 8; i++) begin
                p = i;
                write_transfer(REG_ADDR, '{p, 8'hA0 | p});
                write_transfer(REG_ADDR, '{p}, 1'b0);
                read_transfer(REG_ADDR, 1, rd_q);
            end
        endtask

    endclass //I2C_Subsystem_register_sequence_class

endpackage //I2C_Subsystem_register_sequence_pkg
