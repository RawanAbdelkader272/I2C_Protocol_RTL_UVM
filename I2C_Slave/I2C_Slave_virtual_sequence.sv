////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Slave_virtual_sequence
// Runs the directed sequences one after the other on the slave sequencer.
////////////////////////////////////////////////////////////////////////////////

package I2C_Slave_virtual_sequence_pkg;

    // Import UVM and related packages
    import uvm_pkg::*;
    import I2C_Slave_sequence_item_pkg::*;
    import I2C_Slave_sequencer_pkg::*;
    import I2C_Slave_directed_register_sequence_pkg::*;
    import I2C_Slave_directed_fifo_sequence_pkg::*;
    import I2C_Slave_directed_scan_sequence_pkg::*;
    `include "uvm_macros.svh"

    // I2C_Slave virtual sequence class extending uvm_sequence
    class I2C_Slave_virtual_sequence_class extends uvm_sequence #(I2C_Slave_sequence_item_class);

        // Factory registration
        `uvm_object_utils(I2C_Slave_virtual_sequence_class)

        // Sequence and sequencer declarations
        I2C_Slave_directed_register_sequence_class directed_register_sequence;
        I2C_Slave_directed_fifo_sequence_class     directed_fifo_sequence;
        I2C_Slave_directed_scan_sequence_class     directed_scan_sequence;
        I2C_Slave_sequencer_class                  virtual_sequence_sequencer;

        // Constructor
        function new(string name = "I2C_Slave_virtual_sequence_class");
            super.new(name);
        endfunction //new()

        // Body task
        task body();
            `uvm_info(get_type_name(), "virtual_seq: Inside Body", UVM_LOW)
            directed_register_sequence = I2C_Slave_directed_register_sequence_class::type_id::create("directed_register_sequence");
            directed_fifo_sequence     = I2C_Slave_directed_fifo_sequence_class::type_id::create("directed_fifo_sequence");
            directed_scan_sequence     = I2C_Slave_directed_scan_sequence_class::type_id::create("directed_scan_sequence");

            directed_register_sequence.start(virtual_sequence_sequencer);
            `uvm_info("run_phase", "finish directed register test", UVM_MEDIUM)
            directed_fifo_sequence.start(virtual_sequence_sequencer);
            `uvm_info("run_phase", "finish directed FIFO test", UVM_MEDIUM)
            directed_scan_sequence.start(virtual_sequence_sequencer);
            `uvm_info("run_phase", "finish directed bus scan test", UVM_MEDIUM)
        endtask

    endclass //I2C_Slave_virtual_sequence_class

endpackage //I2C_Slave_virtual_sequence_pkg
