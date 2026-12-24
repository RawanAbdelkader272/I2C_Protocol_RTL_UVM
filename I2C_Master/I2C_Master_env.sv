////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Master_env
////////////////////////////////////////////////////////////////////////////////

package I2C_Master_env_pkg;

    // Import UVM and related packages
    import uvm_pkg::*;
    import I2C_Master_agent_pkg::*;
    import I2C_Master_scoreboard_pkg::*;
    import I2C_Master_coverage_collector_pkg::*;
    import I2C_Master_config_pkg::*;
    `include "uvm_macros.svh"

    // I2C_Master environment class extending uvm_env
    class I2C_Master_env_class extends uvm_env;

        // Factory registration
        `uvm_component_utils(I2C_Master_env_class)

        // Agent, scoreboard, coverage and config declarations
        I2C_Master_agent_class              env_agent;
        I2C_Master_scoreboard_class         env_scoreboard;
        I2C_Master_coverage_collector_class env_coverage_collector;
        I2C_Master_config_class             env_config_db;

        // Constructor
        function new(string name = "I2C_Master_env_class", uvm_component parent = null);
            super.new(name, parent);
        endfunction //new()

        // Build phase
        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            env_agent              = I2C_Master_agent_class::type_id::create("env_agent", this);
            env_scoreboard         = I2C_Master_scoreboard_class::type_id::create("env_scoreboard", this);
            env_coverage_collector = I2C_Master_coverage_collector_class::type_id::create("env_coverage_collector", this);
            env_config_db          = I2C_Master_config_class::type_id::create("env_config_db");

            if (!uvm_config_db#(virtual I2C_Master_interface)::get(this, "", "master_if", env_config_db.vif))
                `uvm_fatal("build_phase", "env cannot get the master interface")
            env_config_db.is_active = UVM_ACTIVE;
            env_config_db.is_top    = 0;            // block level: the driver plays the slave
            uvm_config_db#(I2C_Master_config_class)::set(this, "env_agent*", "master_cfg", env_config_db);
        endfunction //build_phase()

        // Connect phase
        function void connect_phase(uvm_phase phase);
            super.connect_phase(phase);
            env_agent.agent_analysis_port.connect(env_scoreboard.scoreboard_analysis_export);
            env_agent.agent_analysis_port.connect(env_coverage_collector.cov_export);
        endfunction //connect_phase()

    endclass //I2C_Master_env_class

endpackage //I2C_Master_env_pkg
