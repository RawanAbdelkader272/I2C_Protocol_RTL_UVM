////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Slave_sequence_item
// One bus transfer: START (or repeated START), address byte, data bytes, and
// STOP unless restart is set. The sequence fills the rand fields; the monitor
// rebuilds the same transfer from the wires for the scoreboard.
////////////////////////////////////////////////////////////////////////////////

package I2C_Slave_sequence_item_pkg;

    // Import UVM and related packages
    import uvm_pkg::*;
    import I2C_shared_pkg::*;
    `include "uvm_macros.svh"

    // I2C_Slave sequence item class extending uvm_sequence_item
    class I2C_Slave_sequence_item_class extends uvm_sequence_item;

        // Factory registration
        `uvm_object_utils(I2C_Slave_sequence_item_class)

        // transfer the driver sends
        rand bit          rst_n;
        rand device_e     device;           // which slave the address belongs to
        rand bit [6:0]    addr;
        rand bit          rw;               // 1 = read
        rand bit [7:0]    data [];          // write: bytes to send (register slave: data[0] is the pointer)
        rand int unsigned read_count;       // read: bytes to read (the last one is NACKed)
        rand bit          restart;          // no STOP: the next transfer starts with a repeated START

        // what happened on the bus (driver writes it back, monitor rebuilds it)
        bit               restart_before;   // monitor: the transfer started with a repeated START
        bit               addr_ack;         // 1 = the address was ACKed
        bit [7:0]         bytes [$];        // bytes after the address (written or read)
        bit               acks  [$];        // ACK of each byte, 1 = ACK (slave's for writes, master's for reads)
        int unsigned      stretch_cycles;   // monitor: clk cycles the FIFO slave held SCL low

        // Constructor
        function new(string name = "I2C_Slave_sequence_item_class");
            super.new(name);
        endfunction //new()

        constraint c_reset {
            soft rst_n == 1'b1;
        }

        // mostly the two slaves, sometimes an address nobody owns
        constraint c_device {
            device dist {DEV_REG := 45, DEV_FIFO := 45, DEV_NONE := 10};
        }

        // a normal address (0x08..0x77) that no slave owns; post_randomize puts the
        // slave's own address here when a slave is selected
        constraint c_addr {
            addr inside {[7'h08:7'h77]};
            addr != REG_ADDR;
            addr != FIFO_ADDR;
        }

        // set after the solver, so the device weights stay exactly as written
        function void post_randomize();
            case (device)
                DEV_REG : addr = REG_ADDR;
                DEV_FIFO: addr = FIFO_ADDR;
                default : ;
            endcase
        endfunction

        // up to 10 bytes: fills the 8-deep FIFO past full, reads past empty,
        // and walks the register pointer past 7
        constraint c_length {
            data.size() inside {[1:10]};
            read_count  inside {[1:10]};
        }

        constraint c_data {
            foreach (data[i]) data[i] dist {8'h00 := 10, 8'hFF := 10, [8'h01:8'hFE] :/ 80};
        }

        constraint c_restart {
            restart dist {1'b0 := 80, 1'b1 := 20};
        }

        function string convert2string();
            string s;
            s = $sformatf("rst_n=%0b addr=%h rw=%0b addr_ack=%0b restart_before=%0b stretch=%0d bytes:",
                          rst_n, addr, rw, addr_ack, restart_before, stretch_cycles);
            foreach (bytes[i]) s = {s, $sformatf(" %h/%s", bytes[i], acks[i] ? "A" : "N")};
            return s;
        endfunction

    endclass //I2C_Slave_sequence_item_class

endpackage //I2C_Slave_sequence_item_pkg
