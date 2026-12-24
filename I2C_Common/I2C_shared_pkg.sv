////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_shared_pkg
// Master commands, bus addresses and test settings shared by the three benches
// (I2C_Master, I2C_Slave and I2C_Subsystem).
////////////////////////////////////////////////////////////////////////////////

package I2C_shared_pkg;

    // Master commands (same encoding as the cmd port of I2C_Master)
    typedef enum logic [1:0] {
        CMD_START = 2'b00,
        CMD_STOP  = 2'b01,
        CMD_WRITE = 2'b10,
        CMD_READ  = 2'b11
    } cmd_e;

    // Device an address belongs to
    typedef enum {DEV_REG, DEV_FIFO, DEV_NONE} device_e;

    // SCL timing: one SCL period is 4*Q clk cycles.
    // clk = 100 MHz, Q = 25  -> SCL = 1 MHz (short runs). Q = 250 gives 100 kHz.
    parameter int Q = 25;

    // Register slave: 8 registers, register 7 is a read-only ID
    parameter logic [6:0] REG_ADDR = 7'h48;
    parameter logic [7:0] REG_ID   = 8'hA5;

    // FIFO slave
    parameter logic [6:0] FIFO_ADDR    = 7'h3C;
    parameter int         FIFO_DEPTH   = 8;
    parameter int         FIFO_STRETCH = 100;   // clk cycles SCL is held low after each accepted byte

    // Longest time a driver waits for the DUT, in clk cycles. After that it
    // reports a fatal error, so a stuck bus ends the run with a clear message.
    parameter int WAIT_LIMIT = 200*Q;

    // Randomized transfers each test runs before its directed sequences
    parameter int MASTER_TRANSFERS    = 400;
    parameter int SLAVE_TRANSFERS     = 300;
    parameter int SUBSYSTEM_TRANSFERS = 300;

endpackage
