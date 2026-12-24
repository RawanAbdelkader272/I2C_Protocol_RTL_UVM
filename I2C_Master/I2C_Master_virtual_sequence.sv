////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Master_virtual_sequence
// Runs the directed sequences one after the other on the master sequencer.
////////////////////////////////////////////////////////////////////////////////

package I2C_Master_virtual_sequence_pkg;

    // Import UVM and related packages
    import uvm_pkg::*;
    import I2C_Master_sequence_item_pkg::*;
    import I2C_Master_sequencer_pkg::*;
    import I2C_Master_directed_write_sequence_pkg::*;
    import I2C_Master_directed_read_sequence_pkg::*;
    import I2C_Master_directed_stretch_sequence_pkg::*;
    import I2C_Master_directed_illegal_sequence_pkg::*;
    `include "uvm_macros.svh"

    // I2C_Master virtual sequence class extending uvm_sequence
    class I2C_Master_virtual_sequence_class extends uvm_sequence #(I2C_Master_sequence_item_class);

        // Factory registration
        `uvm_object_utils(I2C_Master_virtual_sequence_class)

        // Sequence and sequencer declarations
        I2C_Master_directed_write_sequence_class   directed_write_sequence;
        I2C_Master_directed_read_sequence_class    directed_read_sequence;
        I2C_Master_directed_stretch_sequence_class directed_stretch_sequence;
        I2C_Master_directed_illegal_sequence_class directed_illegal_sequence;
        I2C_Master_sequencer_class                 virtual_sequence_sequencer;

        // Constructor
        function new(string name = "I2C_Master_virtual_sequence_class");
            super.new(name);
        endfunction //new()

        // Body task
        task body();
            `uvm_info(get_type_name(), "virtual_seq: Inside Body", UVM_LOW)
            directed_write_sequence   = I2C_Master_directed_write_sequence_class::type_id::create("directed_write_sequence");
            directed_read_sequence    = I2C_Master_directed_read_sequence_class::type_id::create("directed_read_sequence");
            directed_stretch_sequence = I2C_Master_directed_stretch_sequence_class::type_id::create("directed_stretch_sequence");
            directed_illegal_sequence = I2C_Master_directed_illegal_sequence_class::type_id::create("directed_illegal_sequence");

            directed_write_sequence.start(virtual_sequence_sequencer);
            `uvm_info("run_phase", "finish directed write test", UVM_MEDIUM)
            directed_read_sequence.start(virtual_sequence_sequencer);
            `uvm_info("run_phase", "finish directed read test", UVM_MEDIUM)
            directed_stretch_sequence.start(virtual_sequence_sequencer);
            `uvm_info("run_phase", "finish directed stretch test", UVM_MEDIUM)
            directed_illegal_sequence.start(virtual_sequence_sequencer);
            `uvm_info("run_phase", "finish directed illegal test", UVM_MEDIUM)
        endtask

    endclass //I2C_Master_virtual_sequence_class

endpackage //I2C_Master_virtual_sequence_pkg
