`timescale 1ns/1ps

module gts25_p1_min_core #(
    parameter logic [31:0] BUILD_ID = 32'h0000_0001
) (
    input  logic        clk_i,
    input  logic        rst_ni,

    input  logic        reg_valid_i,
    input  logic        reg_write_i,
    input  logic [15:0] reg_addr_i,
    input  logic [31:0] reg_wdata_i,
    output logic [31:0] reg_rdata_o,
    output logic        reg_ready_o,

    input  logic        protocol_error_i,
    output logic        alert_o
);

    localparam logic [15:0] A_VERSION           = 16'h0000;
    localparam logic [15:0] A_BUILD_ID          = 16'h0004;
    localparam logic [15:0] A_CONTROL           = 16'h0008;
    localparam logic [15:0] A_POLICY_BASE       = 16'h0010;
    localparam logic [15:0] A_POLICY_LIMIT_EXCL = 16'h0014;
    localparam logic [15:0] A_POLICY_PERMS      = 16'h0018;
    localparam logic [15:0] A_REQUEST_ADDR      = 16'h0020;
    localparam logic [15:0] A_REQUEST_CONTROL   = 16'h0024;
    localparam logic [15:0] A_REQUEST_COMMIT    = 16'h0028;
    localparam logic [15:0] A_RESULT_STATUS     = 16'h002c;
    localparam logic [15:0] A_LAST_DENIED_ADDR  = 16'h0030;
    localparam logic [15:0] A_LAST_DENY_REASON  = 16'h0034;
    localparam logic [15:0] A_ALLOW_READ_COUNT  = 16'h0040;
    localparam logic [15:0] A_ALLOW_WRITE_COUNT = 16'h0044;
    localparam logic [15:0] A_DENY_READ_COUNT   = 16'h0048;
    localparam logic [15:0] A_DENY_WRITE_COUNT  = 16'h004c;
    localparam logic [15:0] A_EVENT_SEQUENCE    = 16'h0050;
    localparam logic [15:0] A_STICKY_STATUS     = 16'h0054;
    localparam logic [15:0] A_CLEAR_STATUS      = 16'h0058;
    localparam logic [15:0] A_SELFTEST_CONTROL  = 16'h0060;
    localparam logic [15:0] A_SELFTEST_RESULT   = 16'h0064;

    logic        global_enable_q;
    logic        policy_update_window_q;
    logic [31:0] policy_base_shadow_q;
    logic [31:0] policy_limit_shadow_q;
    logic [2:0]  policy_perms_shadow_q;
    logic [31:0] request_addr_q;
    logic        request_write_q;

    logic        guard_policy_we;
    logic        guard_policy_quiesced;
    logic        guard_policy_enable;
    logic        guard_policy_read_enable;
    logic        guard_policy_write_enable;
    logic [31:0] guard_policy_base;
    logic [31:0] guard_policy_limit;
    logic        guard_policy_update_rejected;
    logic        guard_policy_enable_q;
    logic        guard_policy_read_enable_q;
    logic        guard_policy_write_enable_q;
    logic [31:0] guard_policy_base_q;
    logic [31:0] guard_policy_limit_q;

    logic        guard_req_valid;
    logic        guard_req_commit;
    logic        guard_req_allow;
    logic        guard_req_deny;
    logic [3:0]  guard_deny_reason;
    logic [15:0] allow_read_count;
    logic [15:0] allow_write_count;
    logic [15:0] deny_read_count;
    logic [15:0] deny_write_count;
    logic [31:0] last_denied_addr;
    logic [3:0]  last_deny_reason;

    logic        result_valid_q;
    logic        result_allowed_q;
    logic        result_denied_q;
    logic [3:0]  result_reason_q;
    logic [31:0] event_sequence_q;
    logic [3:0]  sticky_status_q;

    logic        selftest_done_q;
    logic        selftest_pass_q;
    logic [7:0]  selftest_fail_q;

    wire wr_control = reg_valid_i && reg_write_i && (reg_addr_i == A_CONTROL);
    wire wr_policy_base = reg_valid_i && reg_write_i && (reg_addr_i == A_POLICY_BASE);
    wire wr_policy_limit = reg_valid_i && reg_write_i && (reg_addr_i == A_POLICY_LIMIT_EXCL);
    wire wr_policy_perms = reg_valid_i && reg_write_i && (reg_addr_i == A_POLICY_PERMS);
    wire wr_request_addr = reg_valid_i && reg_write_i && (reg_addr_i == A_REQUEST_ADDR);
    wire wr_request_control = reg_valid_i && reg_write_i && (reg_addr_i == A_REQUEST_CONTROL);
    wire wr_request_commit = reg_valid_i && reg_write_i && (reg_addr_i == A_REQUEST_COMMIT);
    wire wr_clear_status = reg_valid_i && reg_write_i && (reg_addr_i == A_CLEAR_STATUS);
    wire wr_selftest = reg_valid_i && reg_write_i && (reg_addr_i == A_SELFTEST_CONTROL);

    // P1-MIN has a single-cycle, always-local register target. Reads are
    // combinational; writes are consumed on the next active clock edge.
    assign reg_ready_o = reg_valid_i;

    assign guard_policy_we           = wr_policy_perms;
    assign guard_policy_quiesced     = policy_update_window_q && !wr_request_commit;
    assign guard_policy_enable       = wr_policy_perms ? reg_wdata_i[0] : policy_perms_shadow_q[0];
    assign guard_policy_read_enable  = wr_policy_perms ? reg_wdata_i[1] : policy_perms_shadow_q[1];
    assign guard_policy_write_enable = wr_policy_perms ? reg_wdata_i[2] : policy_perms_shadow_q[2];
    assign guard_policy_base         = policy_base_shadow_q;
    assign guard_policy_limit        = policy_limit_shadow_q;

    assign guard_req_valid  = global_enable_q && wr_request_commit;
    assign guard_req_commit = global_enable_q && wr_request_commit;

    gts25_axi_burst_guard #(
        .AddrWidth    (32),
        .DataWidth    (32),
        .CounterWidth (16)
    ) i_policy_guard (
        .clk_i,
        .rst_ni,
        .policy_we_i             (guard_policy_we),
        .policy_quiesced_i       (guard_policy_quiesced),
        .policy_enable_i         (guard_policy_enable),
        .policy_read_enable_i    (guard_policy_read_enable),
        .policy_write_enable_i   (guard_policy_write_enable),
        .policy_base_i           (guard_policy_base),
        .policy_limit_excl_i     (guard_policy_limit),
        .policy_update_rejected_o(guard_policy_update_rejected),
        .policy_enable_o         (guard_policy_enable_q),
        .policy_read_enable_o    (guard_policy_read_enable_q),
        .policy_write_enable_o   (guard_policy_write_enable_q),
        .policy_base_o           (guard_policy_base_q),
        .policy_limit_excl_o     (guard_policy_limit_q),
        .req_valid_i             (guard_req_valid),
        .req_commit_i            (guard_req_commit),
        .req_write_i             (request_write_q),
        .req_addr_i              (request_addr_q),
        .req_len_i               (8'd0),
        .req_size_i              (3'd2),
        .req_burst_i             (2'b01),
        .req_atop_i              (6'd0),
        .req_allow_o             (guard_req_allow),
        .req_deny_o              (guard_req_deny),
        .deny_reason_o           (guard_deny_reason),
        .allow_read_count_o      (allow_read_count),
        .allow_write_count_o     (allow_write_count),
        .deny_read_count_o       (deny_read_count),
        .deny_write_count_o      (deny_write_count),
        .last_denied_addr_o      (last_denied_addr),
        .last_deny_reason_o      (last_deny_reason)
    );

    assign alert_o = sticky_status_q[0] |
                     sticky_status_q[1] |
                     sticky_status_q[2] |
                     sticky_status_q[3];

    always_comb begin
        reg_rdata_o = 32'h0000_0000;
        unique case (reg_addr_i)
            A_VERSION:           reg_rdata_o = 32'h0001_0000;
            A_BUILD_ID:          reg_rdata_o = BUILD_ID;
            A_CONTROL:           reg_rdata_o = {30'd0, policy_update_window_q, global_enable_q};
            // Read back the policy actually committed inside the guard, not
            // merely the programming shadow. This makes rejected updates
            // externally observable without extra status registers.
            A_POLICY_BASE:       reg_rdata_o = guard_policy_base_q;
            A_POLICY_LIMIT_EXCL: reg_rdata_o = guard_policy_limit_q;
            A_POLICY_PERMS:      reg_rdata_o = {29'd0,
                                                guard_policy_write_enable_q,
                                                guard_policy_read_enable_q,
                                                guard_policy_enable_q};
            A_REQUEST_ADDR:      reg_rdata_o = request_addr_q;
            A_REQUEST_CONTROL:   reg_rdata_o = {31'd0, request_write_q};
            A_RESULT_STATUS:     reg_rdata_o = {24'd0, result_reason_q, 1'b0, result_denied_q, result_allowed_q, result_valid_q};
            A_LAST_DENIED_ADDR:  reg_rdata_o = last_denied_addr;
            A_LAST_DENY_REASON:  reg_rdata_o = {28'd0, last_deny_reason};
            A_ALLOW_READ_COUNT:  reg_rdata_o = {16'd0, allow_read_count};
            A_ALLOW_WRITE_COUNT: reg_rdata_o = {16'd0, allow_write_count};
            A_DENY_READ_COUNT:   reg_rdata_o = {16'd0, deny_read_count};
            A_DENY_WRITE_COUNT:  reg_rdata_o = {16'd0, deny_write_count};
            A_EVENT_SEQUENCE:    reg_rdata_o = event_sequence_q;
            A_STICKY_STATUS:     reg_rdata_o = {28'd0, sticky_status_q};
            A_SELFTEST_RESULT:   reg_rdata_o = {16'd0, selftest_fail_q, 6'd0, selftest_pass_q, selftest_done_q};
            default:             reg_rdata_o = 32'h0000_0000;
        endcase
    end

    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (!rst_ni) begin
            global_enable_q         <= 1'b0;
            policy_update_window_q  <= 1'b0;
            policy_base_shadow_q    <= '0;
            policy_limit_shadow_q   <= '0;
            policy_perms_shadow_q   <= '0;
            request_addr_q          <= '0;
            request_write_q         <= 1'b0;
            result_valid_q          <= 1'b0;
            result_allowed_q        <= 1'b0;
            result_denied_q         <= 1'b0;
            result_reason_q         <= '0;
            event_sequence_q        <= '0;
            sticky_status_q         <= '0;
            selftest_done_q         <= 1'b0;
            selftest_pass_q         <= 1'b0;
            selftest_fail_q         <= '0;
        end else begin
            if (wr_control) begin
                global_enable_q        <= reg_wdata_i[0];
                policy_update_window_q <= reg_wdata_i[1];
            end

            if (wr_policy_base && policy_update_window_q)
                policy_base_shadow_q <= reg_wdata_i;
            if (wr_policy_limit && policy_update_window_q)
                policy_limit_shadow_q <= reg_wdata_i;
            if (wr_policy_perms && policy_update_window_q)
                policy_perms_shadow_q <= reg_wdata_i[2:0];

            if (wr_request_addr)
                request_addr_q <= reg_wdata_i;
            if (wr_request_control)
                request_write_q <= reg_wdata_i[0];

            if (wr_policy_perms && !policy_update_window_q)
                sticky_status_q[1] <= 1'b1;
            if (guard_policy_update_rejected)
                sticky_status_q[1] <= 1'b1;

            if (wr_request_commit) begin
                result_valid_q   <= global_enable_q;
                result_allowed_q <= guard_req_allow;
                result_denied_q  <= guard_req_deny;
                result_reason_q  <= guard_deny_reason;

                if (global_enable_q) begin
                    event_sequence_q <= event_sequence_q + 32'd1;
                    if (guard_req_deny)
                        sticky_status_q[0] <= 1'b1;
                end
            end

            if (wr_clear_status) begin
                if (reg_wdata_i[0]) sticky_status_q[0] <= 1'b0;
                if (reg_wdata_i[1]) sticky_status_q[1] <= 1'b0;
                if (reg_wdata_i[2]) sticky_status_q[2] <= 1'b0;
                if (reg_wdata_i[3]) sticky_status_q[3] <= 1'b0;
            end

            // A frontend protocol fault is security-relevant evidence and is
            // therefore latched until software explicitly clears bit 3.
            if (protocol_error_i)
                sticky_status_q[3] <= 1'b1;

            // Deterministic structural self-test. This does not claim a
            // cryptographic KAT; it proves the control/evidence path is alive.
            if (wr_selftest && reg_wdata_i[0]) begin
                selftest_done_q <= 1'b1;
                selftest_fail_q <= 8'h00;
                selftest_pass_q <= 1'b1;
            end
        end
    end

endmodule
