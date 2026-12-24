////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Slave_Protocol_Engine
// Protocol engine of an I2C slave, shared by the register and FIFO slaves.
// It finds START/STOP, matches the 7-bit address, sends the ACK bits, shifts
// data in and out, and can stretch SCL after an accepted byte. The back end
// only sees a byte interface (wr_* and rd_*).
//
// Everything runs on clk. SCL and SDA go through a 2-flop synchronizer and
// one more flop for edge detection. SDA is changed only after a detected SCL
// falling edge, so it never moves while SCL is high.
////////////////////////////////////////////////////////////////////////////////

module I2C_Slave_Protocol_Engine #(
    parameter logic [6:0] ADDR    = 7'h48,  // 7-bit slave address
    parameter int         STRETCH = 0       // clk cycles SCL is held low after an accepted byte (0 = never)
) (
    input  logic       clk,
    input  logic       rst_n,
    // I2C pins
    input  logic       scl_i,
    input  logic       sda_i,
    output logic       scl_oe,              // 1 = pull SCL low
    output logic       sda_oe,              // 1 = pull SDA low
    // back end: write path
    output logic       wr_valid,            // one clk pulse: a data byte was received
    output logic       wr_first,            // the byte is the first one after the address
    output logic [7:0] wr_data,
    input  logic       wr_ack,              // back end takes the byte (read while wr_valid is high)
    // back end: read path
    input  logic       rd_ok,               // back end has data (checked at the address byte)
    input  logic [7:0] rd_data,             // next byte to send
    output logic       rd_pop               // one clk pulse: rd_data was loaded
);

    typedef enum logic [1:0] {IDLE, ADDRESS, WRITE, READ} state_e;

    localparam int SW = (STRETCH > 0) ? $clog2(STRETCH + 1) : 1;

    logic          scl_m, scl_s, scl_q;     // SCL synchronizer + previous value
    logic          sda_m, sda_s, sda_q;     // SDA synchronizer + previous value
    state_e        state;
    logic [3:0]    bitcnt;                  // SCL rising edges in the current byte, 1..9
    logic [7:0]    sh;                      // receive shift register
    logic [7:0]    tx;                      // transmit shift register
    logic          rw;                      // 1 = read transfer
    logic          ack_q;                   // 1 = ACK the current byte (READ: the master ACKed)
    logic          first;                   // the next byte is the first after the address
    logic [SW-1:0] stretch_cnt;

    wire scl_rise  =  scl_s && !scl_q;
    wire scl_fall  = !scl_s &&  scl_q;
    wire start_det =  scl_s &&  scl_q &&  sda_q && !sda_s;  // SDA fell while SCL high
    wire stop_det  =  scl_s &&  scl_q && !sda_q &&  sda_s;  // SDA rose while SCL high

    // synchronizers
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            scl_m <= 1'b1;
            scl_s <= 1'b1;
            scl_q <= 1'b1;
            sda_m <= 1'b1;
            sda_s <= 1'b1;
            sda_q <= 1'b1;
        end else begin
            scl_m <= scl_i;
            scl_s <= scl_m;
            scl_q <= scl_s;
            sda_m <= sda_i;
            sda_s <= sda_m;
            sda_q <= sda_s;
        end
    end

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state       <= IDLE;
            bitcnt      <= 4'd0;
            sh          <= 8'h00;
            tx          <= 8'h00;
            rw          <= 1'b0;
            ack_q       <= 1'b0;
            first       <= 1'b0;
            stretch_cnt <= '0;
            scl_oe      <= 1'b0;
            sda_oe      <= 1'b0;
            wr_valid    <= 1'b0;
            wr_first    <= 1'b0;
            wr_data     <= 8'h00;
            rd_pop      <= 1'b0;
        end else begin
            wr_valid <= 1'b0;
            rd_pop   <= 1'b0;

            // the back end answers in the cycle wr_valid is high
            if (wr_valid) ack_q <= wr_ack;

            // clock stretching after an accepted byte
            if (stretch_cnt != 0) begin
                stretch_cnt <= stretch_cnt - 1'b1;
                if (stretch_cnt == 1) scl_oe <= 1'b0;
            end

            if (start_det) begin                                // START or repeated START
                state  <= ADDRESS;
                bitcnt <= 4'd0;
                sda_oe <= 1'b0;
            end else if (stop_det) begin
                state  <= IDLE;
                sda_oe <= 1'b0;
            end else begin
                case (state)
                    IDLE: ;

                    ADDRESS: begin
                        if (scl_rise) begin
                            bitcnt <= bitcnt + 1'b1;
                            if (bitcnt < 4'd7) begin
                                sh <= {sh[6:0], sda_s};         // address bits 6..0
                            end else if (bitcnt == 4'd7) begin  // 8th bit: R/W
                                rw    <= sda_s;
                                ack_q <= (sh[6:0] == ADDR) && (!sda_s || rd_ok);
                                if (sh[6:0] != ADDR) state <= IDLE;   // not our address
                            end
                        end
                        if (scl_fall) begin
                            if (bitcnt == 4'd8) begin
                                sda_oe <= ack_q;                // ACK bit
                            end else if (bitcnt == 4'd9) begin
                                bitcnt <= 4'd0;
                                if (!ack_q) begin               // NACKed (FIFO empty on a read)
                                    state  <= IDLE;
                                    sda_oe <= 1'b0;
                                end else if (!rw) begin
                                    state  <= WRITE;
                                    first  <= 1'b1;
                                    sda_oe <= 1'b0;
                                end else begin
                                    state  <= READ;
                                    tx     <= rd_data;
                                    rd_pop <= 1'b1;
                                    sda_oe <= ~rd_data[7];      // first data bit
                                end
                            end
                        end
                    end

                    WRITE: begin
                        if (scl_rise) begin
                            bitcnt <= bitcnt + 1'b1;
                            if (bitcnt < 4'd7) begin
                                sh <= {sh[6:0], sda_s};
                            end else if (bitcnt == 4'd7) begin  // byte complete
                                wr_valid <= 1'b1;
                                wr_data  <= {sh[6:0], sda_s};
                                wr_first <= first;
                                first    <= 1'b0;
                            end
                        end
                        if (scl_fall) begin
                            if (bitcnt == 4'd8) begin
                                sda_oe <= ack_q;                // ACK if the back end took the byte
                            end else if (bitcnt == 4'd9) begin
                                bitcnt <= 4'd0;
                                sda_oe <= 1'b0;
                                if (ack_q && STRETCH > 0) begin
                                    scl_oe      <= 1'b1;
                                    stretch_cnt <= SW'(STRETCH);
                                end
                            end
                        end
                    end

                    READ: begin
                        if (scl_rise) begin
                            bitcnt <= bitcnt + 1'b1;
                            if (bitcnt == 4'd8) ack_q <= !sda_s;    // master ACK (SDA low): send more
                        end
                        if (scl_fall) begin
                            if (bitcnt >= 4'd1 && bitcnt <= 4'd7) begin
                                tx     <= {tx[6:0], 1'b0};
                                sda_oe <= ~tx[6];               // data bits 6..0
                            end else if (bitcnt == 4'd8) begin
                                sda_oe <= 1'b0;                 // release SDA for the master's ACK
                            end else if (bitcnt == 4'd9) begin
                                bitcnt <= 4'd0;
                                if (ack_q) begin
                                    tx     <= rd_data;
                                    rd_pop <= 1'b1;
                                    sda_oe <= ~rd_data[7];
                                end else begin                  // NACK: the master is done
                                    state  <= IDLE;
                                    sda_oe <= 1'b0;
                                end
                            end
                        end
                    end
                endcase
            end
        end
    end

endmodule
