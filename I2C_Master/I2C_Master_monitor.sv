////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Master_monitor
// Two watchers run together:
//   watch_commands : an item starts when a command is taken on the command
//                    port and is written out when done comes
//   watch_bus      : decodes SCL/SDA (bits, START, STOP) into the item that
//                    is open, so the scoreboard can compare the command with
//                    what really happened on the wires
////////////////////////////////////////////////////////////////////////////////

package I2C_Master_monitor_pkg;

    // Import UVM and related packages
    import uvm_pkg::*;
    import I2C_shared_pkg::*;
    import I2C_Master_sequence_item_pkg::*;
    `include "uvm_macros.svh"

    // I2C_Master monitor class extending uvm_monitor
    class I2C_Master_monitor_class extends uvm_monitor;

        // Factory registration
        `uvm_component_utils(I2C_Master_monitor_class)

        // Virtual interface for monitoring DUT signals
        virtual I2C_Master_interface monitor_interface;
        // Sequence item to capture monitored values
        I2C_Master_sequence_item_class monitor_sequence_item;

        // Analysis port to send sequence items to subscribers
        uvm_analysis_port #(I2C_Master_sequence_item_class) monitor_analysis_port;

        bit collecting;     // a command is running and its item is open
        bit bus_busy;       // START seen on the bus and no STOP since

        // Constructor
        function new(string name = "I2C_Master_monitor_class", uvm_component parent = null);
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
                watch_commands();
                watch_bus();
            join
        endtask //run_phase

        // Command port, sampled on the clk rising edge
        task watch_commands();
            bit in_reset = 0;
            forever begin
                @(posedge monitor_interface.clk);

                // reset: close everything and tell the scoreboard once
                if (monitor_interface.rst_n !== 1'b1) begin
                    if (!in_reset) begin
                        in_reset   = 1;
                        collecting = 0;
                        bus_busy   = 0;
                        monitor_sequence_item = I2C_Master_sequence_item_class::type_id::create("monitor_sequence_item");
                        monitor_sequence_item.rst_n = 1'b0;
                        monitor_analysis_port.write(monitor_sequence_item);
                    end
                    continue;
                end
                in_reset = 0;

                if (collecting) begin
                    // the DUT let go of SCL but SCL is still low: a slave is stretching
                    if (monitor_interface.dut_scl_oe === 1'b0 && monitor_interface.scl === 1'b0)
                        monitor_sequence_item.stretch_cycles++;
                    if (monitor_interface.done === 1'b1) begin
                        monitor_sequence_item.rdata  = monitor_interface.rdata;
                        monitor_sequence_item.ack_in = monitor_interface.ack_in;
                        collecting = 0;
                        monitor_analysis_port.write(monitor_sequence_item);
                    end
                end

                if (monitor_interface.cmd_valid === 1'b1 && monitor_interface.cmd_ready === 1'b1) begin
                    monitor_sequence_item = I2C_Master_sequence_item_class::type_id::create("monitor_sequence_item");
                    monitor_sequence_item.rst_n           = 1'b1;
                    monitor_sequence_item.cmd             = cmd_e'(monitor_interface.cmd);
                    monitor_sequence_item.wdata           = monitor_interface.wdata;
                    monitor_sequence_item.ack_out         = monitor_interface.ack_out;
                    monitor_sequence_item.bus_busy_before = bus_busy;
                    collecting = 1;
                end
            end
        endtask

        // Bus decoder: wakes up on every SCL/SDA change
        task watch_bus();
            logic scl_prev = 1'b1;
            logic sda_prev = 1'b1;
            forever begin
                @(monitor_interface.scl or monitor_interface.sda);
                if (monitor_interface.rst_n === 1'b1) begin
                    if (monitor_interface.scl === 1'b1 && scl_prev === 1'b0) begin
                        // SCL rising edge: one bit
                        if (collecting) begin
                            if (monitor_sequence_item.bus_bits < 8)
                                monitor_sequence_item.bus_data = {monitor_sequence_item.bus_data[6:0], monitor_interface.sda};
                            else if (monitor_sequence_item.bus_bits == 8)
                                monitor_sequence_item.bus_ack = monitor_interface.sda;
                            monitor_sequence_item.bus_bits++;
                        end
                    end else if (monitor_interface.scl === 1'b1 && scl_prev === 1'b1) begin
                        if (sda_prev === 1'b1 && monitor_interface.sda === 1'b0) begin
                            // SDA fell while SCL high: START
                            bus_busy = 1;
                            if (collecting) monitor_sequence_item.bus_start = 1;
                        end else if (sda_prev === 1'b0 && monitor_interface.sda === 1'b1) begin
                            // SDA rose while SCL high: STOP
                            bus_busy = 0;
                            if (collecting) monitor_sequence_item.bus_stop = 1;
                        end
                    end
                end
                scl_prev = monitor_interface.scl;
                sda_prev = monitor_interface.sda;
            end
        endtask

    endclass //I2C_Master_monitor_class

endpackage //I2C_Master_monitor_pkg
