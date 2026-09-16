`timescale 1ns/1ps

module gts25_axi_burst_check #(
    parameter int unsigned AddrWidth = 64,
    parameter int unsigned DataWidth = 128
) (
    input  logic                 policy_enable_i,
    input  logic                 policy_read_enable_i,
    input  logic                 policy_write_enable_i,
    input  logic [AddrWidth-1:0] policy_base_i,
    input  logic [AddrWidth-1:0] policy_limit_excl_i,

    input  logic                 req_valid_i,
    input  logic                 req_write_i,
    input  logic [AddrWidth-1:0] req_addr_i,
    input  logic [7:0]           req_len_i,
    input  logic [2:0]           req_size_i,
    input  logic [1:0]           req_burst_i,
    input  logic [5:0]           req_atop_i,

    output logic                 req_allow_o,
    output logic                 req_deny_o,
    output logic [3:0]           deny_reason_o
);

    localparam logic [1:0] BurstFixed = 2'b00;
    localparam logic [1:0] BurstIncr  = 2'b01;

    localparam logic [3:0] DenyNone             = 4'h0;
    localparam logic [3:0] DenyPolicyDisabled   = 4'h1;
    localparam logic [3:0] DenyPolicyInvalid    = 4'h2;
    localparam logic [3:0] DenyReadPermission   = 4'h3;
    localparam logic [3:0] DenyWritePermission  = 4'h4;
    localparam logic [3:0] DenyBurstUnsupported = 4'h5;
    localparam logic [3:0] DenyAtopUnsupported  = 4'h6;
    localparam logic [3:0] DenySizeUnsupported  = 4'h7;
    localparam logic [3:0] DenyAddressOverflow  = 4'h8;
    localparam logic [3:0] DenyBelowBase        = 4'h9;
    localparam logic [3:0] DenyAboveLimit       = 4'hA;

    localparam int unsigned MaxSize = $clog2(DataWidth / 8);

    logic               size_supported;
    logic               burst_supported;
    logic [AddrWidth:0] beat_bytes_ext;
    logic [AddrWidth:0] beats_ext;
    logic [AddrWidth:0] aligned_start_ext;
    logic [AddrWidth:0] total_bytes_ext;
    logic [AddrWidth:0] last_byte_ext;
    logic               address_overflow;
    logic [3:0]         deny_reason_d;

    initial begin
        if (AddrWidth < 8)
            $fatal(1, "AddrWidth must be >= 8");

        if (DataWidth < 8)
            $fatal(1, "DataWidth must be >= 8");

        if ((DataWidth & (DataWidth - 1)) != 0)
            $fatal(1, "DataWidth must be a power of two");
    end

    always_comb begin
        size_supported =
            ({29'b0, req_size_i} <= MaxSize);

        burst_supported =
            (req_burst_i == BurstFixed) ||
            (req_burst_i == BurstIncr);

        beat_bytes_ext = '0;
        beat_bytes_ext[0] = 1'b1;
        beat_bytes_ext = beat_bytes_ext << req_size_i;

        beats_ext = '0;
        beats_ext[7:0] = req_len_i;
        beats_ext = beats_ext + 1'b1;

        aligned_start_ext =
            {1'b0, req_addr_i} &
            ~(beat_bytes_ext - 1'b1);

        total_bytes_ext = beat_bytes_ext;

        if (req_burst_i == BurstIncr)
            total_bytes_ext = beat_bytes_ext * beats_ext;

        last_byte_ext =
            aligned_start_ext +
            total_bytes_ext -
            1'b1;

        address_overflow = last_byte_ext[AddrWidth];

        deny_reason_d = DenyNone;

        if (!policy_enable_i)
            deny_reason_d = DenyPolicyDisabled;
        else if (policy_base_i >= policy_limit_excl_i)
            deny_reason_d = DenyPolicyInvalid;
        else if (!burst_supported)
            deny_reason_d = DenyBurstUnsupported;
        else if (req_atop_i != '0)
            deny_reason_d = DenyAtopUnsupported;
        else if (!size_supported)
            deny_reason_d = DenySizeUnsupported;
        else if (!req_write_i && !policy_read_enable_i)
            deny_reason_d = DenyReadPermission;
        else if (req_write_i && !policy_write_enable_i)
            deny_reason_d = DenyWritePermission;
        else if (address_overflow)
            deny_reason_d = DenyAddressOverflow;
        else if (req_addr_i < policy_base_i)
            deny_reason_d = DenyBelowBase;
        else if (
            last_byte_ext >= {1'b0, policy_limit_excl_i}
        )
            deny_reason_d = DenyAboveLimit;

        req_allow_o   = 1'b0;
        req_deny_o    = 1'b0;
        deny_reason_o = DenyNone;

        if (req_valid_i) begin
            deny_reason_o = deny_reason_d;

            if (deny_reason_d == DenyNone)
                req_allow_o = 1'b1;
            else
                req_deny_o = 1'b1;
        end
    end

endmodule
