////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Master_SVA
// White-box assertions of I2C_Master. Bound in the tops with
// "bind I2C_Master I2C_Master_SVA ...", so the ports see the master's internals.
////////////////////////////////////////////////////////////////////////////////

module I2C_Master_SVA #(
    parameter int Q = 25
) (
    input logic                  clk,
    input logic                  rst_n,
    input logic                  cmd_valid,
    input logic                  cmd_ready,
    input logic [1:0]            cmd,
    input logic                  done,
    input logic                  ack_in,
    input logic                  scl_oe,
    input logic                  sda_oe,
    input logic                  scl_s,
    input logic                  busy,
    input logic                  bus_owned,
    input logic [1:0]            cur_cmd,
    input logic [1:0]            quarter,
    input logic [$clog2(Q)-1:0]  cnt,
    input logic [3:0]            bitn
);

    localparam logic [1:0] START = 2'b00;
    localparam logic [1:0] STOP  = 2'b01;
    localparam logic [1:0] WRITE = 2'b10;
    localparam logic [1:0] READ  = 2'b11;

    wire taken = cmd_valid && cmd_ready;

    // M1: done is a one-cycle pulse (a command taken in the same cycle may end at once)
    a_done_pulse: assert property (@(posedge clk) disable iff (!rst_n)
        done && !taken |=> !done)
        else $error("M1: done is high for more than one cycle");

    // M2: STOP/WRITE/READ without a START is dropped: done next cycle, bus untouched
    a_dropped_cmd: assert property (@(posedge clk) disable iff (!rst_n)
        taken && cmd != START && !bus_owned |=> done && !busy && !scl_oe && !sda_oe)
        else $error("M2: a command without a START was not dropped");

    // M3: an idle master that does not own the bus releases both lines
    a_idle_released: assert property (@(posedge clk) disable iff (!rst_n)
        !busy && !bus_owned |-> !scl_oe && !sda_oe)
        else $error("M3: idle master is pulling SCL or SDA low");

    // M4: SCL is pulled low only while the master owns the bus
    a_scl_owner: assert property (@(posedge clk) disable iff (!rst_n)
        scl_oe |-> bus_owned)
        else $error("M4: SCL pulled low without owning the bus");

    // M5: inside a byte, SDA moves only while the master holds SCL low
    a_sda_change_scl_low: assert property (@(posedge clk) disable iff (!rst_n)
        $changed(sda_oe) && (cur_cmd == WRITE || cur_cmd == READ) |-> scl_oe && $past(scl_oe))
        else $error("M5: SDA changed while SCL was released in a WRITE/READ");

    // M6: clock stretching - while SCL is held low in quarter 2, the master waits
    a_stretch_wait: assert property (@(posedge clk) disable iff (!rst_n)
        busy && quarter == 2'd2 && !scl_s |=> quarter == 2'd2 && $stable(cnt))
        else $error("M6: master did not wait for a stretched SCL");

    // M7: the bit counter stays in 0..8
    a_bitn_range: assert property (@(posedge clk) disable iff (!rst_n)
        bitn <= 4'd8)
        else $error("M7: bit counter out of range");

    // M8: a WRITE/READ lasts at least 9 bit-times (36*Q cycles)
    a_byte_length: assert property (@(posedge clk) disable iff (!rst_n)
        taken && (cmd == WRITE || cmd == READ) && bus_owned |=> !done [*(36*Q - 1)])
        else $error("M8: byte command ended too early");

    // covers
    c_repeated_start: cover property (@(posedge clk) disable iff (!rst_n)
        taken && cmd == START && bus_owned);
    c_dropped_cmd:    cover property (@(posedge clk) disable iff (!rst_n)
        taken && cmd != START && !bus_owned);
    c_stretch:        cover property (@(posedge clk) disable iff (!rst_n)
        (busy && quarter == 2'd2 && !scl_s) [*10]);
    c_reset_in_transfer: cover property (@(negedge rst_n) bus_owned);
    c_nack_received:  cover property (@(posedge clk) disable iff (!rst_n)
        done && $past(busy) && cur_cmd == WRITE && ack_in);

endmodule
