////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Master_coverage_collector
// Functional coverage of the master commands, built from the monitor items.
////////////////////////////////////////////////////////////////////////////////

package I2C_Master_coverage_collector_pkg;

    // Import UVM and related packages
    import uvm_pkg::*;
    import I2C_shared_pkg::*;
    import I2C_Master_sequence_item_pkg::*;
    `include "uvm_macros.svh"

    // I2C_Master coverage collector class extending uvm_component
    class I2C_Master_coverage_collector_class extends uvm_component;

        // Factory registration
        `uvm_component_utils(I2C_Master_coverage_collector_class)

        uvm_analysis_export   #(I2C_Master_sequence_item_class) cov_export;
        uvm_tlm_analysis_fifo #(I2C_Master_sequence_item_class) cov_fifo;

        I2C_Master_sequence_item_class cov_item;

        bit executed;       // the command ran on the bus (not dropped)
        bit repeated;       // START while the bus was already owned
        bit stretched;      // a slave held SCL low during the command

        covergroup master_cg;

            // 1) every command, and the order of commands inside transfers
            cp_cmd: coverpoint cov_item.cmd iff (executed) {
                bins start         = {CMD_START};
                bins stop          = {CMD_STOP};
                bins write         = {CMD_WRITE};
                bins read          = {CMD_READ};
                bins start_write   = (CMD_START => CMD_WRITE);
                bins write_write   = (CMD_WRITE => CMD_WRITE);
                bins write_read    = (CMD_WRITE => CMD_READ);
                bins read_read     = (CMD_READ  => CMD_READ);
                bins write_stop    = (CMD_WRITE => CMD_STOP);
                bins read_stop     = (CMD_READ  => CMD_STOP);
                bins write_restart = (CMD_WRITE => CMD_START);
                bins read_restart  = (CMD_READ  => CMD_START);
                bins stop_start    = (CMD_STOP  => CMD_START);
            }

            // 2) commands sent before any START (must be dropped)
            cp_dropped: coverpoint cov_item.cmd iff (!executed) {
                bins stop  = {CMD_STOP};
                bins write = {CMD_WRITE};
                bins read  = {CMD_READ};
            }

            // 3) START on a free bus and repeated START
            cp_start_kind: coverpoint repeated iff (executed && cov_item.cmd == CMD_START) {
                bins start          = {0};
                bins repeated_start = {1};
            }

            // 4) ACK bit the master received (WRITE) and sent (READ)
            cp_ack_in: coverpoint cov_item.ack_in iff (executed && cov_item.cmd == CMD_WRITE) {
                bins ack  = {0};
                bins nack = {1};
            }
            cp_ack_out: coverpoint cov_item.ack_out iff (executed && cov_item.cmd == CMD_READ) {
                bins ack  = {0};
                bins nack = {1};
            }

            // 5) data corners
            cp_wdata: coverpoint cov_item.wdata iff (executed && cov_item.cmd == CMD_WRITE) {
                bins zero   = {8'h00};
                bins ones   = {8'hFF};
                bins alt_55 = {8'h55};
                bins alt_aa = {8'hAA};
                bins low    = {[8'h01:8'h7F]};
                bins high   = {[8'h80:8'hFE]};
            }
            cp_rdata: coverpoint cov_item.rdata iff (executed && cov_item.cmd == CMD_READ) {
                bins zero   = {8'h00};
                bins ones   = {8'hFF};
                bins low    = {[8'h01:8'h7F]};
                bins high   = {[8'h80:8'hFE]};
            }

            // 6) clock stretching seen by each command
            cp_exec_cmd: coverpoint cov_item.cmd iff (executed) {
                bins start = {CMD_START};
                bins stop  = {CMD_STOP};
                bins write = {CMD_WRITE};
                bins read  = {CMD_READ};
            }
            cp_stretched: coverpoint stretched iff (executed) {
                bins no  = {0};
                bins yes = {1};
            }
            // READ is left out of the stretched bins: at subsystem level the FIFO
            // slave stretches only after a written byte, never before a READ
            cx_cmd_stretch: cross cp_exec_cmd, cp_stretched {
                ignore_bins read_stretched = binsof(cp_exec_cmd.read) && binsof(cp_stretched.yes);
            }

        endgroup

        // Constructor
        function new(string name = "I2C_Master_coverage_collector_class", uvm_component parent = null);
            super.new(name, parent);
            master_cg = new();
        endfunction

        // Build phase
        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            cov_export = new("cov_export", this);
            cov_fifo   = new("cov_fifo", this);
        endfunction

        // Connect phase
        function void connect_phase(uvm_phase phase);
            super.connect_phase(phase);
            cov_export.connect(cov_fifo.analysis_export);
        endfunction

        // Run phase
        task run_phase(uvm_phase phase);
            super.run_phase(phase);
            forever begin
                cov_fifo.get(cov_item);
                if (!cov_item.rst_n) continue;
                executed  = (cov_item.cmd == CMD_START) || cov_item.bus_busy_before;
                repeated  = (cov_item.cmd == CMD_START) && cov_item.bus_busy_before;
                stretched = (cov_item.stretch_cycles != 0);
                master_cg.sample();
            end
        endtask

    endclass //I2C_Master_coverage_collector_class

endpackage //I2C_Master_coverage_collector_pkg
