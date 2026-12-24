////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Master_interface
// Command port of I2C_Master plus the bus wires. scl/sda are the shared
// pulled-up bus (tri1 in the top); the driver can pull them low through
// tb_scl_oe/tb_sda_oe to act as the slave at block level.
////////////////////////////////////////////////////////////////////////////////

interface I2C_Master_interface (input bit clk, inout tri1 scl, inout tri1 sda);

    // command port of the DUT master
    logic       rst_n;
    logic       cmd_valid;
    logic       cmd_ready;
    logic [1:0] cmd;
    logic [7:0] wdata;
    logic       ack_out;
    logic [7:0] rdata;
    logic       ack_in;
    logic       done;

    // pin enables of the DUT master (1 = pulls the line low)
    logic       dut_scl_oe;
    logic       dut_sda_oe;

    // slave emulated by the driver at block level (1 = pulls the line low)
    logic       tb_scl_oe = 1'b0;
    logic       tb_sda_oe = 1'b0;

    assign scl = tb_scl_oe ? 1'b0 : 1'bz;
    assign sda = tb_sda_oe ? 1'b0 : 1'bz;

endinterface
