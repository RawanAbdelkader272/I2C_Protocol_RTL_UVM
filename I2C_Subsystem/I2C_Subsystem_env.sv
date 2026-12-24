////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Subsystem_env
// Reuses both block environments' parts unchanged:
//   master agent (active)  -> master scoreboard: commands vs. the wires
//   slave agent  (passive) -> slave scoreboard : the wires vs. the slave model
// Together they check the whole path from a master command to the slave data.
////////////////////////////////////////////////////////////////////////////////

package I2C_Subsystem_env_pkg;

    // Import UVM and related packages
    import uvm_pkg::*;
    import I2C_Master_agent_pkg::*;
    import I2C_Master_scoreboard_pkg::*;
    import I2C_Master_coverage_collector_pkg::*;
    import I2C_Master_config_pkg::*;
    import I2C_Slave_agent_pkg::*;
    import I2C_Slave_scoreboard_pkg::*;
    import I2C_Slave_coverage_collector_pkg::*;
    import I2C_Slave_config_pkg::*;
    `include "uvm_macros.svh"

    // I2C_Subsystem environment class extending uvm_env
    class I2C_Subsystem_env_class extends uvm_env;

        // Factory registration
        `uvm_component_utils(I2C_Subsystem_env_class)

        // Agent, scoreboard, coverage and config declarations
        I2C_Master_agent_class              env_master_agent;
        I2C_Slave_agent_class               env_slave_agent;
        I2C_Master_scoreboard_class         env_master_scoreboard;
        I2C_Slave_scoreboard_class          env_slave_scoreboard;
        I2C_Master_coverage_collector_class env_master_coverage_collector;
        I2C_Slave_coverage_collector_class  env_slave_coverage_collector;
        I2C_Master_config_class             env_master_config_db;
        I2C_Slave_config_class              env_slave_config_db;

        // Constructor
        function new(string name = "I2C_Subsystem_env_class", uvm_component parent = null);
            super.new(name, parent);
        endfunction //new()

        // Build phase
        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            env_master_agent              = I2C_Master_agent_class::type_id::create("env_master_agent", this);
            env_slave_agent               = I2C_Slave_agent_class::type_id::create("env_slave_agent", this);
            env_master_scoreboard         = I2C_Master_scoreboard_class::type_id::create("env_master_scoreboard", this);
            env_slave_scoreboard          = I2C_Slave_scoreboard_class::type_id::create("env_slave_scoreboard", this);
            env_master_coverage_collector = I2C_Master_coverage_collector_class::type_id::create("env_master_coverage_collector", this);
            env_slave_coverage_collector  = I2C_Slave_coverage_collector_class::type_id::create("env_slave_coverage_collector", this);
            env_master_config_db          = I2C_Master_config_class::type_id::create("env_master_config_db");
            env_slave_config_db           = I2C_Slave_config_class::type_id::create("env_slave_config_db");

            // master agent: drives the DUT master, real slaves answer
            if (!uvm_config_db#(virtual I2C_Master_interface)::get(this, "", "master_if", env_master_config_db.vif))
                `uvm_fatal("build_phase", "env cannot get the master interface")
            env_master_config_db.is_active = UVM_ACTIVE;
            env_master_config_db.is_top    = 1;
            uvm_config_db#(I2C_Master_config_class)::set(this, "env_master_agent*", "master_cfg", env_master_config_db);

            // slave agent: only watches the bus
            if (!uvm_config_db#(virtual I2C_Slave_interface)::get(this, "", "slave_if", env_slave_config_db.vif))
                `uvm_fatal("build_phase", "env cannot get the slave interface")
            env_slave_config_db.is_active = UVM_PASSIVE;
            env_slave_config_db.is_top    = 1;
            uvm_config_db#(I2C_Slave_config_class)::set(this, "env_slave_agent*", "slave_cfg", env_slave_config_db);
        endfunction //build_phase()

        // Connect phase
        function void connect_phase(uvm_phase phase);
            super.connect_phase(phase);
            env_master_agent.agent_analysis_port.connect(env_master_scoreboard.scoreboard_analysis_export);
            env_master_agent.agent_analysis_port.connect(env_master_coverage_collector.cov_export);
            env_slave_agent.agent_analysis_port.connect(env_slave_scoreboard.scoreboard_analysis_export);
            env_slave_agent.agent_analysis_port.connect(env_slave_coverage_collector.cov_export);
        endfunction //connect_phase()

    endclass //I2C_Subsystem_env_class

endpackage //I2C_Subsystem_env_pkg
