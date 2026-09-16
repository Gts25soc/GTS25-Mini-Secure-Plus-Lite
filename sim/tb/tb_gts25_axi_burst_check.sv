`timescale 1ns/1ps

module tb_gts25_axi_burst_check;
    logic policy_enable;
    logic policy_read_enable;
    logic policy_write_enable;
    logic [31:0] policy_base;
    logic [31:0] policy_limit_excl;
    logic req_valid;
    logic req_write;
    logic [31:0] req_addr;
    logic [7:0] req_len;
    logic [2:0] req_size;
    logic [1:0] req_burst;
    logic [5:0] req_atop;
    logic req_allow;
    logic req_deny;
    logic [3:0] deny_reason;
    integer pass_count;
    integer random_count;
    integer i;
    logic [15:0] lfsr;
    logic [31:0] aligned_addr;
    logic exp_allow_random;
    logic [3:0] exp_reason_random;

    gts25_axi_burst_check #(.AddrWidth(32), .DataWidth(32)) dut (
        .policy_enable_i(policy_enable),
        .policy_read_enable_i(policy_read_enable),
        .policy_write_enable_i(policy_write_enable),
        .policy_base_i(policy_base),
        .policy_limit_excl_i(policy_limit_excl),
        .req_valid_i(req_valid),
        .req_write_i(req_write),
        .req_addr_i(req_addr),
        .req_len_i(req_len),
        .req_size_i(req_size),
        .req_burst_i(req_burst),
        .req_atop_i(req_atop),
        .req_allow_o(req_allow),
        .req_deny_o(req_deny),
        .deny_reason_o(deny_reason)
    );

    task automatic defaults;
      begin
        policy_enable = 1'b1;
        policy_read_enable = 1'b1;
        policy_write_enable = 1'b1;
        policy_base = 32'h0000_1000;
        policy_limit_excl = 32'h0000_2000;
        req_valid = 1'b1;
        req_write = 1'b0;
        req_addr = 32'h0000_1100;
        req_len = 8'd0;
        req_size = 3'd2;
        req_burst = 2'b01;
        req_atop = 6'd0;
      end
    endtask

    task automatic check_case(
      input string name,
      input logic exp_allow,
      input logic exp_deny,
      input logic [3:0] exp_reason
    );
      begin
        #1;
        if (req_allow !== exp_allow || req_deny !== exp_deny ||
            deny_reason !== exp_reason) begin
          $display("%s got allow=%0b deny=%0b reason=%h exp=%0b/%0b/%h",
                   name, req_allow, req_deny, deny_reason,
                   exp_allow, exp_deny, exp_reason);
          $fatal(1, "%s", name);
        end
        pass_count = pass_count + 1;
        $display("%s=PASSED", name);
      end
    endtask

    initial begin
      pass_count = 0;
      random_count = 0;

      defaults(); req_valid = 1'b0;
      check_case("B04C01_IDLE_NO_DECISION", 1'b0, 1'b0, 4'h0);
      defaults(); check_case("B04C02_ALLOWED_READ", 1'b1, 1'b0, 4'h0);
      defaults(); policy_enable = 1'b0;
      check_case("B04C03_POLICY_DISABLED", 1'b0, 1'b1, 4'h1);
      defaults(); policy_limit_excl = policy_base;
      check_case("B04C04_POLICY_INVALID", 1'b0, 1'b1, 4'h2);
      defaults(); req_burst = 2'b10;
      check_case("B04C05_BURST_UNSUPPORTED", 1'b0, 1'b1, 4'h5);
      defaults(); req_atop = 6'h01;
      check_case("B04C06_ATOP_UNSUPPORTED", 1'b0, 1'b1, 4'h6);
      defaults(); req_size = 3'd3;
      check_case("B04C07_SIZE_UNSUPPORTED", 1'b0, 1'b1, 4'h7);
      defaults(); policy_read_enable = 1'b0;
      check_case("B04C08_READ_PERMISSION", 1'b0, 1'b1, 4'h3);
      defaults(); req_write = 1'b1; policy_write_enable = 1'b0;
      check_case("B04C09_WRITE_PERMISSION", 1'b0, 1'b1, 4'h4);

      defaults();
      policy_base = 32'h0000_0000;
      policy_limit_excl = 32'hFFFF_FFFF;
      req_addr = 32'hFFFF_FFFC;
      req_len = 8'd1;
      check_case("B04C10_ADDRESS_OVERFLOW", 1'b0, 1'b1, 4'h8);

      defaults(); req_addr = 32'h0000_0FFC;
      check_case("B04C11_BELOW_BASE", 1'b0, 1'b1, 4'h9);
      defaults(); req_addr = 32'h0000_2000;
      check_case("B04C12_ABOVE_LIMIT", 1'b0, 1'b1, 4'hA);
      defaults(); req_addr = 32'h0000_1FFC;
      check_case("B04C13_LAST_WORD_INSIDE", 1'b1, 1'b0, 4'h0);
      defaults(); req_burst = 2'b00; req_len = 8'hFF;
      check_case("B04C14_FIXED_BURST_SINGLE_FOOTPRINT", 1'b1, 1'b0, 4'h0);
      defaults(); req_addr = 32'h0000_1FFC; req_len = 8'd1;
      check_case("B04C15_INCREMENT_CROSSES_LIMIT", 1'b0, 1'b1, 4'hA);

      // Deterministic pseudo-random boundary campaign for the simplified P1
      // single-word request profile. The expectation logic below is independent
      // of the DUT implementation and checks 512 addresses around both limits.
      defaults();
      lfsr = 16'hACE1;
      for (i = 0; i < 512; i = i + 1) begin
        lfsr = (lfsr >> 1) ^ ((lfsr[0]) ? 16'hB400 : 16'h0000);
        req_addr = 32'h0000_0F00 + (lfsr % 16'h1200);
        req_write = lfsr[8];
        aligned_addr = req_addr & 32'hFFFF_FFFC;

        exp_allow_random = 1'b0;
        exp_reason_random = 4'h0;
        if (req_addr < 32'h0000_1000)
          exp_reason_random = 4'h9;
        else if ((aligned_addr + 32'd3) >= 32'h0000_2000)
          exp_reason_random = 4'hA;
        else
          exp_allow_random = 1'b1;

        #1;
        if (req_allow !== exp_allow_random ||
            req_deny !== !exp_allow_random ||
            deny_reason !== exp_reason_random) begin
          $display("B04_RANDOM_MISMATCH i=%0d addr=%08x write=%0b got=%0b/%0b/%h exp=%0b/%0b/%h",
                   i, req_addr, req_write, req_allow, req_deny, deny_reason,
                   exp_allow_random, !exp_allow_random, exp_reason_random);
          $fatal(1, "B04_RANDOM_BOUNDARY");
        end
        random_count = random_count + 1;
      end

      $display("B04_BURST_CHECK_PASS_COUNT=%0d", pass_count);
      $display("B04_RANDOM_BOUNDARY_CASES=%0d", random_count);
      $display("B04_RANDOM_BOUNDARY=PASS");
      $display("B04_BURST_CHECK_REGRESSION=PASS");
      $finish;
    end
endmodule
