`timescale 1ns/1ps

module tb_gts25_p1_min_core_lifecycle;
    logic clk_i = 1'b0;
    logic rst_ni = 1'b0;
    logic reg_valid_i;
    logic reg_write_i;
    logic [15:0] reg_addr_i;
    logic [31:0] reg_wdata_i;
    logic [31:0] reg_rdata_o;
    logic reg_ready_o;
    logic protocol_error_i;
    logic alert_o;
    integer pass_count = 0;

    gts25_p1_min_core #(.BUILD_ID(32'hB04C_0001)) dut (.*);

    always #5 clk_i = ~clk_i;

    task automatic tick;
      @(posedge clk_i); #1;
    endtask

    task automatic fail(input string msg);
      begin $display("B04_CORE_FAILURE=%s", msg); $fatal(1, "%s", msg); end
    endtask

    task automatic pass(input string name);
      begin pass_count = pass_count + 1; $display("%s=PASSED", name); end
    endtask

    task automatic wr(input logic [15:0] a, input logic [31:0] d);
      begin
        reg_valid_i = 1'b1; reg_write_i = 1'b1;
        reg_addr_i = a; reg_wdata_i = d; tick();
        reg_valid_i = 1'b0; reg_write_i = 1'b0; reg_wdata_i = '0; tick();
      end
    endtask

    task automatic rd(input logic [15:0] a, output logic [31:0] d);
      begin
        reg_valid_i = 1'b1; reg_write_i = 1'b0; reg_addr_i = a;
        #1; d = reg_rdata_o; tick();
        reg_valid_i = 1'b0; tick();
      end
    endtask

    task automatic expect32(input string name, input logic [31:0] got, input logic [31:0] exp);
      begin
        if (got !== exp) begin
          $display("%s got=%08x exp=%08x", name, got, exp);
          fail(name);
        end
        pass(name);
      end
    endtask

    task automatic program_policy(
      input logic [31:0] base,
      input logic [31:0] limit_excl,
      input logic [2:0] perms
    );
      begin
        wr(16'h0008, 32'h0000_0003); // global enable + update window
        wr(16'h0010, base);
        wr(16'h0014, limit_excl);
        wr(16'h0018, {29'd0, perms});
        wr(16'h0008, 32'h0000_0001); // global enable, close update window
      end
    endtask

    task automatic request(
      input logic [31:0] addr,
      input logic is_write
    );
      begin
        wr(16'h0020, addr);
        wr(16'h0024, {31'd0, is_write});
        wr(16'h0028, 32'h0000_0001);
      end
    endtask

    task automatic expect_result(
      input string name,
      input logic valid,
      input logic allowed,
      input logic denied,
      input logic [3:0] reason
    );
      logic [31:0] value;
      begin
        rd(16'h002c, value);
        if (value[0] !== valid || value[1] !== allowed ||
            value[2] !== denied || value[7:4] !== reason) begin
          $display("%s result=%08x exp v/a/d/r=%0b/%0b/%0b/%h",
                   name, value, valid, allowed, denied, reason);
          fail(name);
        end
        pass(name);
      end
    endtask

    logic [31:0] r;
    logic [31:0] event_before;
    logic [31:0] deny_before;

    initial begin
      reg_valid_i = 1'b0;
      reg_write_i = 1'b0;
      reg_addr_i = '0;
      reg_wdata_i = '0;
      protocol_error_i = 1'b0;

      repeat (3) tick();
      rst_ni = 1'b1;
      tick();

      rd(16'h00FC, r); expect32("B04L01_UNKNOWN_READ_ZERO", r, 32'h0);
      wr(16'h0000, 32'hDEAD_BEEF);
      rd(16'h0000, r); expect32("B04L02_RO_VERSION_IMMUTABLE", r, 32'h0001_0000);

      // Global disable must suppress event/counter updates and result validity.
      wr(16'h0020, 32'h0000_1100);
      wr(16'h0028, 32'h1);
      expect_result("B04L03_DISABLED_COMMIT_NOT_VALID", 1'b0, 1'b0, 1'b0, 4'h0);
      rd(16'h0050, r); expect32("B04L04_DISABLED_COMMIT_NO_EVENT", r, 32'h0);
      rd(16'h0048, r); expect32("B04L05_DISABLED_COMMIT_NO_DENY_COUNT", r, 32'h0);

      // Policy disabled is a real denied transaction once global execution is enabled.
      program_policy(32'h1000, 32'h2000, 3'b000);
      request(32'h1100, 1'b0);
      expect_result("B04L06_POLICY_DISABLED", 1'b1, 1'b0, 1'b1, 4'h1);
      wr(16'h0058, 32'h0000_0001);

      // Invalid range has the next policy priority.
      program_policy(32'h2000, 32'h2000, 3'b111);
      request(32'h2000, 1'b0);
      expect_result("B04L07_POLICY_INVALID", 1'b1, 1'b0, 1'b1, 4'h2);
      wr(16'h0058, 32'h0000_0001);

      program_policy(32'h1000, 32'h2000, 3'b101); // enable + write, no read
      request(32'h1100, 1'b0);
      expect_result("B04L08_READ_PERMISSION", 1'b1, 1'b0, 1'b1, 4'h3);
      wr(16'h0058, 32'h0000_0001);

      program_policy(32'h1000, 32'h2000, 3'b011); // enable + read, no write
      request(32'h1100, 1'b1);
      expect_result("B04L09_WRITE_PERMISSION", 1'b1, 1'b0, 1'b1, 4'h4);
      wr(16'h0058, 32'h0000_0001);

      program_policy(32'h1000, 32'h2000, 3'b111);
      request(32'h2000, 1'b0);
      expect_result("B04L10_ABOVE_LIMIT", 1'b1, 1'b0, 1'b1, 4'hA);

      request(32'h1FFC, 1'b0);
      expect_result("B04L11_BOUNDARY_ALLOW", 1'b1, 1'b1, 1'b0, 4'h0);

      // Closing the update window must reject a permission write and leave the
      // active guard policy unchanged.
      wr(16'h0018, 32'h0000_0001);
      rd(16'h0054, r);
      if ((r & 32'h3) !== 32'h3) fail("B04L12_COMBINED_STICKY_BITS");
      pass("B04L12_COMBINED_STICKY_BITS");
      rd(16'h0018, r); expect32("B04L13_REJECTED_POLICY_UNCHANGED", r, 32'h7);

      rd(16'h0050, event_before);
      rd(16'h0048, deny_before);
      wr(16'h0058, 32'h0000_0001); // clear deny_seen only
      rd(16'h0054, r);
      if (r[0] !== 1'b0 || r[1] !== 1'b1) fail("B04L14_SELECTIVE_W1C");
      pass("B04L14_SELECTIVE_W1C");
      rd(16'h0050, r); expect32("B04L15_W1C_PRESERVES_EVENT", r, event_before);
      rd(16'h0048, r); expect32("B04L16_W1C_PRESERVES_DENY_COUNT", r, deny_before);
      wr(16'h0058, 32'h0000_0002);

      // If clear and a new protocol fault happen together, new evidence wins.
      protocol_error_i = 1'b1;
      reg_valid_i = 1'b1; reg_write_i = 1'b1;
      reg_addr_i = 16'h0058; reg_wdata_i = 32'h0000_0008;
      tick();
      protocol_error_i = 1'b0;
      reg_valid_i = 1'b0; reg_write_i = 1'b0; reg_wdata_i = '0;
      tick();
      rd(16'h0054, r);
      if (r[3] !== 1'b1) fail("B04L17_NEW_PROTOCOL_ERROR_WINS_CLEAR");
      pass("B04L17_NEW_PROTOCOL_ERROR_WINS_CLEAR");
      wr(16'h0058, 32'h0000_0008);

      wr(16'h0060, 32'h1);
      rd(16'h0064, r);
      if (!(r[0] && r[1] && r[15:8] == 8'h00)) fail("B04L18_SELFTEST");
      pass("B04L18_SELFTEST");

      $display("B04_CORE_LIFECYCLE_PASS_COUNT=%0d", pass_count);
      $display("B04_CORE_LIFECYCLE=PASS");
      $finish;
    end
endmodule
