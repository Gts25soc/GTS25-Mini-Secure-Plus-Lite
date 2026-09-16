`timescale 1ns/1ps

module gts25_p1_min_serial_frontend (
    input  logic        serial_clock_i,
    input  logic        reset_n_i,
    input  logic        chip_select_n_i,
    input  logic        serial_data_i,
    output logic        serial_data_o,
    output logic        protocol_error_o,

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
    // Only the first 31 payload bits need storage; the final payload bit is
    // concatenated directly into reg_wdata_o on the commit clock.
    logic [30:0] write_data_q;
    logic [31:0] read_shift_q;
    logic        frame_done_q;

    logic [7:0] opcode_next;
    assign opcode_next = {opcode_q[6:0], serial_data_i};

    assign reg_addr_o = addr_q;

    // Read data is sampled by the host after each rising serial-clock edge.
    // The first data bit is made visible immediately after bit 24 loads the
    // selected register value into read_shift_q.
    assign serial_data_o = (!chip_select_n_i &&
                            (opcode_q == OP_READ) &&
                            (bit_count_q >= 6'd24))
                         ? read_shift_q[31]
                         : 1'b0;

    always_ff @(posedge serial_clock_i or negedge reset_n_i) begin
        if (!reset_n_i) begin
            bit_count_q      <= 6'd0;
            opcode_q         <= 8'd0;
            addr_q           <= 16'd0;
            write_data_q     <= 31'd0;
            read_shift_q     <= 32'd0;
            frame_done_q     <= 1'b0;
            protocol_error_o <= 1'b0;
            reg_valid_o      <= 1'b0;
            reg_write_o      <= 1'b0;
            reg_wdata_o      <= 32'd0;
        end else begin
            // Both are one-cycle pulses unless explicitly asserted below.
            reg_valid_o      <= 1'b0;
            protocol_error_o <= 1'b0;

            if (chip_select_n_i) begin
                // A chip-select release before a complete/invalid frame is a
                // deterministic aborted-frame protocol error. A completed
                // frame is not reported as an abort.
                if ((bit_count_q != 6'd0) && !frame_done_q)
                    protocol_error_o <= 1'b1;

                bit_count_q  <= 6'd0;
                opcode_q     <= 8'd0;
                addr_q       <= 16'd0;
                write_data_q <= 31'd0;
                read_shift_q <= 32'd0;
                frame_done_q <= 1'b0;
                reg_write_o  <= 1'b0;
                reg_wdata_o  <= 32'd0;
            end else if (!frame_done_q) begin
                if (bit_count_q < 6'd8) begin
                    opcode_q <= opcode_next;

                    // Reject an unsupported opcode as soon as its eighth bit
                    // is known. The frame is then inert until CS is released.
                    if (bit_count_q == 6'd7 &&
                        opcode_next != OP_READ &&
                        opcode_next != OP_WRITE) begin
                        protocol_error_o <= 1'b1;
                        frame_done_q     <= 1'b1;
                    end
                end else if (bit_count_q < 6'd24) begin
                    addr_q <= {addr_q[14:0], serial_data_i};

                    // For reads, make the completed address a real register
                    // transaction. The core's current contract returns ready
                    // combinationally with valid and supplies combinational
                    // read data for capture on the next serial-clock edge.
                    if (bit_count_q == 6'd23 && opcode_q == OP_READ) begin
                        reg_write_o <= 1'b0;
                        reg_valid_o <= 1'b1;
                    end
                end else if (opcode_q == OP_WRITE) begin
                    if (bit_count_q == 6'd55) begin
                        reg_write_o  <= 1'b1;
                        reg_wdata_o  <= {write_data_q, serial_data_i};
                        reg_valid_o  <= 1'b1;
                        frame_done_q <= 1'b1;
                    end else begin
                        write_data_q <= {write_data_q[29:0], serial_data_i};
                    end
                end else if (opcode_q == OP_READ) begin
                    if (bit_count_q == 6'd24) begin
                        if (reg_ready_i) begin
                            read_shift_q <= reg_rdata_i;
                        end else begin
                            protocol_error_o <= 1'b1;
                            frame_done_q     <= 1'b1;
                        end
                    end else begin
                        read_shift_q <= {read_shift_q[30:0], 1'b0};
                    end

                    if (bit_count_q == 6'd55)
                        frame_done_q <= 1'b1;
                end else begin
                    // Defensive state-corruption containment. Normally an
                    // invalid opcode is caught at bit seven above.
                    protocol_error_o <= 1'b1;
                    frame_done_q     <= 1'b1;
                end

                if (bit_count_q != 6'd55)
                    bit_count_q <= bit_count_q + 6'd1;
            end
        end
    end
endmodule
