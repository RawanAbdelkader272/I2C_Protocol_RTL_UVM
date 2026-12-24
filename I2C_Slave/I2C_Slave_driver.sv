////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Slave_driver
// Pin-level bus master for the slave bench. Sends one transfer per item with
// the same quarter timing as I2C_Master and waits while a slave stretches
// SCL. All pin changes happen on the clk falling edge.
////////////////////////////////////////////////////////////////////////////////

package I2C_Slave_driver_pkg;

    // Import UVM and related packages
    import uvm_pkg::*;
    import I2C_shared_pkg::*;
    import I2C_Slave_sequence_item_pkg::*;
    import I2C_Slave_config_pkg::*;
    `include "uvm_macros.svh"

    // I2C_Slave driver class extending uvm_driver
    class I2C_Slave_driver_class extends uvm_driver #(I2C_Slave_sequence_item_class);

        // Factory registration
        `uvm_component_utils(I2C_Slave_driver_class)

        // Sequence item, config and interface declarations
        I2C_Slave_sequence_item_class driver_sequence_item;
        I2C_Slave_config_class        driver_config_db;
        virtual I2C_Slave_interface   driver_interface;

        bit bus_owned;      // last transfer ended without a STOP: SCL is held low

        // Constructor
        function new(string name = "I2C_Slave_driver_class", uvm_component parent = null);
            super.new(name, parent);
        endfunction

        // Build phase
        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            if (!uvm_config_db#(I2C_Slave_config_class)::get(this, "", "slave_cfg", driver_config_db))
                `uvm_fatal("build_phase", "driver cannot get the slave config object")
        endfunction //build_phase

        // Run phase: power-on reset, then one transfer per item
        task run_phase(uvm_phase phase);
            super.run_phase(phase);
            driver_interface.tb_scl_oe = 1'b0;
            driver_interface.tb_sda_oe = 1'b0;
            driver_interface.rst_n     = 1'b0;
            bus_owned = 0;
            wait_clk(2);
            driver_interface.rst_n     = 1'b1;
            wait_clk(Q);
            forever begin
                seq_item_port.get_next_item(driver_sequence_item);
                if (!driver_sequence_item.rst_n)
                    apply_reset();
                else
                    drive_transfer(driver_sequence_item);
                seq_item_port.item_done();
            end
        endtask //run_phase

        task wait_clk(input int unsigned n);
            repeat (n) @(negedge driver_interface.clk);
        endtask

        // Reset pulse; the master lets go of the bus
        task apply_reset();
            wait_clk(1);
            driver_interface.rst_n     = 1'b0;
            driver_interface.tb_scl_oe = 1'b0;
            driver_interface.tb_sda_oe = 1'b0;
            bus_owned = 0;
            wait_clk(2);
            driver_interface.rst_n     = 1'b1;
            wait_clk(Q);
        endtask

        // Wait until SCL is really high (a slave may hold it low), up to WAIT_LIMIT cycles
        task wait_scl_high();
            int unsigned waited = 0;
            while (driver_interface.scl !== 1'b1) begin
                if (waited == WAIT_LIMIT)
                    `uvm_fatal("run_phase", $sformatf("SCL is still low %0d cycles after the master released it", WAIT_LIMIT))
                wait_clk(1);
                waited++;
            end
        endtask

        // One bit-time. SCL is low on entry and on exit.
        // Returns SDA sampled in the middle of the SCL high time.
        task bit_cycle(input bit b, output bit sampled);
            wait_clk(Q);                                // hold time after SCL fell
            driver_interface.tb_sda_oe = ~b;            // 0 = pull SDA low
            wait_clk(Q);                                // setup time
            driver_interface.tb_scl_oe = 1'b0;          // release SCL
            wait_scl_high();
            wait_clk(Q);
            sampled = driver_interface.sda;
            wait_clk(Q);
            driver_interface.tb_scl_oe = 1'b1;          // pull SCL low
        endtask

        // START from a free bus, or repeated START when the bus is still owned
        task send_start();
            if (bus_owned) begin
                wait_clk(Q);
                driver_interface.tb_sda_oe = 1'b0;      // SDA high while SCL is low
                wait_clk(Q);
                driver_interface.tb_scl_oe = 1'b0;
                wait_scl_high();
            end
            wait_clk(Q);
            driver_interface.tb_sda_oe = 1'b1;          // SDA falls while SCL is high
            wait_clk(Q + 2);
            driver_interface.tb_scl_oe = 1'b1;
            bus_owned = 1;
        endtask

        task send_stop();
            wait_clk(Q);
            driver_interface.tb_sda_oe = 1'b1;          // SDA low while SCL is low
            wait_clk(Q);
            driver_interface.tb_scl_oe = 1'b0;
            wait_scl_high();
            wait_clk(Q);
            driver_interface.tb_sda_oe = 1'b0;          // SDA rises while SCL is high
            wait_clk(Q);                                // bus free time
            bus_owned = 0;
        endtask

        // 8 data bits, then release SDA and read the slave's ACK
        task write_byte(input bit [7:0] b, output bit ack);
            bit s;
            for (int i = 7; i >= 0; i--) bit_cycle(b[i], s);
            bit_cycle(1'b1, s);
            ack = !s;
        endtask

        // 8 bits from the slave, then send ACK (more bytes) or NACK (last byte)
        task read_byte(output bit [7:0] b, input bit ack);
            bit s;
            for (int i = 7; i >= 0; i--) begin
                bit_cycle(1'b1, s);
                b[i] = s;
            end
            bit_cycle(!ack, s);
        endtask

        task drive_transfer(I2C_Slave_sequence_item_class item);
            bit          ack;
            bit [7:0]    b;
            int unsigned n;

            item.bytes.delete();
            item.acks.delete();
            send_start();
            write_byte({item.addr, item.rw}, ack);
            item.addr_ack = ack;
            if (ack) begin
                if (!item.rw) begin
                    foreach (item.data[i]) begin
                        write_byte(item.data[i], ack);
                        item.bytes.push_back(item.data[i]);
                        item.acks.push_back(ack);
                        if (!ack) break;                // stop sending after a NACK
                    end
                end else begin
                    n = (item.read_count == 0) ? 1 : item.read_count;
                    for (int i = 0; i < n; i++) begin
                        read_byte(b, (i != n - 1));     // NACK the last byte
                        item.bytes.push_back(b);
                        item.acks.push_back(i != n - 1);
                    end
                end
            end
            if (!item.restart) send_stop();
        endtask

    endclass //I2C_Slave_driver_class

endpackage //I2C_Slave_driver_pkg
