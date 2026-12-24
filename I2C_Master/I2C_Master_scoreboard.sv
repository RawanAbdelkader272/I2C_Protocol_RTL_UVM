////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Master_scoreboard
// Checks every command against what the monitor saw on the wires:
//   START : a START (repeated START if the bus was owned) and nothing else
//   STOP  : one SCL pulse and a STOP
//   WRITE : 9 SCL pulses, wdata on SDA, ack_in equal to the 9th bit on SDA
//   READ  : 9 SCL pulses, rdata equal to the 8 bits on SDA, ack_out on the 9th
//   STOP/WRITE/READ before any START: no bus activity at all
// It needs no slave model, so the same scoreboard works at block level and
// at subsystem level.
////////////////////////////////////////////////////////////////////////////////

package I2C_Master_scoreboard_pkg;

    // Import UVM and related packages
    import uvm_pkg::*;
    import I2C_shared_pkg::*;
    import I2C_Master_sequence_item_pkg::*;
    `include "uvm_macros.svh"

    // I2C_Master scoreboard class extending uvm_scoreboard
    class I2C_Master_scoreboard_class extends uvm_scoreboard;

        // Factory registration
        `uvm_component_utils(I2C_Master_scoreboard_class)

        // Sequence item and analysis port declarations
        I2C_Master_sequence_item_class scoreboard_sequence_item;
        uvm_analysis_export   #(I2C_Master_sequence_item_class) scoreboard_analysis_export;
        uvm_tlm_analysis_fifo #(I2C_Master_sequence_item_class) scoreboard_analysis_fifo;

        int correct_case = 0;
        int wrong_case   = 0;

        // reference: the master owns the bus (after its START, before its STOP)
        bit bus_owned_ref = 0;

        // Constructor
        function new(string name = "I2C_Master_scoreboard_class", uvm_component parent = null);
            super.new(name, parent);
        endfunction //new()

        // Build phase
        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            scoreboard_analysis_export = new("scoreboard_analysis_export", this);
            scoreboard_analysis_fifo   = new("scoreboard_analysis_fifo", this);
        endfunction //build_phase()

        // Connect phase
        function void connect_phase(uvm_phase phase);
            super.connect_phase(phase);
            scoreboard_analysis_export.connect(scoreboard_analysis_fifo.analysis_export);
        endfunction //connect_phase()

        // Run phase
        task run_phase(uvm_phase phase);
            super.run_phase(phase);
            forever begin
                scoreboard_analysis_fifo.get(scoreboard_sequence_item);
                check_command(scoreboard_sequence_item);
            end
        endtask //run_phase()

        function void check_command(I2C_Master_sequence_item_class item);
            bit    pass;
            string expected;

            if (!item.rst_n) begin
                bus_owned_ref = 0;
                return;
            end

            if (item.cmd != CMD_START && !bus_owned_ref) begin
                pass     = (item.bus_bits == 0) && !item.bus_start && !item.bus_stop;
                expected = "no bus activity (command without a START)";
            end else begin
                case (item.cmd)
                    CMD_START: begin
                        pass     = item.bus_start && !item.bus_stop && (item.bus_bits == (bus_owned_ref ? 1 : 0));
                        expected = bus_owned_ref ? "repeated START after one SCL pulse" : "START with no SCL pulse";
                        bus_owned_ref = 1;
                    end
                    CMD_STOP: begin
                        pass     = item.bus_stop && !item.bus_start && (item.bus_bits == 1);
                        expected = "STOP after one SCL pulse";
                        bus_owned_ref = 0;
                    end
                    CMD_WRITE: begin
                        pass     = !item.bus_start && !item.bus_stop && (item.bus_bits == 9) &&
                                   (item.bus_data == item.wdata) && (item.bus_ack == item.ack_in);
                        expected = $sformatf("9 SCL pulses, %h on SDA, ack_in = 9th bit", item.wdata);
                    end
                    CMD_READ: begin
                        pass     = !item.bus_start && !item.bus_stop && (item.bus_bits == 9) &&
                                   (item.bus_data == item.rdata) && (item.bus_ack == item.ack_out);
                        expected = $sformatf("9 SCL pulses, rdata = SDA bits, 9th bit = ack_out (%0b)", item.ack_out);
                    end
                endcase
            end

            if (pass) begin
                correct_case++;
                `uvm_info("run_phase", $sformatf("correct: %s", item.convert2string()), UVM_HIGH)
            end else begin
                wrong_case++;
                `uvm_error("run_phase", $sformatf("expected %s, got %s", expected, item.convert2string()))
            end
        endfunction

        // Report phase
        function void report_phase(uvm_phase phase);
            super.report_phase(phase);
            `uvm_info("report_phase", $sformatf("correct case = %0d , wrong case = %0d", correct_case, wrong_case), UVM_MEDIUM)
        endfunction

    endclass //I2C_Master_scoreboard_class

endpackage //I2C_Master_scoreboard_pkg
