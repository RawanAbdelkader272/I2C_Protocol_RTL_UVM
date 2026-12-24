////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Register_Slave
// Eight 8-bit registers behind a pointer.
//   write transfer : first byte = pointer (bits 2..0), next bytes go to
//                    reg[ptr], reg[ptr+1], ... (auto-increment, wraps 7 -> 0)
//   read transfer  : bytes come from reg[ptr], reg[ptr+1], ...
// Register 7 is a read-only ID; writes to it are ACKed and ignored.
// The usual register read is: write the pointer, repeated START, read.
////////////////////////////////////////////////////////////////////////////////

module I2C_Register_Slave #(
    parameter logic [6:0] ADDR = 7'h48,
    parameter logic [7:0] ID   = 8'hA5      // value of register 7
) (
    input  logic clk,
    input  logic rst_n,
    input  logic scl_i,
    input  logic sda_i,
    output logic scl_oe,
    output logic sda_oe
);

    logic       wr_valid, wr_first, rd_pop;
    logic [7:0] wr_data, rd_data;
    logic [7:0] regs [0:6];                 // registers 0..6 (read/write)
    logic [2:0] ptr;                        // register pointer

    I2C_Slave_Protocol_Engine #(.ADDR(ADDR), .STRETCH(0)) u_protocol_engine (
        .clk     (clk),
        .rst_n   (rst_n),
        .scl_i   (scl_i),
        .sda_i   (sda_i),
        .scl_oe  (scl_oe),
        .sda_oe  (sda_oe),
        .wr_valid(wr_valid),
        .wr_first(wr_first),
        .wr_data (wr_data),
        .wr_ack  (1'b1),                    // every byte is accepted
        .rd_ok   (1'b1),                    // always something to read
        .rd_data (rd_data),
        .rd_pop  (rd_pop)
    );

    assign rd_data = (ptr == 3'd7) ? ID : regs[ptr];

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (int i = 0; i < 7; i++) regs[i] <= 8'h00;
            ptr <= 3'd0;
        end else if (wr_valid) begin
            if (wr_first) begin
                ptr <= wr_data[2:0];                    // pointer byte
            end else begin
                if (ptr != 3'd7) regs[ptr] <= wr_data;  // register 7 is read-only
                ptr <= ptr + 1'b1;
            end
        end else if (rd_pop) begin
            ptr <= ptr + 1'b1;
        end
    end

endmodule
