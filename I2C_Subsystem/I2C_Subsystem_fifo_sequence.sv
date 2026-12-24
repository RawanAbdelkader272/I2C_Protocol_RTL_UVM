////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Subsystem_fifo_sequence
// FIFO slave through the DUT master: empty NACK, fill past full, write when
// full, drain past empty, write/read with repeated STARTs, and transfers to
// an address no device owns.
////////////////////////////////////////////////////////////////////////////////

package I2C_Subsystem_fifo_sequence_pkg;

    // Import UVM and related packages
    import uvm_pkg::*;
    import I2C_shared_pkg::*;
    import I2C_Master_base_sequence_pkg::*;
    `include "uvm_macros.svh"

    // I2C_Subsystem FIFO sequence class
    class I2C_Subsystem_fifo_sequence_class extends I2C_Master_base_sequence_class;

        // Factory registration
        `uvm_object_utils(I2C_Subsystem_fifo_sequence_class)

        // Constructor
        function new(string name = "I2C_Subsystem_fifo_sequence_class");
            super.new(name);
        endfunction //new()

        // Body task
        task body();
            bit [7:0] rd_q [$];

            // reset in the middle of a write transfer: the FIFO is empty again
            write_transfer(FIFO_ADDR, '{8'h5A, 8'hA5}, 1'b0);
            send_reset();

            // empty: address + R NACKed
            read_transfer(FIFO_ADDR, 1, rd_q);

            // 9 bytes: 8 accepted (each stretched), the 9th NACKed, the master stops
            write_transfer(FIFO_ADDR, '{8'h01, 8'h02, 8'h03, 8'h04, 8'h05, 8'h06, 8'h07, 8'h08, 8'h09});

            // full: the first byte NACKed
            write_transfer(FIFO_ADDR, '{8'hEE});

            // read 10: 8 stored bytes, then 0xFF twice
            read_transfer(FIFO_ADDR, 10, rd_q);

            // empty again
            read_transfer(FIFO_ADDR, 1, rd_q);

            // write 3, repeated START, read 2, repeated START, read 2 (1 left + 0xFF)
            write_transfer(FIFO_ADDR, '{8'hAA, 8'h55, 8'hC3}, 1'b0);
            read_transfer(FIFO_ADDR, 2, rd_q, 1'b0);
            read_transfer(FIFO_ADDR, 2, rd_q);

            // nobody owns 0x50: both directions NACKed
            write_transfer(7'h50, '{8'h12});
            read_transfer(7'h50, 1, rd_q);
        endtask

    endclass //I2C_Subsystem_fifo_sequence_class

endpackage //I2C_Subsystem_fifo_sequence_pkg
