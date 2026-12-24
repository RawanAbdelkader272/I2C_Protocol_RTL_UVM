////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Slave_directed_register_sequence
// Register slave: fill all registers in one burst (including a write to the
// read-only ID), read them back after a repeated START with the pointer
// wrapping, pointer-only writes, a pointer byte with its upper bits set, and a
// write and read-back at every pointer value. Last, a reset in the middle of a
// write transfer, then a read of all reset values.
////////////////////////////////////////////////////////////////////////////////

package I2C_Slave_directed_register_sequence_pkg;

    // Import UVM and related packages
    import uvm_pkg::*;
    import I2C_shared_pkg::*;
    import I2C_Slave_base_sequence_pkg::*;
    `include "uvm_macros.svh"

    // I2C_Slave directed register sequence class
    class I2C_Slave_directed_register_sequence_class extends I2C_Slave_base_sequence_class;

        // Factory registration
        `uvm_object_utils(I2C_Slave_directed_register_sequence_class)

        // Constructor
        function new(string name = "I2C_Slave_directed_register_sequence_class");
            super.new(name);
        endfunction //new()

        // Body task
        task body();
            bit [7:0] p;

            // pointer 0, registers 0..6, then 8'h88 to the ID register (ignored); pointer wraps to 0
            write_transfer(REG_ADDR, '{8'h00, 8'h11, 8'h22, 8'h33, 8'h44, 8'h55, 8'h66, 8'h77, 8'h88}, 1'b1);
            // repeated START, read 9: registers 0..6, the ID, then register 0 again
            read_transfer(REG_ADDR, 9);

            // pointer-only write, repeated START, read 3: registers 5, 6 and the ID
            write_transfer(REG_ADDR, '{8'h05}, 1'b1);
            read_transfer(REG_ADDR, 3);

            // pointer byte 8'hFA uses only bits 2..0 (register 2)
            write_transfer(REG_ADDR, '{8'hFA, 8'hC3});
            write_transfer(REG_ADDR, '{8'h02}, 1'b1);
            read_transfer(REG_ADDR, 1);

            // read without a pointer write: continues from the current pointer
            read_transfer(REG_ADDR, 2);

            // write and read back at every pointer value
            for (int i = 0; i < 8; i++) begin
                p = i;
                write_transfer(REG_ADDR, '{p, 8'hA0 | p});
                write_transfer(REG_ADDR, '{p}, 1'b1);
                read_transfer(REG_ADDR, 1);
            end

            // reset in the middle of a write transfer: registers and pointer back to 0
            write_transfer(REG_ADDR, '{8'h03, 8'h5A}, 1'b1);
            send_reset();
            read_transfer(REG_ADDR, 8);
        endtask

    endclass //I2C_Slave_directed_register_sequence_class

endpackage //I2C_Slave_directed_register_sequence_pkg
