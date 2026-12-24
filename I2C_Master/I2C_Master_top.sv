////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Master_top
// Block-level top: the DUT master on a pulled-up bus. The driver plays the
// slave through the interface.
////////////////////////////////////////////////////////////////////////////////

import uvm_pkg::*;
import I2C_shared_pkg::*;
import I2C_Master_test_pkg::*;
`include "uvm_macros.svh"

module I2C_Master_top ();

    bit  clk;
    tri1 scl, sda;          // open-drain bus with pull-ups

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    I2C_Master_interface master_if (clk, scl, sda);

    I2C_Master #(.Q(Q)) DUT (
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
        .scl_i    (scl),
        .sda_i    (sda),
        .scl_oe   (master_if.dut_scl_oe),
        .sda_oe   (master_if.dut_sda_oe)
    );

    // open-drain outputs of the DUT
    assign scl = master_if.dut_scl_oe ? 1'b0 : 1'bz;
    assign sda = master_if.dut_sda_oe ? 1'b0 : 1'bz;

    // assertions
    bind I2C_Master I2C_Master_SVA #(.Q(Q)) master_sva (
        .clk(clk), .rst_n(rst_n), .cmd_valid(cmd_valid), .cmd_ready(cmd_ready), .cmd(cmd),
        .done(done), .ack_in(ack_in), .scl_oe(scl_oe), .sda_oe(sda_oe), .scl_s(scl_s),
        .busy(busy), .bus_owned(bus_owned), .cur_cmd(cur_cmd), .quarter(quarter),
        .cnt(cnt), .bitn(bitn)
    );

    I2C_bus_SVA #(.Q(Q)) bus_sva (
        .clk(clk), .rst_n(master_if.rst_n), .scl(scl), .sda(sda)
    );

    initial begin
        uvm_config_db#(virtual I2C_Master_interface)::set(null, "*", "master_if", master_if);
        run_test("I2C_Master_test_class");
    end

endmodule
