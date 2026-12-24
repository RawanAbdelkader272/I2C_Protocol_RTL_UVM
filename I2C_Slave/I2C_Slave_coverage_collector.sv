////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Slave_coverage_collector
// Functional coverage of the bus transfers. A small shadow of the FIFO level
// and the register pointer is rebuilt from the transfers, only to name the
// corner cases (full, empty, read past empty, pointer wrap, ID write).
////////////////////////////////////////////////////////////////////////////////

package I2C_Slave_coverage_collector_pkg;

    // Import UVM and related packages
    import uvm_pkg::*;
    import I2C_shared_pkg::*;
    import I2C_Slave_sequence_item_pkg::*;
    `include "uvm_macros.svh"

    // I2C_Slave coverage collector class extending uvm_component
    class I2C_Slave_coverage_collector_class extends uvm_component;

        // Factory registration
        `uvm_component_utils(I2C_Slave_coverage_collector_class)

        uvm_analysis_export   #(I2C_Slave_sequence_item_class) cov_export;
        uvm_tlm_analysis_fifo #(I2C_Slave_sequence_item_class) cov_fifo;

        I2C_Slave_sequence_item_class cov_item;

        // shadow state at the start of the transfer
        int unsigned fifo_level;
        bit [2:0]    reg_ptr;

        // values of the transfer being sampled
        int unsigned n_bytes;
        bit          fifo_full_nack;    // a FIFO byte was NACKed
        bit          fifo_empty_nack;   // FIFO address + R was NACKed
        bit          read_past_empty;   // more FIFO bytes read than stored
        bit          ptr_wrap;          // register pointer went 7 -> 0
        bit          id_write;          // a byte was written to register 7
        bit          stretched;

        covergroup slave_cg;

            // 1) both slaves and the empty address space, read and written
            cp_device: coverpoint cov_item.device {
                bins reg_slave  = {DEV_REG};
                bins fifo_slave = {DEV_FIFO};
                bins no_device  = {DEV_NONE};
            }
            cp_rw: coverpoint cov_item.rw {
                bins write = {0};
                bins read  = {1};
            }
            cx_device_rw: cross cp_device, cp_rw;

            // 2) address ACK / NACK for each device
            cp_addr_ack: coverpoint cov_item.addr_ack {
                bins nack = {0};
                bins ack  = {1};
            }
            cx_device_ack: cross cp_device, cp_addr_ack {
                ignore_bins reg_nack  = binsof(cp_device.reg_slave) && binsof(cp_addr_ack.nack);
                ignore_bins none_ack  = binsof(cp_device.no_device) && binsof(cp_addr_ack.ack);
            }

            // 3) transfer length
            cp_length: coverpoint n_bytes iff (cov_item.addr_ack) {
                bins zero  = {0};
                bins one   = {1};
                bins few   = {[2:7]};
                bins eight = {8};
                bins many  = {[9:$]};
            }

            // 4) START and repeated START before reads and writes
            cp_restart: coverpoint cov_item.restart_before {
                bins start          = {0};
                bins repeated_start = {1};
            }
            cx_restart_rw: cross cp_restart, cp_rw;

            // 5) FIFO level at the start of a FIFO transfer
            cp_fifo_level: coverpoint fifo_level iff (cov_item.device == DEV_FIFO) {
                bins empty   = {0};
                bins partial = {[1:FIFO_DEPTH-1]};
                bins full    = {FIFO_DEPTH};
            }
            cx_fifo_level_rw: cross cp_fifo_level, cp_rw;

            // 6) FIFO corner cases
            cp_fifo_full_nack:  coverpoint fifo_full_nack  { bins seen = {1}; }
            cp_fifo_empty_nack: coverpoint fifo_empty_nack { bins seen = {1}; }
            cp_read_past_empty: coverpoint read_past_empty { bins seen = {1}; }
            cp_stretched: coverpoint stretched iff (cov_item.device == DEV_FIFO && !cov_item.rw && cov_item.addr_ack) {
                bins no  = {0};
                bins yes = {1};
            }

            // 7) register pointer: every start pointer of a read, wrap, ID write
            cp_reg_ptr: coverpoint reg_ptr iff (cov_item.device == DEV_REG && cov_item.rw) {
                bins ptr[] = {[0:7]};
            }
            cp_ptr_wrap: coverpoint ptr_wrap { bins seen = {1}; }
            cp_id_write: coverpoint id_write { bins seen = {1}; }

        endgroup

        // Constructor
        function new(string name = "I2C_Slave_coverage_collector_class", uvm_component parent = null);
            super.new(name, parent);
            slave_cg = new();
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
            fifo_level = 0;
            reg_ptr    = 3'd0;
            forever begin
                cov_fifo.get(cov_item);
                if (!cov_item.rst_n) begin
                    fifo_level = 0;
                    reg_ptr    = 3'd0;
                    continue;
                end
                sample_transfer();
            end
        endtask

        function void sample_transfer();
            bit [2:0]    ptr;
            int unsigned accepted = 0;

            n_bytes         = cov_item.bytes.size();
            fifo_full_nack  = 0;
            fifo_empty_nack = 0;
            read_past_empty = 0;
            ptr_wrap        = 0;
            id_write        = 0;
            stretched       = (cov_item.stretch_cycles != 0);
            ptr             = reg_ptr;

            if (cov_item.device == DEV_FIFO) begin
                if (cov_item.rw && !cov_item.addr_ack) fifo_empty_nack = 1;
                if (!cov_item.rw) foreach (cov_item.acks[i]) if (!cov_item.acks[i]) fifo_full_nack = 1;
                if (cov_item.rw && cov_item.addr_ack && n_bytes > fifo_level) read_past_empty = 1;
                if (!cov_item.rw) foreach (cov_item.acks[i]) if (cov_item.acks[i]) accepted++;
            end

            if (cov_item.device == DEV_REG) begin
                foreach (cov_item.bytes[i]) begin
                    if (!cov_item.rw && i == 0) begin
                        ptr = cov_item.bytes[0][2:0];
                    end else begin
                        if (ptr == 3'd7) begin
                            ptr_wrap = 1;
                            if (!cov_item.rw) id_write = 1;
                        end
                        ptr++;
                    end
                end
            end

            slave_cg.sample();

            // update the shadow state for the next transfer
            if (cov_item.device == DEV_FIFO) begin
                if (!cov_item.rw) fifo_level += accepted;
                else              fifo_level  = (n_bytes >= fifo_level) ? 0 : fifo_level - n_bytes;
            end
            if (cov_item.device == DEV_REG) reg_ptr = ptr;
        endfunction

    endclass //I2C_Slave_coverage_collector_class

endpackage //I2C_Slave_coverage_collector_pkg
