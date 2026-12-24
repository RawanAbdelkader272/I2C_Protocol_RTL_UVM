////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Slave_interface
// Bus wires and reset of the two slaves. At block level the driver is the
// master and pulls the lines low through tb_scl_oe/tb_sda_oe.
////////////////////////////////////////////////////////////////////////////////

interface I2C_Slave_interface (input bit clk, inout tri1 scl, inout tri1 sda);

    logic rst_n;

    // pin enables of the DUT slaves (1 = pulls the line low)
    logic reg_sda_oe;
    logic fifo_scl_oe;
    logic fifo_sda_oe;

    // master played by the driver at block level (1 = pulls the line low)
    logic tb_scl_oe = 1'b0;
    logic tb_sda_oe = 1'b0;

    assign scl = tb_scl_oe ? 1'b0 : 1'bz;
    assign sda = tb_sda_oe ? 1'b0 : 1'bz;

endinterface
