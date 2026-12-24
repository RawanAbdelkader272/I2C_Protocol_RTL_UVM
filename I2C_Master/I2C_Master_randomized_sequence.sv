////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Master_randomized_sequence
// One random transfer per start: START, address byte, 1..4 data bytes
// (WRITEs, or READs with the last one NACKed), then STOP or nothing (the next
// transfer then starts with a repeated START). Every command carries a random
// slave answer: ACK/NACK, read data and clock stretching.
////////////////////////////////////////////////////////////////////////////////

package I2C_Master_randomized_sequence_pkg;

    // Import UVM and related packages
    import uvm_pkg::*;
    import I2C_shared_pkg::*;
    import I2C_Master_base_sequence_pkg::*;
    `include "uvm_macros.svh"

    // I2C_Master randomized sequence class
    class I2C_Master_randomized_sequence_class extends I2C_Master_base_sequence_class;

        // Factory registration
        `uvm_object_utils(I2C_Master_randomized_sequence_class)

        rand bit [6:0]    addr;
        rand bit          rw;           // 1 = read transfer
        rand int unsigned count;        // data bytes
        rand bit          stop;         // 0 = leave the bus for a repeated START
        rand bit          do_reset;     // reset instead of a transfer

        constraint c_transfer {
            count inside {[1:4]};
            stop     dist {1'b1 := 75, 1'b0 := 25};
            do_reset dist {1'b0 := 98, 1'b1 := 2};
        }

        // Constructor
        function new(string name = "I2C_Master_randomized_sequence_class");
            super.new(name);
        endfunction //new()

        // Body task
        task body();
            if (do_reset) begin
                send_reset();
                return;
            end
            send_random(CMD_START);
            send_random(CMD_WRITE, 1'b1, {addr, rw});               // address byte
            if (base_sequence_item.ack_in == 1'b0) begin
                for (int i = 0; i < count; i++) begin
                    if (rw) begin
                        send_random(CMD_READ, 1'b0, 8'h00, 1'b1, (i == count - 1));
                    end else begin
                        send_random(CMD_WRITE);
                        if (base_sequence_item.ack_in) break;       // slave refused the byte
                    end
                end
            end
            if (stop) send_random(CMD_STOP);
        endtask

    endclass //I2C_Master_randomized_sequence_class

endpackage //I2C_Master_randomized_sequence_pkg
