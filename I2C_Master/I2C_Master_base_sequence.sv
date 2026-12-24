////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Master_base_sequence
// Helper tasks the master sequences share: single commands and whole
// transfers. The slave fields (slv_ack, slv_rdata, stretch) only matter at
// block level, where the driver plays the slave.
////////////////////////////////////////////////////////////////////////////////

package I2C_Master_base_sequence_pkg;

    // Import UVM and related packages
    import uvm_pkg::*;
    import I2C_shared_pkg::*;
    import I2C_Master_sequence_item_pkg::*;
    `include "uvm_macros.svh"

    // I2C_Master base sequence class extending uvm_sequence
    class I2C_Master_base_sequence_class extends uvm_sequence #(I2C_Master_sequence_item_class);

        // Factory registration
        `uvm_object_utils(I2C_Master_base_sequence_class)

        // Sequence item declaration (holds rdata/ack_in after each command)
        I2C_Master_sequence_item_class base_sequence_item;

        // Constructor
        function new(string name = "I2C_Master_base_sequence_class");
            super.new(name);
        endfunction //new()

        // One command with fixed values
        task send_command(input cmd_e        c,
                          input bit [7:0]    d     = 8'h00,
                          input bit          a     = 1'b1,
                          input bit          s_ack = 1'b0,
                          input bit [7:0]    s_dat = 8'h00,
                          input int unsigned s_str = 0);
            base_sequence_item = I2C_Master_sequence_item_class::type_id::create("base_sequence_item");
            start_item(base_sequence_item);
            base_sequence_item.rst_n     = 1'b1;
            base_sequence_item.cmd       = c;
            base_sequence_item.wdata     = d;
            base_sequence_item.ack_out   = a;
            base_sequence_item.slv_ack   = s_ack;
            base_sequence_item.slv_rdata = s_dat;
            base_sequence_item.stretch   = s_str;
            finish_item(base_sequence_item);
        endtask

        // One randomized command; wdata and ack_out can be fixed
        task send_random(input cmd_e     c,
                         input bit       fix_data = 1'b0,
                         input bit [7:0] d        = 8'h00,
                         input bit       fix_ack  = 1'b0,
                         input bit       a        = 1'b1);
            base_sequence_item = I2C_Master_sequence_item_class::type_id::create("base_sequence_item");
            start_item(base_sequence_item);
            if (!base_sequence_item.randomize() with {rst_n == 1'b1; cmd == c;})
                `uvm_error("send_random", "randomization failed")
            if (fix_data) base_sequence_item.wdata   = d;
            if (fix_ack)  base_sequence_item.ack_out = a;
            finish_item(base_sequence_item);
        endtask

        // Reset pulse
        task send_reset();
            base_sequence_item = I2C_Master_sequence_item_class::type_id::create("base_sequence_item");
            start_item(base_sequence_item);
            base_sequence_item.rst_n = 1'b0;
            finish_item(base_sequence_item);
        endtask

        task send_start(input int unsigned s_str = 0);
            send_command(CMD_START, 8'h00, 1'b1, 1'b0, 8'h00, s_str);
        endtask

        task send_stop(input int unsigned s_str = 0);
            send_command(CMD_STOP, 8'h00, 1'b1, 1'b0, 8'h00, s_str);
        endtask

        // WRITE: returns the ACK bit the master received (0 = ACK)
        task send_byte(input  bit [7:0]    d,
                       output bit          ack_bit,
                       input  bit          s_ack = 1'b0,
                       input  int unsigned s_str = 0);
            send_command(CMD_WRITE, d, 1'b1, s_ack, 8'h00, s_str);
            ack_bit = base_sequence_item.ack_in;
        endtask

        // READ: a = ACK bit to send (0 = ACK, 1 = NACK for the last byte)
        task receive_byte(output bit [7:0]    d,
                          input  bit          a,
                          input  bit [7:0]    s_dat = 8'h00,
                          input  int unsigned s_str = 0);
            send_command(CMD_READ, 8'h00, a, 1'b0, s_dat, s_str);
            d = base_sequence_item.rdata;
        endtask

        // START, address + W, data bytes. Stops sending at the first NACK.
        // stop = 0 leaves the bus owned, so the next START is a repeated START.
        task write_transfer(input bit [6:0] addr,
                            input bit [7:0] data_q [$],
                            input bit       stop = 1'b1);
            bit ack_bit;
            send_start();
            send_byte({addr, 1'b0}, ack_bit);
            if (ack_bit == 1'b0) begin
                foreach (data_q[i]) begin
                    send_byte(data_q[i], ack_bit);
                    if (ack_bit) break;
                end
            end
            if (stop) send_stop();
        endtask

        // START, address + R, count bytes; the last byte is NACKed so the
        // slave lets go of SDA before the STOP / repeated START
        task read_transfer(input  bit [6:0]    addr,
                           input  int unsigned count,
                           output bit [7:0]    data_q [$],
                           input  bit          stop = 1'b1);
            bit       ack_bit;
            bit [7:0] d;
            data_q.delete();
            if (count == 0) count = 1;
            send_start();
            send_byte({addr, 1'b1}, ack_bit);
            if (ack_bit == 1'b0) begin
                for (int i = 0; i < count; i++) begin
                    receive_byte(d, (i == count - 1));
                    data_q.push_back(d);
                end
            end
            if (stop) send_stop();
        endtask

        task body();
        endtask

    endclass //I2C_Master_base_sequence_class

endpackage //I2C_Master_base_sequence_pkg
