////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Subsystem_top
// Subsystem-level top: I2C_Subsystem (master + both slaves) on a pulled-up bus.
// Both block interfaces sit on the same wires; their internal signals come
// from the DUT hierarchy so the reused monitors work unchanged.
////////////////////////////////////////////////////////////////////////////////

import uvm_pkg::*;
import I2C_shared_pkg::*;
import I2C_Subsystem_test_pkg::*;
`include "uvm_macros.svh"

module I2C_Subsystem_top ();

    bit  clk;
    tri1 scl, sda;          // open-drain bus with pull-ups

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    I2C_Master_interface master_if (clk, scl, sda);
    I2C_Slave_interface  slave_if  (clk, scl, sda);

    I2C_Subsystem #(
        .Q           (Q),
        .REG_ADDR    (REG_ADDR),
        .REG_ID      (REG_ID),
        .FIFO_ADDR   (FIFO_ADDR),
        .FIFO_DEPTH  (FIFO_DEPTH),
        .FIFO_STRETCH(FIFO_STRETCH)
    ) DUT (
        .clk      (clk),
        .rst_n    (master_if.rst_n),
        .cmd_valid(master_if.cmd_valid),
        .cmd_ready(master_if.cmd_ready),
        .cmd      (master_if.cmd),
        .wdata    (master_if.wdata),
        .ack_out  (master_if.ack_out),
        .rdata    (master_if.rdata),
        .ack_in   (master_if.ack_in),
        .done     (master_if.done),
        .scl      (scl),
        .sda      (sda)
    );

    // internal signals the reused monitors need
    assign master_if.dut_scl_oe = DUT.u_master.scl_oe;
    assign master_if.dut_sda_oe = DUT.u_master.sda_oe;
    assign slave_if.rst_n       = master_if.rst_n;
    assign slave_if.reg_sda_oe  = DUT.u_reg.sda_oe;
    assign slave_if.fifo_scl_oe = DUT.u_fifo.scl_oe;
    assign slave_if.fifo_sda_oe = DUT.u_fifo.sda_oe;

    // assertions
    bind I2C_Master I2C_Master_SVA #(.Q(Q)) master_sva (
        .clk(clk), .rst_n(rst_n), .cmd_valid(cmd_valid), .cmd_ready(cmd_ready), .cmd(cmd),
        .done(done), .ack_in(ack_in), .scl_oe(scl_oe), .sda_oe(sda_oe), .scl_s(scl_s),
        .busy(busy), .bus_owned(bus_owned), .cur_cmd(cur_cmd), .quarter(quarter),
        .cnt(cnt), .bitn(bitn)
    );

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
        .clk(clk), .rst_n(master_if.rst_n), .scl(scl), .sda(sda)
    );

    initial begin
        uvm_config_db#(virtual I2C_Master_interface)::set(null, "*", "master_if", master_if);
        uvm_config_db#(virtual I2C_Slave_interface)::set(null, "*", "slave_if", slave_if);
        run_test("I2C_Subsystem_test_class");
    end

endmodule
