////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Slave_top
// Block-level top: the register slave and the FIFO slave on one pulled-up
// bus. The driver is the bus master.
////////////////////////////////////////////////////////////////////////////////

import uvm_pkg::*;
import I2C_shared_pkg::*;
import I2C_Slave_test_pkg::*;
`include "uvm_macros.svh"

module I2C_Slave_top ();

    bit  clk;
    tri1 scl, sda;          // open-drain bus with pull-ups

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    I2C_Slave_interface slave_if (clk, scl, sda);

    logic reg_scl_oe;       // the register slave never stretches; kept for the open-drain wiring

    I2C_Register_Slave #(.ADDR(REG_ADDR), .ID(REG_ID)) DUT_REG (
        .clk   (clk),
        .rst_n (slave_if.rst_n),
        .scl_i (scl),
        .sda_i (sda),
        .scl_oe(reg_scl_oe),
        .sda_oe(slave_if.reg_sda_oe)
    );

    I2C_FIFO_Slave #(.ADDR(FIFO_ADDR), .DEPTH(FIFO_DEPTH), .STRETCH(FIFO_STRETCH)) DUT_FIFO (
        .clk   (clk),
        .rst_n (slave_if.rst_n),
        .scl_i (scl),
        .sda_i (sda),
        .scl_oe(slave_if.fifo_scl_oe),
        .sda_oe(slave_if.fifo_sda_oe)
    );

    // open-drain outputs of the DUTs
    assign scl = (reg_scl_oe | slave_if.fifo_scl_oe) ? 1'b0 : 1'bz;
    assign sda = (slave_if.reg_sda_oe | slave_if.fifo_sda_oe) ? 1'b0 : 1'bz;

    // assertions
    bind I2C_Slave_Protocol_Engine I2C_Slave_SVA #(.ADDR(ADDR), .STRETCH(STRETCH)) slave_sva (
        .clk(clk), .rst_n(rst_n), .scl_rise(scl_rise), .scl_fall(scl_fall),
        .start_det(start_det), .stop_det(stop_det), .state(state), .bitcnt(bitcnt),
        .sh(sh), .ack_q(ack_q), .scl_oe(scl_oe), .sda_oe(sda_oe),
        .wr_valid(wr_valid), .rd_pop(rd_pop)
    );

    bind I2C_Register_Slave I2C_Register_SVA #(.ID(ID)) register_sva (
        .clk(clk), .rst_n(rst_n), .wr_valid(wr_valid), .wr_first(wr_first),
        .wr_data(wr_data), .rd_pop(rd_pop), .ptr(ptr), .rd_data(rd_data)
    );

    bind I2C_FIFO_Slave I2C_FIFO_SVA #(.DEPTH(DEPTH)) fifo_sva (
        .clk(clk), .rst_n(rst_n), .wr_valid(wr_valid), .wr_ack(wr_ack), .rd_pop(rd_pop),
        .rd_ok(rd_ok), .full(full), .empty(empty), .rd_data(rd_data), .count(count)
    );

    I2C_bus_SVA #(.Q(Q)) bus_sva (
        .clk(clk), .rst_n(slave_if.rst_n), .scl(scl), .sda(sda)
    );

    initial begin
        uvm_config_db#(virtual I2C_Slave_interface)::set(null, "*", "slave_if", slave_if);
        run_test("I2C_Slave_test_class");
    end

endmodule
