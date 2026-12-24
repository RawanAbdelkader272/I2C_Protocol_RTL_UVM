////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Master
// Byte-command I2C master: single master, 7-bit addresses.
//
// Each command runs on the bus and ends with a one-cycle done pulse:
//   START : START, or repeated START if the master already owns the bus
//   STOP  : STOP
//   WRITE : sends wdata (8 bits) and returns the slave's ACK bit on ack_in
//   READ  : receives 8 bits on rdata and sends ack_out as the ACK bit
// STOP, WRITE and READ without a START first are dropped (done at once, the
// bus does not move).
//
// One bit-time is four quarters of Q clk cycles:
//   quarter 0 : SCL low, SDA held (hold time)
//   quarter 1 : SCL low, SDA set to the new bit (setup time)
//   quarter 2 : SCL released. The quarter counts only while SCL reads high,
//               so a slave that holds SCL low (clock stretching) pauses it.
//               The input bit is sampled at the end of this quarter, and a
//               START/STOP moves SDA here (SCL is high).
//   quarter 3 : SCL high, then the master pulls SCL low again
// A START from a free bus runs the same four quarters with SCL already high.
//
// SCL and SDA are open drain: scl_oe/sda_oe = 1 pulls the line low.
// Q must be 4 or more, so slaves with a 2-flop synchronizer see SCL move
// before SDA.
////////////////////////////////////////////////////////////////////////////////

module I2C_Master #(
    parameter int Q = 25                    // quarter of an SCL period, in clk cycles
) (
    input  logic       clk,
    input  logic       rst_n,
    // command port
    input  logic       cmd_valid,
    output logic       cmd_ready,
    input  logic [1:0] cmd,                 // 00 START, 01 STOP, 10 WRITE, 11 READ
    input  logic [7:0] wdata,               // WRITE: byte to send
    input  logic       ack_out,             // READ : ACK bit to send (0 = ACK, 1 = NACK)
    output logic [7:0] rdata,               // READ : byte received
    output logic       ack_in,              // WRITE: ACK bit received (0 = ACK, 1 = NACK)
    output logic       done,                // one clk pulse when a command ends
    // I2C pins
    input  logic       scl_i,
    input  logic       sda_i,
    output logic       scl_oe,              // 1 = pull SCL low
    output logic       sda_oe               // 1 = pull SDA low
);

    localparam logic [1:0] START = 2'b00;
    localparam logic [1:0] STOP  = 2'b01;
    localparam logic [1:0] WRITE = 2'b10;
    localparam logic [1:0] READ  = 2'b11;
    localparam int         CW    = $clog2(Q);

    logic          scl_m, scl_s;            // SCL synchronizer
    logic          sda_m, sda_s;            // SDA synchronizer
    logic          busy;                    // a command is running
    logic          bus_owned;               // between our START and our STOP
    logic [1:0]    cur_cmd;                 // command that is running
    logic [1:0]    quarter;                 // quarter of the current bit-time
    logic [CW-1:0] cnt;                     // clk cycles inside the quarter
    logic [3:0]    bitn;                    // bit of the byte, 8 = ACK bit
    logic [7:0]    sh;                      // shift register
    logic          ack_q;                   // ack_out of the running READ

    wire count_en = (quarter != 2'd2) || scl_s;   // quarter 2 waits while SCL is held low
    wire last_clk = (cnt == CW'(Q - 1));

    assign cmd_ready = !busy;

    // 2-flop synchronizers for the bus lines
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            scl_m <= 1'b1;
            scl_s <= 1'b1;
            sda_m <= 1'b1;
            sda_s <= 1'b1;
        end else begin
            scl_m <= scl_i;
            scl_s <= scl_m;
            sda_m <= sda_i;
            sda_s <= sda_m;
        end
    end

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            busy      <= 1'b0;
            bus_owned <= 1'b0;
            cur_cmd   <= START;
            quarter   <= 2'd0;
            cnt       <= '0;
            bitn      <= 4'd0;
            sh        <= 8'h00;
            ack_q     <= 1'b1;
            rdata     <= 8'h00;
            ack_in    <= 1'b1;
            done      <= 1'b0;
            scl_oe    <= 1'b0;
            sda_oe    <= 1'b0;
        end else begin
            done <= 1'b0;

            if (!busy) begin
                // take a new command
                if (cmd_valid) begin
                    if (cmd == START || bus_owned) begin
                        busy    <= 1'b1;
                        cur_cmd <= cmd;
                        quarter <= 2'd0;
                        cnt     <= '0;
                        bitn    <= 4'd0;
                        sh      <= wdata;
                        ack_q   <= ack_out;
                    end else begin
                        done <= 1'b1;               // no START yet: command dropped
                    end
                end
            end else if (count_en) begin
                if (!last_clk) begin
                    cnt <= cnt + 1'b1;
                end else begin
                    cnt     <= '0;
                    quarter <= quarter + 1'b1;
                    case (quarter)
                        2'd0: begin                 // set SDA while SCL is low
                            case (cur_cmd)
                                START: sda_oe <= 1'b0;
                                STOP : sda_oe <= 1'b1;
                                WRITE: sda_oe <= (bitn == 4'd8) ? 1'b0 : ~sh[7];
                                READ : sda_oe <= (bitn == 4'd8) ? ~ack_q : 1'b0;
                            endcase
                        end
                        2'd1: begin                 // release SCL
                            scl_oe <= 1'b0;
                        end
                        2'd2: begin                 // SCL has been high for Q cycles
                            case (cur_cmd)
                                START: sda_oe <= 1'b1;                       // SDA falls: START
                                STOP : sda_oe <= 1'b0;                       // SDA rises: STOP
                                WRITE: if (bitn == 4'd8) ack_in <= sda_s;    // slave's ACK bit
                                READ : if (bitn != 4'd8) sh <= {sh[6:0], sda_s};
                            endcase
                        end
                        2'd3: begin                 // end of the bit-time
                            if (cur_cmd == STOP) begin
                                bus_owned <= 1'b0;  // SCL stays released
                                busy      <= 1'b0;
                                done      <= 1'b1;
                            end else begin
                                scl_oe <= 1'b1;     // pull SCL low
                                if (cur_cmd == START) begin
                                    bus_owned <= 1'b1;
                                    busy      <= 1'b0;
                                    done      <= 1'b1;
                                end else if (bitn == 4'd8) begin
                                    busy <= 1'b0;
                                    done <= 1'b1;
                                    if (cur_cmd == READ) rdata <= sh;
                                end else begin
                                    bitn <= bitn + 1'b1;
                                    if (cur_cmd == WRITE) sh <= {sh[6:0], 1'b0};
                                end
                            end
                        end
                    endcase
                end
            end
        end
    end

endmodule
