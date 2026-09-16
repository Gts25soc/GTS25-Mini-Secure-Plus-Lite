`timescale 1ns/1ps

module gts25_axi_burst_guard #(
    parameter int unsigned AddrWidth    = 64,
    parameter int unsigned DataWidth    = 128,
    parameter int unsigned CounterWidth = 32
) (
    input  logic                     clk_i,
    input  logic                     rst_ni,

    // Policy programming.
    // Updates are accepted only while the protected path is quiesced.
    input  logic                     policy_we_i,
    input  logic                     policy_quiesced_i,
    input  logic                     policy_enable_i,
    input  logic                     policy_read_enable_i,
    input  logic                     policy_write_enable_i,
    input  logic [AddrWidth-1:0]     policy_base_i,
    input  logic [AddrWidth-1:0]     policy_limit_excl_i,

    output logic                     policy_update_rejected_o,
    output logic                     policy_enable_o,
    output logic                     policy_read_enable_o,
    output logic                     policy_write_enable_o,
    output logic [AddrWidth-1:0]     policy_base_o,
    output logic [AddrWidth-1:0]     policy_limit_excl_o,

    // Abstract AXI address request.
    //
    // req_valid_i exposes the combinational decision.
    // req_commit_i is the accepted-address handshake event used
    // strictly for once-per-transaction telemetry accounting.
    input  logic                     req_valid_i,
    input  logic                     req_commit_i,
    input  logic                     req_write_i,
    input  logic [AddrWidth-1:0]     req_addr_i,
    input  logic [7:0]               req_len_i,
    input  logic [2:0]               req_size_i,
    input  logic [1:0]               req_burst_i,
    input  logic [5:0]               req_atop_i,

    output logic                     req_allow_o,
    output logic                     req_deny_o,
    output logic [3:0]               deny_reason_o,

    // Telemetry.
    output logic [CounterWidth-1:0]  allow_read_count_o,
    output logic [CounterWidth-1:0]  allow_write_count_o,
    output logic [CounterWidth-1:0]  deny_read_count_o,
    output logic [CounterWidth-1:0]  deny_write_count_o,
    output logic [AddrWidth-1:0]     last_denied_addr_o,
    output logic [3:0]               last_deny_reason_o
);

    localparam logic [3:0] DenyNone = 4'h0;

    logic                 policy_enable_q;
    logic                 policy_read_enable_q;
    logic                 policy_write_enable_q;
    logic [AddrWidth-1:0] policy_base_q;
    logic [AddrWidth-1:0] policy_limit_excl_q;

    assign policy_enable_o       = policy_enable_q;
    assign policy_read_enable_o  = policy_read_enable_q;
    assign policy_write_enable_o = policy_write_enable_q;
    assign policy_base_o         = policy_base_q;
    assign policy_limit_excl_o   = policy_limit_excl_q;

    // Single source of truth for burst-footprint authorization.
    // The future typed AXI router will instantiate the same checker
    // independently for AW and AR decisions.
    gts25_axi_burst_check #(
        .AddrWidth (AddrWidth),
        .DataWidth (DataWidth)
    ) i_burst_check (
        .policy_enable_i       (policy_enable_q),
        .policy_read_enable_i  (policy_read_enable_q),
        .policy_write_enable_i (policy_write_enable_q),
        .policy_base_i         (policy_base_q),
        .policy_limit_excl_i   (policy_limit_excl_q),

        .req_valid_i           (req_valid_i),
        .req_write_i           (req_write_i),
        .req_addr_i            (req_addr_i),
        .req_len_i             (req_len_i),
        .req_size_i            (req_size_i),
        .req_burst_i           (req_burst_i),
        .req_atop_i            (req_atop_i),

        .req_allow_o           (req_allow_o),
        .req_deny_o            (req_deny_o),
        .deny_reason_o         (deny_reason_o)
    );

    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (!rst_ni) begin
            policy_enable_q          <= 1'b0;
            policy_read_enable_q     <= 1'b0;
            policy_write_enable_q    <= 1'b0;
            policy_base_q            <= '0;
            policy_limit_excl_q      <= '0;

            policy_update_rejected_o <= 1'b0;

            allow_read_count_o       <= '0;
            allow_write_count_o      <= '0;
            deny_read_count_o        <= '0;
            deny_write_count_o       <= '0;

            last_denied_addr_o       <= '0;
            last_deny_reason_o       <= DenyNone;

        end else begin
            policy_update_rejected_o <= 1'b0;

            if (policy_we_i) begin
                if (policy_quiesced_i) begin
                    policy_enable_q       <= policy_enable_i;
                    policy_read_enable_q  <= policy_read_enable_i;
                    policy_write_enable_q <= policy_write_enable_i;
                    policy_base_q         <= policy_base_i;
                    policy_limit_excl_q   <= policy_limit_excl_i;
                end else begin
                    policy_update_rejected_o <= 1'b1;
                end
            end

            // Telemetry updates only on the accepted address
            // transaction event. VALID held during backpressure
            // therefore does not multiply-count the request.
            if (req_valid_i && req_commit_i) begin
                if (req_allow_o) begin
                    if (req_write_i) begin
                        allow_write_count_o <=
                            allow_write_count_o + 1'b1;
                    end else begin
                        allow_read_count_o <=
                            allow_read_count_o + 1'b1;
                    end

                end else if (req_deny_o) begin
                    last_denied_addr_o <= req_addr_i;
                    last_deny_reason_o <= deny_reason_o;

                    if (req_write_i) begin
                        deny_write_count_o <=
                            deny_write_count_o + 1'b1;
                    end else begin
                        deny_read_count_o <=
                            deny_read_count_o + 1'b1;
                    end
                end
            end
        end
    end

endmodule
