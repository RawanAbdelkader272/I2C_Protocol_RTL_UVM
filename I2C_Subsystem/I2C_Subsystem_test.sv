////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Subsystem_test
// Reset, SUBSYSTEM_TRANSFERS random transfers, then the directed sequences.
////////////////////////////////////////////////////////////////////////////////

package I2C_Subsystem_test_pkg;

    // Import UVM and related packages
    import uvm_pkg::*;
    import I2C_shared_pkg::*;
    import I2C_Subsystem_env_pkg::*;
    import I2C_Master_reset_sequence_pkg::*;
    import I2C_Subsystem_randomized_sequence_pkg::*;
    import I2C_Subsystem_virtual_sequence_pkg::*;
    `include "uvm_macros.svh"

    // I2C_Subsystem test class extending uvm_test
    class I2C_Subsystem_test_class extends uvm_test;

        // Factory registration
        `uvm_component_utils(I2C_Subsystem_test_class)

        // Environment and sequence declarations
        I2C_Subsystem_env_class                 test_env;
        I2C_Master_reset_sequence_class         test_reset_sequence;
        I2C_Subsystem_randomized_sequence_class test_randomized_sequence;
        I2C_Subsystem_virtual_sequence_class    virtual_sequence;

        // Constructor
        function new(string name = "I2C_Subsystem_test_class", uvm_component parent = null);
            super.new(name, parent);
        endfunction //new()

        // Build phase
        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            test_env                 = I2C_Subsystem_env_class::type_id::create("test_env", this);
            test_reset_sequence      = I2C_Master_reset_sequence_class::type_id::create("test_reset_sequence");
            test_randomized_sequence = I2C_Subsystem_randomized_sequence_class::type_id::create("test_randomized_sequence");
            virtual_sequence         = I2C_Subsystem_virtual_sequence_class::type_id::create("virtual_sequence");
            uvm_top.set_timeout(500ms);
        endfunction //build_phase()

        // Run phase
        task run_phase(uvm_phase phase);
            super.run_phase(phase);
            virtual_sequence.virtual_sequence_sequencer = test_env.env_master_agent.agent_sequencer;
            phase.raise_objection(this);
            test_reset_sequence.start(test_env.env_master_agent.agent_sequencer);
            repeat (SUBSYSTEM_TRANSFERS) begin
                if (!test_randomized_sequence.randomize())
                    `uvm_error("run_phase", "randomization of the transfer failed")
                test_randomized_sequence.start(test_env.env_master_agent.agent_sequencer);
            end
            `uvm_info("run_phase", "finish randomized test", UVM_MEDIUM)
            virtual_sequence.start(null);
            `uvm_info("run_phase", "finish directed test", UVM_MEDIUM)
            #1000;
            phase.drop_objection(this);
        endtask //run_phase()

    endclass //I2C_Subsystem_test_class

endpackage //I2C_Subsystem_test_pkg
