////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Subsystem
// The master, the register slave and the FIFO slave on one open-drain bus.
// Any device can pull SCL or SDA low; the pull-ups are outside (board / top).
////////////////////////////////////////////////////////////////////////////////

module I2C_Subsystem #(
    parameter int         Q            = 25,
    parameter logic [6:0] REG_ADDR     = 7'h48,
    parameter logic [7:0] REG_ID       = 8'hA5,
    parameter logic [6:0] FIFO_ADDR    = 7'h3C,
    parameter int         FIFO_DEPTH   = 8,
    parameter int         FIFO_STRETCH = 100
) (
    input  logic       clk,
    input  logic       rst_n,
    // master command port
    input  logic       cmd_valid,
    output logic       cmd_ready,
    input  logic [1:0] cmd,
    input  logic [7:0] wdata,
    input  logic       ack_out,
    output logic [7:0] rdata,
    output logic       ack_in,
    output logic       done,
    // I2C bus
    inout  wire        scl,
    inout  wire        sda
);

    logic m_scl_oe, m_sda_oe;       // master
    logic r_scl_oe, r_sda_oe;       // register slave
    logic f_scl_oe, f_sda_oe;       // FIFO slave

    I2C_Master #(.Q(Q)) u_master (
        .clk      (clk),
        .rst_n    (rst_n),
        .cmd_valid(cmd_valid),
        .cmd_ready(cmd_ready),
        .cmd      (cmd),
        .wdata    (wdata),
        .ack_out  (ack_out),
        .rdata    (rdata),
        .ack_in   (ack_in),
        .done     (done),
        .scl_i    (scl),
        .sda_i    (sda),
        .scl_oe   (m_scl_oe),
        .sda_oe   (m_sda_oe)
    );

    I2C_Register_Slave #(.ADDR(REG_ADDR), .ID(REG_ID)) u_reg (
        .clk   (clk),
        .rst_n (rst_n),
        .scl_i (scl),
        .sda_i (sda),
        .scl_oe(r_scl_oe),
        .sda_oe(r_sda_oe)
    );

    I2C_FIFO_Slave #(.ADDR(FIFO_ADDR), .DEPTH(FIFO_DEPTH), .STRETCH(FIFO_STRETCH)) u_fifo (
        .clk   (clk),
        .rst_n (rst_n),
        .scl_i (scl),
        .sda_i (sda),
        .scl_oe(f_scl_oe),
        .sda_oe(f_sda_oe)
    );

    // open drain: a line is low if any device pulls it, else released
    assign scl = (m_scl_oe | r_scl_oe | f_scl_oe) ? 1'b0 : 1'bz;
    assign sda = (m_sda_oe | r_sda_oe | f_sda_oe) ? 1'b0 : 1'bz;

endmodule
