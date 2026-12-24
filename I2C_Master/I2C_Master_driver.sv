////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Master_driver
// Drives one command on the command port and waits for done. At block level
// (is_top = 0) it also plays the slave on the bus: ACK bit for WRITE, data
// bits for READ, and clock stretching. All pin changes happen on the clk
// falling edge, away from the DUT's rising edge.
////////////////////////////////////////////////////////////////////////////////

package I2C_Master_driver_pkg;

    // Import UVM and related packages
    import uvm_pkg::*;
    import I2C_shared_pkg::*;
    import I2C_Master_sequence_item_pkg::*;
    import I2C_Master_config_pkg::*;
    `include "uvm_macros.svh"

    // I2C_Master driver class extending uvm_driver
    class I2C_Master_driver_class extends uvm_driver #(I2C_Master_sequence_item_class);

        // Factory registration
        `uvm_component_utils(I2C_Master_driver_class)

        // Sequence item, config and interface declarations
        I2C_Master_sequence_item_class driver_sequence_item;
        I2C_Master_config_class        driver_config_db;
        virtual I2C_Master_interface   driver_interface;

        // Constructor
        function new(string name = "I2C_Master_driver_class", uvm_component parent = null);
            super.new(name, parent);
        endfunction

        // Build phase
        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            if (!uvm_config_db#(I2C_Master_config_class)::get(this, "", "master_cfg", driver_config_db))
                `uvm_fatal("build_phase", "driver cannot get the master config object")
        endfunction //build_phase

        // Run phase: power-on reset, then one command per item
        task run_phase(uvm_phase phase);
            super.run_phase(phase);
            driver_interface.cmd_valid = 1'b0;
            driver_interface.cmd       = CMD_START;
            driver_interface.wdata     = 8'h00;
            driver_interface.ack_out   = 1'b1;
            driver_interface.tb_scl_oe = 1'b0;
            driver_interface.tb_sda_oe = 1'b0;
            driver_interface.rst_n     = 1'b0;
            repeat (2) @(negedge driver_interface.clk);
            driver_interface.rst_n     = 1'b1;
            forever begin
                seq_item_port.get_next_item(driver_sequence_item);
                if (!driver_sequence_item.rst_n)
                    apply_reset();
                else
                    drive_command(driver_sequence_item);
                seq_item_port.item_done();
            end
        endtask //run_phase

        // Reset pulse; the emulated slave lets go of the bus
        task apply_reset();
            @(negedge driver_interface.clk);
            driver_interface.rst_n     = 1'b0;
            driver_interface.cmd_valid = 1'b0;
            driver_interface.tb_scl_oe = 1'b0;
            driver_interface.tb_sda_oe = 1'b0;
            repeat (2) @(negedge driver_interface.clk);
            driver_interface.rst_n     = 1'b1;
            repeat (Q) @(negedge driver_interface.clk);
        endtask

        // One command: valid for one cycle, then wait for done
        task drive_command(I2C_Master_sequence_item_class item);
            bit dropped;
            @(negedge driver_interface.clk);
            while (driver_interface.cmd_ready !== 1'b1) @(negedge driver_interface.clk);
            driver_interface.cmd_valid = 1'b1;
            driver_interface.cmd       = item.cmd;
            driver_interface.wdata     = item.wdata;
            driver_interface.ack_out   = item.ack_out;
            @(negedge driver_interface.clk);            // taken on the rising edge in between
            driver_interface.cmd_valid = 1'b0;
            dropped = driver_interface.done;            // a dropped command ends at once
            if (!dropped) begin
                fork
                    if (!driver_config_db.is_top) emulate_slave(item);
                    wait_done(item);
                join
            end
            item.rdata  = driver_interface.rdata;
            item.ack_in = driver_interface.ack_in;
        endtask

        // Wait for the done pulse, up to WAIT_LIMIT cycles
        task wait_done(I2C_Master_sequence_item_class item);
            int unsigned waited = 0;
            while (driver_interface.done !== 1'b1) begin
                if (waited == WAIT_LIMIT)
                    `uvm_fatal("run_phase", $sformatf("no done pulse after %0d cycles, command %s", WAIT_LIMIT, item.cmd.name()))
                @(negedge driver_interface.clk);
                waited++;
            end
        endtask

        // Slave behaviour for one command (block level only)
        task emulate_slave(I2C_Master_sequence_item_class item);
            fork
                // clock stretching: only when SCL is already low (bus owned)
                if (item.stretch != 0 && driver_interface.scl === 1'b0) begin
                    driver_interface.tb_scl_oe = 1'b1;
                    repeat (item.stretch) @(negedge driver_interface.clk);
                    driver_interface.tb_scl_oe = 1'b0;
                end
                case (item.cmd)
                    CMD_WRITE: begin
                        repeat (8) @(negedge driver_interface.scl);     // 8 data bits from the master
                        hold_time();
                        driver_interface.tb_sda_oe = ~item.slv_ack;     // ACK = pull SDA low
                        @(negedge driver_interface.scl);                // end of the ACK bit
                        hold_time();
                        driver_interface.tb_sda_oe = 1'b0;
                    end
                    CMD_READ: begin
                        driver_interface.tb_sda_oe = ~item.slv_rdata[7];
                        for (int i = 6; i >= 0; i--) begin
                            @(negedge driver_interface.scl);
                            hold_time();
                            driver_interface.tb_sda_oe = ~item.slv_rdata[i];
                        end
                        @(negedge driver_interface.scl);                // the master sends the ACK bit
                        hold_time();
                        driver_interface.tb_sda_oe = 1'b0;
                    end
                    default: ;
                endcase
            join
        endtask

        // SDA moves a few cycles after SCL falls, like a real slave
        task hold_time();
            repeat (3) @(negedge driver_interface.clk);
        endtask

    endclass //I2C_Master_driver_class

endpackage //I2C_Master_driver_pkg
