////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Master_sequence_item
// One master command. The sequence sets the command and, at block level, how
// the emulated slave answers it. The monitor fills the command port outputs
// and what it saw on the bus during the command.
////////////////////////////////////////////////////////////////////////////////

package I2C_Master_sequence_item_pkg;

    // Import UVM and related packages
    import uvm_pkg::*;
    import I2C_shared_pkg::*;
    `include "uvm_macros.svh"

    // I2C_Master sequence item class extending uvm_sequence_item
    class I2C_Master_sequence_item_class extends uvm_sequence_item;

        // Factory registration
        `uvm_object_utils(I2C_Master_sequence_item_class)

        // command port inputs
        rand bit          rst_n;
        rand cmd_e        cmd;
        rand bit [7:0]    wdata;
        rand bit          ack_out;          // READ: 0 = ACK the byte, 1 = NACK

        // slave emulated by the driver (block level only)
        rand bit          slv_ack;          // WRITE: ACK bit the slave gives (0 = ACK)
        rand bit [7:0]    slv_rdata;        // READ : byte the slave sends
        rand int unsigned stretch;          // clk cycles the slave holds SCL low when the command starts

        // command port outputs (written back by the driver, captured by the monitor)
        bit [7:0]         rdata;
        bit               ack_in;

        // what the monitor saw on the bus during the command
        bit               bus_busy_before;  // the bus was owned (START seen, no STOP) when the command was taken
        bit               bus_start;        // a START or repeated START condition
        bit               bus_stop;         // a STOP condition
        int unsigned      bus_bits;         // SCL rising edges
        bit [7:0]         bus_data;         // first 8 bits sampled on SDA, MSB first
        bit               bus_ack;          // 9th bit sampled on SDA
        int unsigned      stretch_cycles;   // clk cycles the DUT released SCL but SCL stayed low

        // Constructor
        function new(string name = "I2C_Master_sequence_item_class");
            super.new(name);
        endfunction //new()

        // reset is applied by the reset sequence, not at random
        constraint c_reset {
            soft rst_n == 1'b1;
        }

        // corner bytes more often
        constraint c_data {
            wdata     dist {8'h00 := 10, 8'hFF := 10, [8'h01:8'hFE] :/ 80};
            slv_rdata dist {8'h00 := 10, 8'hFF := 10, [8'h01:8'hFE] :/ 80};
        }

        // the emulated slave mostly ACKs and sometimes stretches SCL
        constraint c_slave {
            slv_ack dist {1'b0 := 85, 1'b1 := 15};
            stretch dist {0 := 80, [3*Q:8*Q] :/ 20};
        }

        function string convert2string();
            return $sformatf("rst_n=%0b cmd=%s wdata=%h ack_out=%0b | rdata=%h ack_in=%0b | bus: start=%0b stop=%0b bits=%0d data=%h ack=%0b stretch=%0d",
                             rst_n, cmd.name(), wdata, ack_out, rdata, ack_in,
                             bus_start, bus_stop, bus_bits, bus_data, bus_ack, stretch_cycles);
        endfunction

    endclass //I2C_Master_sequence_item_class

endpackage //I2C_Master_sequence_item_pkg
