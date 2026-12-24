////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Slave_monitor
// Rebuilds whole transfers from SCL/SDA only: START or repeated START,
// address byte + ACK, then data bytes + ACKs, up to the STOP or the next
// repeated START. Does not depend on who is the master, so it works at block
// level (driver as master) and at subsystem level (DUT master).
////////////////////////////////////////////////////////////////////////////////

package I2C_Slave_monitor_pkg;

    // Import UVM and related packages
    import uvm_pkg::*;
    import I2C_shared_pkg::*;
    import I2C_Slave_sequence_item_pkg::*;
    `include "uvm_macros.svh"

    // I2C_Slave monitor class extending uvm_monitor
    class I2C_Slave_monitor_class extends uvm_monitor;

        // Factory registration
        `uvm_component_utils(I2C_Slave_monitor_class)

        // Virtual interface for monitoring DUT signals
        virtual I2C_Slave_interface monitor_interface;
        // Sequence item to capture monitored values
        I2C_Slave_sequence_item_class monitor_sequence_item;

        // Analysis port to send sequence items to subscribers
        uvm_analysis_port #(I2C_Slave_sequence_item_class) monitor_analysis_port;

        bit          in_transfer;     // between a START and a STOP / repeated START
        bit          addr_done;       // address byte and its ACK bit seen
        int unsigned bitcnt;          // SCL rising edges in the current byte
        bit [7:0]    shift;
        int unsigned stretch_count;   // clk cycles the FIFO slave held SCL low

        // Constructor
        function new(string name = "I2C_Slave_monitor_class", uvm_component parent = null);
            super.new(name, parent);
        endfunction //new()

        // Build phase: create analysis port
        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            monitor_analysis_port = new("monitor_analysis_port", this);
        endfunction

        // Run phase
        task run_phase(uvm_phase phase);
            super.run_phase(phase);
            fork
                watch_reset_and_stretch();
                watch_bus();
            join
        endtask //run_phase

        // clk based: reset items and stretch counting
        task watch_reset_and_stretch();
            bit in_reset = 0;
            forever begin
                @(posedge monitor_interface.clk);
                if (monitor_interface.rst_n !== 1'b1) begin
                    if (!in_reset) begin
                        in_reset    = 1;
                        in_transfer = 0;                // an open transfer is dropped
                        monitor_sequence_item = I2C_Slave_sequence_item_class::type_id::create("monitor_sequence_item");
                        monitor_sequence_item.rst_n = 1'b0;
                        monitor_analysis_port.write(monitor_sequence_item);
                    end
                end else begin
                    in_reset = 0;
                    if (in_transfer && monitor_interface.fifo_scl_oe === 1'b1) stretch_count++;
                end
            end
        endtask

        // Bus decoder: wakes up on every SCL/SDA change
        task watch_bus();
            logic scl_prev = 1'b1;
            logic sda_prev = 1'b1;
            bit   restart;
            forever begin
                @(monitor_interface.scl or monitor_interface.sda);
                if (monitor_interface.rst_n === 1'b1) begin
                    if (monitor_interface.scl === 1'b1 && scl_prev === 1'b0) begin
                        sample_bit(monitor_interface.sda);                      // SCL rising edge
                    end else if (monitor_interface.scl === 1'b1 && scl_prev === 1'b1) begin
                        if (sda_prev === 1'b1 && monitor_interface.sda === 1'b0) begin
                            restart = in_transfer;                              // START / repeated START
                            end_transfer();
                            begin_transfer(restart);
                        end else if (sda_prev === 1'b0 && monitor_interface.sda === 1'b1) begin
                            end_transfer();                                     // STOP
                        end
                    end
                end
                scl_prev = monitor_interface.scl;
                sda_prev = monitor_interface.sda;
            end
        endtask

        function void begin_transfer(bit restart);
            monitor_sequence_item = I2C_Slave_sequence_item_class::type_id::create("monitor_sequence_item");
            monitor_sequence_item.rst_n          = 1'b1;
            monitor_sequence_item.restart_before = restart;
            in_transfer   = 1;
            addr_done     = 0;
            bitcnt        = 0;
            stretch_count = 0;
        endfunction

        function void sample_bit(bit b);
            if (!in_transfer) return;
            bitcnt++;
            if (bitcnt <= 8) shift = {shift[6:0], b};
            if (bitcnt == 9) begin                          // ACK bit (SDA low = ACK)
                if (!addr_done) begin
                    monitor_sequence_item.addr     = shift[7:1];
                    monitor_sequence_item.rw       = shift[0];
                    monitor_sequence_item.addr_ack = !b;
                    addr_done = 1;
                end else begin
                    monitor_sequence_item.bytes.push_back(shift);
                    monitor_sequence_item.acks.push_back(!b);
                end
                bitcnt = 0;
            end
        endfunction

        // publish the open transfer if its address byte was complete
        function void end_transfer();
            if (in_transfer && addr_done) begin
                monitor_sequence_item.stretch_cycles = stretch_count;
                if (monitor_sequence_item.addr == REG_ADDR)
                    monitor_sequence_item.device = DEV_REG;
                else if (monitor_sequence_item.addr == FIFO_ADDR)
                    monitor_sequence_item.device = DEV_FIFO;
                else
                    monitor_sequence_item.device = DEV_NONE;
                monitor_analysis_port.write(monitor_sequence_item);
            end
            in_transfer = 0;
        endfunction

    endclass //I2C_Slave_monitor_class

endpackage //I2C_Slave_monitor_pkg
