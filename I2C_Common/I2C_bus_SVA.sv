////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_bus_SVA
// Protocol checker on the SCL/SDA wires. It looks only at the bus, so the same
// module is placed in all three tops. Timing is in clk cycles; Q is a quarter
// of an SCL period.
////////////////////////////////////////////////////////////////////////////////

module I2C_bus_SVA #(
    parameter int Q = 25
) (
    input logic clk,
    input logic rst_n,
    input logic scl,
    input logic sda
);

    //---------------------------- helper logic -------------------------------//
    logic       scl_q, sda_q;   // bus values at the previous clk edge
    logic       bus_busy;       // between a START and a STOP
    logic [3:0] bitcnt;         // SCL rising edges in the current byte, 1..9

    wire start_cond = scl && scl_q &&  sda_q && !sda;   // SDA falls while SCL is high
    wire stop_cond  = scl && scl_q && !sda_q &&  sda;   // SDA rises while SCL is high
    wire scl_rise   = scl && !scl_q;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            scl_q    <= 1'b1;
            sda_q    <= 1'b1;
            bus_busy <= 1'b0;
            bitcnt   <= 4'd0;
        end else begin
            scl_q <= scl;
            sda_q <= sda;
            if (start_cond) begin
                bus_busy <= 1'b1;
                bitcnt   <= 4'd0;
            end else if (stop_cond) begin
                bus_busy <= 1'b0;
                bitcnt   <= 4'd0;
            end else if (scl_rise) begin
                bitcnt <= (bitcnt == 4'd9) ? 4'd1 : bitcnt + 1'b1;
            end
        end
    end

    //------------------------------ assertions -------------------------------//

    // B1: SDA does not change while SCL is high, except for a START or a STOP.
    //     A START/STOP can only take the first bit slot of a byte, or a free bus.
    property p_sda_stable;
        @(posedge clk) disable iff (!rst_n)
        (scl && scl_q && (sda != sda_q)) |-> (!bus_busy || bitcnt == 4'd1);
    endproperty
    a_sda_stable: assert property (p_sda_stable)
        else $error("B1: SDA changed while SCL was high in the middle of a byte");

    // B2: SCL stays high while the bus is free
    property p_scl_idle_high;
        @(posedge clk) disable iff (!rst_n)
        !bus_busy |-> scl;
    endproperty
    a_scl_idle_high: assert property (p_scl_idle_high)
        else $error("B2: SCL is low while the bus is free");

    // B3: tLOW / tHIGH - every SCL low and high period lasts at least Q cycles
    property p_t_low;
        @(posedge clk) disable iff (!rst_n)
        $fell(scl) |-> !scl [*Q];
    endproperty
    a_t_low: assert property (p_t_low)
        else $error("B3: SCL low period shorter than Q cycles");

    property p_t_high;
        @(posedge clk) disable iff (!rst_n)
        $rose(scl) |-> scl [*Q];
    endproperty
    a_t_high: assert property (p_t_high)
        else $error("B3: SCL high period shorter than Q cycles");

    // B4: tHD;STA - after a START, SCL stays high for Q cycles
    property p_t_hd_sta;
        @(posedge clk) disable iff (!rst_n)
        start_cond |-> scl [*Q];
    endproperty
    a_t_hd_sta: assert property (p_t_hd_sta)
        else $error("B4: SCL fell less than Q cycles after a START");

    // B5: tBUF - after a STOP, the bus stays free for Q cycles
    property p_t_buf;
        @(posedge clk) disable iff (!rst_n)
        stop_cond |-> sda [*Q];
    endproperty
    a_t_buf: assert property (p_t_buf)
        else $error("B5: new START less than Q cycles after a STOP");

    // B6: data setup - after SDA moves while SCL is low, SCL stays low Q/2 more cycles
    property p_t_su_dat;
        @(posedge clk) disable iff (!rst_n)
        (!scl && (sda != sda_q)) |-> !scl [*(Q/2)];
    endproperty
    a_t_su_dat: assert property (p_t_su_dat)
        else $error("B6: SDA setup time before the SCL rising edge too short");

    // B7: data hold - SDA does not move in the first 2 cycles after SCL falls
    property p_t_hd_dat;
        @(posedge clk) disable iff (!rst_n)
        $fell(scl) |-> $stable(sda) [*2];
    endproperty
    a_t_hd_dat: assert property (p_t_hd_dat)
        else $error("B7: SDA changed right after the SCL falling edge");

    // B8: SCL and SDA are always 0 or 1, never X or Z
    property p_no_unknown;
        @(posedge clk) disable iff (!rst_n)
        !$isunknown({scl, sda});
    endproperty
    a_no_unknown: assert property (p_no_unknown)
        else $error("B8: SCL or SDA is unknown");

    //------------------------------- covers ----------------------------------//
    c_start:          cover property (@(posedge clk) disable iff (!rst_n) start_cond && !bus_busy);
    c_repeated_start: cover property (@(posedge clk) disable iff (!rst_n) start_cond &&  bus_busy);
    c_stop:           cover property (@(posedge clk) disable iff (!rst_n) stop_cond);
    c_nack:           cover property (@(posedge clk) disable iff (!rst_n) scl_rise && bitcnt == 4'd8 && sda);
    c_stretched_low:  cover property (@(posedge clk) disable iff (!rst_n) $fell(scl) ##1 !scl [*(3*Q)]);

endmodule
