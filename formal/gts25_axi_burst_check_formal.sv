`timescale 1ns/1ps

module gts25_axi_burst_check_formal;
    (* anyconst *) logic        policy_enable;
    (* anyconst *) logic        policy_read_enable;
    (* anyconst *) logic        policy_write_enable;
    (* anyconst *) logic [31:0] policy_base;
    (* anyconst *) logic [31:0] policy_limit_excl;
    (* anyconst *) logic        req_valid;
    (* anyconst *) logic        req_write;
    (* anyconst *) logic [31:0] req_addr;
    (* anyconst *) logic [7:0]  req_len;
    (* anyconst *) logic [2:0]  req_size;
    (* anyconst *) logic [1:0]  req_burst;
    (* anyconst *) logic [5:0]  req_atop;

    logic req_allow;
    logic req_deny;
    logic [3:0] deny_reason;

    gts25_axi_burst_check #(
        .AddrWidth (32),
        .DataWidth (32)
    ) dut (
        .policy_enable_i       (policy_enable),
        .policy_read_enable_i  (policy_read_enable),
        .policy_write_enable_i (policy_write_enable),
        .policy_base_i         (policy_base),
        .policy_limit_excl_i   (policy_limit_excl),
        .req_valid_i           (req_valid),
        .req_write_i           (req_write),
        .req_addr_i            (req_addr),
        .req_len_i             (req_len),
        .req_size_i            (req_size),
        .req_burst_i           (req_burst),
        .req_atop_i            (req_atop),
        .req_allow_o           (req_allow),
        .req_deny_o            (req_deny),
        .deny_reason_o         (deny_reason)
    );

    always_comb begin
        // Safety partition: a request can never be simultaneously allowed
        // and denied.
        assert (!(req_allow && req_deny));

        // Inactive requests must not emit a decision or stale reason.
        if (!req_valid) begin
            assert (!req_allow);
            assert (!req_deny);
            assert (deny_reason == 4'h0);
        end

        // Every active request is deterministically partitioned into exactly
        // one decision class.
        if (req_valid)
            assert (req_allow ^ req_deny);

        if (req_allow)
            assert (deny_reason == 4'h0);

        if (req_deny)
            assert (deny_reason != 4'h0);

        // Priority properties for the first two policy-level failures.
        if (req_valid && !policy_enable) begin
            assert (req_deny);
            assert (deny_reason == 4'h1);
        end

        if (req_valid && policy_enable &&
            (policy_base >= policy_limit_excl)) begin
            assert (req_deny);
            assert (deny_reason == 4'h2);
        end
    end
endmodule
