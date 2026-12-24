////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Master_agent
////////////////////////////////////////////////////////////////////////////////

package I2C_Master_agent_pkg;

    // Import UVM and related packages
    import uvm_pkg::*;
    import I2C_Master_sequencer_pkg::*;
    import I2C_Master_monitor_pkg::*;
    import I2C_Master_driver_pkg::*;
    import I2C_Master_sequence_item_pkg::*;
    import I2C_Master_config_pkg::*;
    `include "uvm_macros.svh"

    // I2C_Master agent class extending uvm_agent
    class I2C_Master_agent_class extends uvm_agent;

        // Factory registration
        `uvm_component_utils(I2C_Master_agent_class)

        // Component declarations
        I2C_Master_driver_class    agent_driver;
        I2C_Master_monitor_class   agent_monitor;
        I2C_Master_sequencer_class agent_sequencer;
        I2C_Master_config_class    agent_config_db;

        // Analysis port declaration
        uvm_analysis_port #(I2C_Master_sequence_item_class) agent_analysis_port;

        // Constructor
        function new(string name = "I2C_Master_agent_class", uvm_component parent = null);
            super.new(name, parent);
        endfunction //new()

        // Build phase: create components
        function void build_phase(uvm_phase phase);
            super.build_phase(phase);

            if (!uvm_config_db#(I2C_Master_config_class)::get(this, "", "master_cfg", agent_config_db))
                `uvm_fatal("build_phase", "agent cannot get the master config object")

            if (agent_config_db.is_active == UVM_ACTIVE) begin
                agent_driver    = I2C_Master_driver_class::type_id::create("agent_driver", this);
                agent_sequencer = I2C_Master_sequencer_class::type_id::create("agent_sequencer", this);
            end

            agent_monitor       = I2C_Master_monitor_class::type_id::create("agent_monitor", this);
            agent_analysis_port = new("agent_analysis_port", this);
        endfunction //build_phase()

        // Connect phase: connect TLM ports and interfaces
        function void connect_phase(uvm_phase phase);
            super.connect_phase(phase);

            if (agent_config_db.is_active == UVM_ACTIVE) begin
                agent_driver.seq_item_port.connect(agent_sequencer.seq_item_export);
                agent_driver.driver_interface = agent_config_db.vif;
            end

            agent_monitor.monitor_interface = agent_config_db.vif;
            agent_monitor.monitor_analysis_port.connect(agent_analysis_port);
        endfunction //connect_phase()

    endclass //I2C_Master_agent_class

endpackage //I2C_Master_agent_pkg
