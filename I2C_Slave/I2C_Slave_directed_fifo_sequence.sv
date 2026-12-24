////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Slave_directed_fifo_sequence
// FIFO slave: reset in a write transfer, read when empty (address NACK), fill
// past full (data NACK), write when full, drain and read past empty (0xFF),
// and a write followed by a read with a repeated START.
////////////////////////////////////////////////////////////////////////////////

package I2C_Slave_directed_fifo_sequence_pkg;

    // Import UVM and related packages
    import uvm_pkg::*;
    import I2C_shared_pkg::*;
    import I2C_Slave_base_sequence_pkg::*;
    `include "uvm_macros.svh"

    // I2C_Slave directed FIFO sequence class
    class I2C_Slave_directed_fifo_sequence_class extends I2C_Slave_base_sequence_class;

        // Factory registration
        `uvm_object_utils(I2C_Slave_directed_fifo_sequence_class)

        // Constructor
        function new(string name = "I2C_Slave_directed_fifo_sequence_class");
            super.new(name);
        endfunction //new()

        // Body task
        task body();
            // reset in the middle of a write transfer: the FIFO is empty again
            write_transfer(FIFO_ADDR, '{8'h5A, 8'hA5}, 1'b1);
            send_reset();

            // empty: address + R is NACKed
            read_transfer(FIFO_ADDR, 1);

            // 9 bytes: 8 accepted (each one stretched), the 9th NACKed
            write_transfer(FIFO_ADDR, '{8'h01, 8'h02, 8'h03, 8'h04, 8'h05, 8'h06, 8'h07, 8'h08, 8'h09});

            // full: the first byte is NACKed
            write_transfer(FIFO_ADDR, '{8'hEE});

            // read 10: the 8 stored bytes in order, then 0xFF twice
            read_transfer(FIFO_ADDR, 10);

            // empty again
            read_transfer(FIFO_ADDR, 1);

            // write 3, repeated START, read 2, then read 2 more (1 left + 0xFF)
            write_transfer(FIFO_ADDR, '{8'hA1, 8'hB2, 8'hC3}, 1'b1);
            read_transfer(FIFO_ADDR, 2);
            read_transfer(FIFO_ADDR, 2);
        endtask

    endclass //I2C_Slave_directed_fifo_sequence_class

endpackage //I2C_Slave_directed_fifo_sequence_pkg
