`timescale 1ns/1ps

module gts25_p1_min_serial_top #(
    parameter logic [31:0] BUILD_ID = 32'h0000_0001
) (
    input  logic serial_clock_i,
    input  logic reset_n_i,
    input  logic chip_select_n_i,
    input  logic serial_data_i,
    output logic serial_data_o,
    output logic alert_o
);
    logic        reg_valid;
    logic        reg_write;
    logic [15:0] reg_addr;
    logic [31:0] reg_wdata;
    logic [31:0] reg_rdata;
    logic        reg_ready;
    logic        protocol_error;

    gts25_p1_min_serial_frontend i_serial_frontend (
        .serial_clock_i,
        .reset_n_i,
        .chip_select_n_i,
        .serial_data_i,
        .serial_data_o,
        .protocol_error_o (protocol_error),
        .reg_valid_o      (reg_valid),
        .reg_write_o      (reg_write),
        .reg_addr_o       (reg_addr),
        .reg_wdata_o      (reg_wdata),
        .reg_rdata_i      (reg_rdata),
        .reg_ready_i      (reg_ready)
    );

    gts25_p1_min_core #(.BUILD_ID(BUILD_ID)) i_core (
        .clk_i            (serial_clock_i),
        .rst_ni           (reset_n_i),
        .reg_valid_i      (reg_valid),
        .reg_write_i      (reg_write),
        .reg_addr_i       (reg_addr),
        .reg_wdata_i      (reg_wdata),
        .reg_rdata_o      (reg_rdata),
        .reg_ready_o      (reg_ready),
        .protocol_error_i (protocol_error),
        .alert_o
    );
endmodule
