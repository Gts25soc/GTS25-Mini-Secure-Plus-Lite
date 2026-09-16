`timescale 1ns/1ps

module gts25_p1_min_top #(
    parameter logic [31:0] BUILD_ID = 32'h0000_0001
) (
    input  logic clk_i,
    input  logic rst_ni,
    input  logic reg_valid_i,
    input  logic reg_write_i,
    input  logic [15:0] reg_addr_i,
    input  logic [31:0] reg_wdata_i,
    output logic [31:0] reg_rdata_o,
    output logic reg_ready_o,
    output logic alert_o
);

    gts25_p1_min_core #(
        .BUILD_ID (BUILD_ID)
    ) i_core (
        .clk_i,
        .rst_ni,
        .reg_valid_i,
        .reg_write_i,
        .reg_addr_i,
        .reg_wdata_i,
        .reg_rdata_o,
        .reg_ready_o,
        .protocol_error_i (1'b0),
        .alert_o
    );

endmodule
