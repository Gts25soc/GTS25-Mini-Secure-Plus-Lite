`timescale 1ns/1ps

module gts25_p1_min_serial_frontend (
    input  logic        serial_clock_i,
    input  logic        reset_n_i,
    input  logic        chip_select_n_i,
    input  logic        serial_data_i,
    output logic        serial_data_o,

    output logic        reg_valid_o,
    output logic        reg_write_o,
    output logic [15:0] reg_addr_o,
    output logic [31:0] reg_wdata_o,
    input  logic [31:0] reg_rdata_i,
    input  logic        reg_ready_i
);
    localparam logic [7:0] OP_READ  = 8'h01;
    localparam logic [7:0] OP_WRITE = 8'h02;

    logic [5:0]  bit_count_q;
    logic [7:0]  opcode_q;
    logic [15:0] addr_q;
    logic [31:0] write_data_q;
    logic [31:0] read_shift_q;

    assign reg_addr_o  = addr_q;
    assign serial_data_o = (!chip_select_n_i && opcode_q == OP_READ && bit_count_q >= 6'd24)
                         ? read_shift_q[31] : 1'b0;

    always_ff @(posedge serial_clock_i or negedge reset_n_i) begin
        if (!reset_n_i) begin
            bit_count_q   <= 6'd0;
            opcode_q      <= 8'd0;
            addr_q        <= 16'd0;
            write_data_q  <= 32'd0;
            read_shift_q  <= 32'd0;
            reg_valid_o   <= 1'b0;
            reg_write_o   <= 1'b0;
            reg_wdata_o   <= 32'd0;
        end else begin
            reg_valid_o <= 1'b0;

            if (chip_select_n_i) begin
                bit_count_q  <= 6'd0;
                opcode_q     <= 8'd0;
                addr_q       <= 16'd0;
                write_data_q <= 32'd0;
            end else begin
                if (bit_count_q < 6'd8) begin
                    opcode_q <= {opcode_q[6:0], serial_data_i};
                end else if (bit_count_q < 6'd24) begin
                    addr_q <= {addr_q[14:0], serial_data_i};
                end else if (opcode_q == OP_WRITE) begin
                    write_data_q <= {write_data_q[30:0], serial_data_i};
                    if (bit_count_q == 6'd55) begin
                        reg_write_o <= 1'b1;
                        reg_wdata_o <= {write_data_q[30:0], serial_data_i};
                        reg_valid_o <= 1'b1;
                    end
                end else if (opcode_q == OP_READ) begin
                    if (bit_count_q == 6'd24)
                        read_shift_q <= reg_rdata_i;
                    else
                        read_shift_q <= {read_shift_q[30:0], 1'b0};
                end

                if (bit_count_q == 6'd55)
                    bit_count_q <= 6'd55;
                else
                    bit_count_q <= bit_count_q + 6'd1;
            end
        end
    end

    logic unused_ready;
    assign unused_ready = reg_ready_i;

endmodule
