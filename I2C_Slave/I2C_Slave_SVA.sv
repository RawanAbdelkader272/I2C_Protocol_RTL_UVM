////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Slave_SVA
// White-box assertions of the slaves, bound in the tops:
//   I2C_Slave_SVA    -> I2C_Slave_Protocol_Engine (both slaves)
//   I2C_Register_SVA -> I2C_Register_Slave
//   I2C_FIFO_SVA     -> I2C_FIFO_Slave
////////////////////////////////////////////////////////////////////////////////

module I2C_Slave_SVA #(
    parameter logic [6:0] ADDR    = 7'h48,
    parameter int         STRETCH = 0
) (
    input logic       clk,
    input logic       rst_n,
    input logic       scl_rise,
    input logic       scl_fall,
    input logic       start_det,
    input logic       stop_det,
    input logic [1:0] state,
    input logic [3:0] bitcnt,
    input logic [7:0] sh,
    input logic       ack_q,
    input logic       scl_oe,
    input logic       sda_oe,
    input logic       wr_valid,
    input logic       rd_pop
);

    // same encoding as state_e in I2C_Slave_Protocol_Engine
    localparam logic [1:0] IDLE    = 2'd0;
    localparam logic [1:0] ADDRESS = 2'd1;
    localparam logic [1:0] WRITE   = 2'd2;
    localparam logic [1:0] READ    = 2'd3;

    // S1: a START or repeated START always begins a new address byte
    a_start_to_address: assert property (@(posedge clk) disable iff (!rst_n)
        start_det |=> state == ADDRESS && bitcnt == 4'd0 && !sda_oe)
        else $error("S1: START did not restart the address phase");

    // S2: a STOP always sends the slave back to IDLE
    a_stop_to_idle: assert property (@(posedge clk) disable iff (!rst_n)
        stop_det |=> state == IDLE)
        else $error("S2: STOP did not send the slave to IDLE");

    // S3: an address that is not ours: back to IDLE, no ACK
    a_other_address: assert property (@(posedge clk) disable iff (!rst_n)
        state == ADDRESS && scl_rise && bitcnt == 4'd7 && sh[6:0] != ADDR && !start_det && !stop_det
        |=> state == IDLE && !sda_oe)
        else $error("S3: slave answered an address that is not its own");

    // S4: an idle slave never pulls SDA
    a_idle_released: assert property (@(posedge clk) disable iff (!rst_n)
        state == IDLE |-> !sda_oe)
        else $error("S4: idle slave is pulling SDA low");

    // S5: the slave moves SDA only after SCL falls (or lets go at START/STOP)
    a_sda_on_fall: assert property (@(posedge clk) disable iff (!rst_n)
        $changed(sda_oe) |-> $past(scl_fall || start_det || stop_det))
        else $error("S5: slave changed SDA while SCL was high");

    generate
        if (STRETCH > 0) begin : g_stretch
            // S6: SCL is stretched only right after an accepted written byte
            a_stretch_cause: assert property (@(posedge clk) disable iff (!rst_n)
                $rose(scl_oe) |-> $past(state == WRITE && ack_q && bitcnt == 4'd9 && scl_fall))
                else $error("S6: SCL stretched at the wrong time");

            // S7: SCL is stretched for exactly STRETCH cycles
            a_stretch_length: assert property (@(posedge clk) disable iff (!rst_n)
                $rose(scl_oe) |-> scl_oe [*STRETCH] ##1 !scl_oe)
                else $error("S7: SCL stretch length is not STRETCH cycles");

            c_stretch: cover property (@(posedge clk) disable iff (!rst_n)
                $rose(scl_oe));
        end else begin : g_no_stretch
            // S6: a slave without stretching never pulls SCL low
            a_scl_released: assert property (@(posedge clk) disable iff (!rst_n)
                !scl_oe)
                else $error("S6: SCL pulled low by a slave that does not stretch");
        end
    endgenerate

    // S8: the bit counter stays in 0..9
    a_bitcnt_range: assert property (@(posedge clk) disable iff (!rst_n)
        bitcnt <= 4'd9)
        else $error("S8: bit counter out of range");

    // S9: back end strobes are one-cycle pulses
    a_wr_valid_pulse: assert property (@(posedge clk) disable iff (!rst_n)
        wr_valid |=> !wr_valid)
        else $error("S9: wr_valid high for more than one cycle");
    a_rd_pop_pulse: assert property (@(posedge clk) disable iff (!rst_n)
        rd_pop |=> !rd_pop)
        else $error("S9: rd_pop high for more than one cycle");

    // covers
    c_address_ack:    cover property (@(posedge clk) disable iff (!rst_n)
        state == ADDRESS && scl_fall && bitcnt == 4'd8 && ack_q);
    c_repeated_start: cover property (@(posedge clk) disable iff (!rst_n)
        start_det && state != IDLE);
    c_reset_in_transfer: cover property (@(negedge rst_n) state != IDLE);
    c_read_end_nack:  cover property (@(posedge clk) disable iff (!rst_n)
        state == READ && scl_fall && bitcnt == 4'd9 && !ack_q);

endmodule


module I2C_Register_SVA #(
    parameter logic [7:0] ID = 8'hA5
) (
    input logic       clk,
    input logic       rst_n,
    input logic       wr_valid,
    input logic       wr_first,
    input logic [7:0] wr_data,
    input logic       rd_pop,
    input logic [2:0] ptr,
    input logic [7:0] rd_data
);

    // R1: register 7 always reads the ID
    a_id_value: assert property (@(posedge clk) disable iff (!rst_n)
        ptr == 3'd7 |-> rd_data == ID)
        else $error("R1: register 7 does not read the ID");

    // R2: the first byte of a write transfer loads the pointer
    a_pointer_load: assert property (@(posedge clk) disable iff (!rst_n)
        wr_valid && wr_first |=> ptr == $past(wr_data[2:0]))
        else $error("R2: pointer byte not loaded");

    // R3: every data byte written or read moves the pointer by one (7 wraps to 0)
    a_pointer_increment: assert property (@(posedge clk) disable iff (!rst_n)
        (wr_valid && !wr_first) || rd_pop |=> ptr == $past(ptr) + 3'd1)
        else $error("R3: pointer did not auto-increment");

    // covers
    c_pointer_wrap: cover property (@(posedge clk) disable iff (!rst_n)
        ptr == 3'd7 && ((wr_valid && !wr_first) || rd_pop));
    c_id_write:     cover property (@(posedge clk) disable iff (!rst_n)
        ptr == 3'd7 && wr_valid && !wr_first);

endmodule


module I2C_FIFO_SVA #(
    parameter int DEPTH = 8
) (
    input logic                     clk,
    input logic                     rst_n,
    input logic                     wr_valid,
    input logic                     wr_ack,
    input logic                     rd_pop,
    input logic                     rd_ok,
    input logic                     full,
    input logic                     empty,
    input logic [7:0]               rd_data,
    input logic [$clog2(DEPTH):0]   count
);

    // F1: the fill level never goes above DEPTH
    a_count_range: assert property (@(posedge clk) disable iff (!rst_n)
        count <= DEPTH)
        else $error("F1: FIFO count above DEPTH");

    // F2: a full FIFO NACKs, and a write while full changes nothing (no overflow)
    a_full_nack: assert property (@(posedge clk) disable iff (!rst_n)
        full |-> !wr_ack)
        else $error("F2: full FIFO accepted a byte");
    a_no_overflow: assert property (@(posedge clk) disable iff (!rst_n)
        wr_valid && full |=> $stable(count))
        else $error("F2: write while full changed the count");

    // F3: an empty FIFO NACKs a read address, gives 0xFF, and a pop changes nothing (no underflow)
    a_empty_read: assert property (@(posedge clk) disable iff (!rst_n)
        empty |-> !rd_ok && rd_data == 8'hFF)
        else $error("F3: empty FIFO does not NACK / return 0xFF");
    a_no_underflow: assert property (@(posedge clk) disable iff (!rst_n)
        rd_pop && empty |=> $stable(count))
        else $error("F3: pop while empty changed the count");

    // F4: accepted writes and real pops move the count by one
    a_push_count: assert property (@(posedge clk) disable iff (!rst_n)
        wr_valid && !full |=> count == $past(count) + 1)
        else $error("F4: push did not increment the count");
    a_pop_count: assert property (@(posedge clk) disable iff (!rst_n)
        rd_pop && !empty |=> count == $past(count) - 1)
        else $error("F4: pop did not decrement the count");

    // covers
    c_full:           cover property (@(posedge clk) disable iff (!rst_n) $rose(full));
    c_write_when_full: cover property (@(posedge clk) disable iff (!rst_n) wr_valid && full);
    c_pop_when_empty: cover property (@(posedge clk) disable iff (!rst_n) rd_pop && empty);
    c_full_to_empty:  cover property (@(posedge clk) disable iff (!rst_n) full ##[1:$] empty);

endmodule
