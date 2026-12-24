////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Subsystem_virtual_sequence
// Directed system sequences on the master sequencer, plus the master's
// illegal-command sequence reused as is.
////////////////////////////////////////////////////////////////////////////////

package I2C_Subsystem_virtual_sequence_pkg;

    // Import UVM and related packages
    import uvm_pkg::*;
    import I2C_Master_sequence_item_pkg::*;
    import I2C_Master_sequencer_pkg::*;
    import I2C_Master_directed_illegal_sequence_pkg::*;
    import I2C_Subsystem_register_sequence_pkg::*;
    import I2C_Subsystem_fifo_sequence_pkg::*;
    `include "uvm_macros.svh"

    // I2C_Subsystem virtual sequence class extending uvm_sequence
    class I2C_Subsystem_virtual_sequence_class extends uvm_sequence #(I2C_Master_sequence_item_class);

        // Factory registration
        `uvm_object_utils(I2C_Subsystem_virtual_sequence_class)

        // Sequence and sequencer declarations
        I2C_Subsystem_register_sequence_class      register_sequence;
        I2C_Subsystem_fifo_sequence_class          fifo_sequence;
        I2C_Master_directed_illegal_sequence_class directed_illegal_sequence;
        I2C_Master_sequencer_class                 virtual_sequence_sequencer;

        // Constructor
        function new(string name = "I2C_Subsystem_virtual_sequence_class");
            super.new(name);
        endfunction //new()

        // Body task
        task body();
            `uvm_info(get_type_name(), "virtual_seq: Inside Body", UVM_LOW)
            register_sequence         = I2C_Subsystem_register_sequence_class::type_id::create("register_sequence");
            fifo_sequence             = I2C_Subsystem_fifo_sequence_class::type_id::create("fifo_sequence");
            directed_illegal_sequence = I2C_Master_directed_illegal_sequence_class::type_id::create("directed_illegal_sequence");

            register_sequence.start(virtual_sequence_sequencer);
            `uvm_info("run_phase", "finish system register test", UVM_MEDIUM)
            fifo_sequence.start(virtual_sequence_sequencer);
            `uvm_info("run_phase", "finish system FIFO test", UVM_MEDIUM)
            directed_illegal_sequence.start(virtual_sequence_sequencer);
            `uvm_info("run_phase", "finish system illegal test", UVM_MEDIUM)
        endtask

    endclass //I2C_Subsystem_virtual_sequence_class

endpackage //I2C_Subsystem_virtual_sequence_pkg
