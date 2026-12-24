////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_FIFO_Slave
// Byte FIFO on the bus.
//   write transfer : every byte is pushed; a full FIFO NACKs the byte
//   read transfer  : every byte is popped; an empty FIFO NACKs its address
//                    with R, and reading past the last byte returns 0xFF
// After each accepted byte the slave holds SCL low for STRETCH cycles
// (clock stretching), as a slow device would.
// DEPTH must be a power of two.
////////////////////////////////////////////////////////////////////////////////

module I2C_FIFO_Slave #(
    parameter logic [6:0] ADDR    = 7'h3C,
    parameter int         DEPTH   = 8,
    parameter int         STRETCH = 100
) (
    input  logic clk,
    input  logic rst_n,
    input  logic scl_i,
    input  logic sda_i,
    output logic scl_oe,
    output logic sda_oe
);

    localparam int AW = $clog2(DEPTH);

    logic          wr_valid, wr_first, wr_ack, rd_ok, rd_pop;
    logic [7:0]    wr_data, rd_data;
    logic [7:0]    mem [0:DEPTH-1];
    logic [AW-1:0] wptr, rptr;
    logic [AW:0]   count;
    logic          full, empty;

    assign full    = (count == DEPTH);
    assign empty   = (count == 0);
    assign wr_ack  = !full;                     // a full FIFO NACKs the byte
    assign rd_ok   = !empty;                    // an empty FIFO NACKs address + R
    assign rd_data = empty ? 8'hFF : mem[rptr]; // reading past the end gives 0xFF

    I2C_Slave_Protocol_Engine #(.ADDR(ADDR), .STRETCH(STRETCH)) u_protocol_engine (
        .clk     (clk),
        .rst_n   (rst_n),
        .scl_i   (scl_i),
        .sda_i   (sda_i),
        .scl_oe  (scl_oe),
        .sda_oe  (sda_oe),
        .wr_valid(wr_valid),
        .wr_first(wr_first),                    // not used by a FIFO
        .wr_data (wr_data),
        .wr_ack  (wr_ack),
        .rd_ok   (rd_ok),
        .rd_data (rd_data),
        .rd_pop  (rd_pop)
    );

    // storage (no reset)
    always_ff @(posedge clk) begin
        if (wr_valid && !full) mem[wptr] <= wr_data;
    end

    // pointers and fill level
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            wptr  <= '0;
            rptr  <= '0;
            count <= '0;
        end else begin
            if (wr_valid && !full) wptr <= wptr + 1'b1;
            if (rd_pop && !empty)  rptr <= rptr + 1'b1;
            case ({wr_valid && !full, rd_pop && !empty})
                2'b10:   count <= count + 1'b1;
                2'b01:   count <= count - 1'b1;
                default: ;
            endcase
        end
    end

endmodule
