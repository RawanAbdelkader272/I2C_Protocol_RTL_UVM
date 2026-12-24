////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Slave_scoreboard
// Reference model of both slaves, fed with the transfers the monitor rebuilt
// from the bus. It predicts and checks:
//   - address ACK/NACK (register: always, FIFO read: only if not empty,
//     other addresses: never)
//   - ACK of every written byte (FIFO: NACK when full)
//   - every byte read (register array + pointer, FIFO queue, 0xFF past empty)
//   - clock stretching: exactly FIFO_STRETCH cycles per accepted FIFO byte
// After a NACKed address nobody drives SDA, so writes see NACK and reads 0xFF.
////////////////////////////////////////////////////////////////////////////////

package I2C_Slave_scoreboard_pkg;

    // Import UVM and related packages
    import uvm_pkg::*;
    import I2C_shared_pkg::*;
    import I2C_Slave_sequence_item_pkg::*;
    `include "uvm_macros.svh"

    // I2C_Slave scoreboard class extending uvm_scoreboard
    class I2C_Slave_scoreboard_class extends uvm_scoreboard;

        // Factory registration
        `uvm_component_utils(I2C_Slave_scoreboard_class)

        // Sequence item and analysis port declarations
        I2C_Slave_sequence_item_class scoreboard_sequence_item;
        uvm_analysis_export   #(I2C_Slave_sequence_item_class) scoreboard_analysis_export;
        uvm_tlm_analysis_fifo #(I2C_Slave_sequence_item_class) scoreboard_analysis_fifo;

        int correct_case = 0;
        int wrong_case   = 0;

        // reference model
        bit [7:0] reg_model [0:6];      // registers 0..6 (7 is the ID)
        bit [2:0] ptr_model;            // register pointer
        bit [7:0] fifo_model [$];       // FIFO contents, oldest first

        // Constructor
        function new(string name = "I2C_Slave_scoreboard_class", uvm_component parent = null);
            super.new(name, parent);
        endfunction //new()

        // Build phase
        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            scoreboard_analysis_export = new("scoreboard_analysis_export", this);
            scoreboard_analysis_fifo   = new("scoreboard_analysis_fifo", this);
            reset_model();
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
                if (!scoreboard_sequence_item.rst_n)
                    reset_model();
                else
                    check_transfer(scoreboard_sequence_item);
            end
        endtask //run_phase()

        function void reset_model();
            foreach (reg_model[i]) reg_model[i] = 8'h00;
            ptr_model = 3'd0;
            fifo_model.delete();
        endfunction

        function void check_result(bit ok, string what, I2C_Slave_sequence_item_class t);
            if (ok) begin
                correct_case++;
            end else begin
                wrong_case++;
                `uvm_error("run_phase", $sformatf("%s | transfer: %s", what, t.convert2string()))
            end
        endfunction

        function void check_transfer(I2C_Slave_sequence_item_class t);
            bit          exp_addr_ack;
            bit          exp_ack;
            bit [7:0]    exp_data;
            int unsigned accepted = 0;      // FIFO bytes accepted in this transfer

            `uvm_info("run_phase", $sformatf("transfer: %s", t.convert2string()), UVM_HIGH)

            // address phase
            if (t.addr == REG_ADDR)
                exp_addr_ack = 1'b1;
            else if (t.addr == FIFO_ADDR)
                exp_addr_ack = !t.rw || (fifo_model.size() != 0);
            else
                exp_addr_ack = 1'b0;
            check_result(t.addr_ack == exp_addr_ack,
                  $sformatf("address %h rw=%0b: ACK=%0b, expected %0b", t.addr, t.rw, t.addr_ack, exp_addr_ack), t);

            // data phase
            foreach (t.bytes[i]) begin
                if (!exp_addr_ack) begin
                    // no slave on the bus: SDA floats high
                    if (!t.rw) check_result(t.acks[i] == 1'b0, $sformatf("byte %0d after a NACKed address was ACKed", i), t);
                    else       check_result(t.bytes[i] == 8'hFF, $sformatf("byte %0d after a NACKed address is %h, expected FF", i, t.bytes[i]), t);
                end else if (t.addr == REG_ADDR) begin
                    if (!t.rw) begin
                        check_result(t.acks[i] == 1'b1, $sformatf("register slave NACKed byte %0d", i), t);
                        if (i == 0) begin
                            ptr_model = t.bytes[0][2:0];                    // pointer byte
                        end else begin
                            if (ptr_model != 3'd7) reg_model[ptr_model] = t.bytes[i];
                            ptr_model++;
                        end
                    end else begin
                        exp_data = (ptr_model == 3'd7) ? REG_ID : reg_model[ptr_model];
                        check_result(t.bytes[i] == exp_data,
                              $sformatf("register %0d read %h, expected %h", ptr_model, t.bytes[i], exp_data), t);
                        ptr_model++;
                    end
                end else begin                                              // FIFO slave
                    if (!t.rw) begin
                        exp_ack = (fifo_model.size() < FIFO_DEPTH);
                        check_result(t.acks[i] == exp_ack,
                              $sformatf("FIFO byte %0d ACK=%0b, expected %0b (level %0d)", i, t.acks[i], exp_ack, fifo_model.size()), t);
                        if (exp_ack) begin
                            fifo_model.push_back(t.bytes[i]);
                            accepted++;
                        end
                    end else begin
                        if (fifo_model.size() != 0) exp_data = fifo_model.pop_front();
                        else                        exp_data = 8'hFF;
                        check_result(t.bytes[i] == exp_data,
                              $sformatf("FIFO read %h, expected %h", t.bytes[i], exp_data), t);
                    end
                end
            end

            // clock stretching
            check_result(t.stretch_cycles == accepted * FIFO_STRETCH,
                  $sformatf("SCL stretched %0d cycles, expected %0d", t.stretch_cycles, accepted * FIFO_STRETCH), t);
        endfunction

        // Report phase
        function void report_phase(uvm_phase phase);
            super.report_phase(phase);
            `uvm_info("report_phase", $sformatf("correct case = %0d , wrong case = %0d", correct_case, wrong_case), UVM_MEDIUM)
        endfunction

    endclass //I2C_Slave_scoreboard_class

endpackage //I2C_Slave_scoreboard_pkg
