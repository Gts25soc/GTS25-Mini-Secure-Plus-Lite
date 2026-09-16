`timescale 1ns/1ps

module tb_gts25_p1_min_top;
    logic clk_i = 1'b0;
    logic rst_ni = 1'b0;
    logic reg_valid_i;
    logic reg_write_i;
    logic [15:0] reg_addr_i;
    logic [31:0] reg_wdata_i;
    logic [31:0] reg_rdata_o;
    logic reg_ready_o;
    logic alert_o;

    integer pass_count = 0;

    gts25_p1_min_top #(.BUILD_ID(32'h25A1_0001)) dut (.*);

    always #5 clk_i = ~clk_i;

    task automatic tick;
        @(posedge clk_i); #1;
    endtask

    task automatic fail(input string msg);
        $display("P1_MIN_TEST_FAILURE=%s", msg);
        $fatal(1, "%s", msg);
    endtask

    task automatic wr(input logic [15:0] a, input logic [31:0] d);
        reg_valid_i = 1'b1;
        reg_write_i = 1'b1;
        reg_addr_i = a;
        reg_wdata_i = d;
        tick();
        reg_valid_i = 1'b0;
        reg_write_i = 1'b0;
        reg_wdata_i = '0;
        tick();
    endtask

    task automatic rd(input logic [15:0] a, output logic [31:0] d);
        reg_valid_i = 1'b1;
        reg_write_i = 1'b0;
        reg_addr_i = a;
        #1;
        d = reg_rdata_o;
        tick();
        reg_valid_i = 1'b0;
        tick();
    endtask

    task automatic expect32(input string name, input logic [31:0] got, input logic [31:0] exp);
        if (got !== exp) begin
            $display("%s got=%08x exp=%08x", name, got, exp);
            fail(name);
        end
        pass_count++;
        $display("%s=PASSED", name);
    endtask

    logic [31:0] r;

    initial begin
        reg_valid_i = 1'b0;
        reg_write_i = 1'b0;
        reg_addr_i = '0;
        reg_wdata_i = '0;

        repeat (3) tick();
        rst_ni = 1'b1;
        tick();

        rd(16'h0000, r); expect32("T01_VERSION", r, 32'h0001_0000);
        rd(16'h0004, r); expect32("T02_BUILD_ID", r, 32'h25A1_0001);
        wr(16'h0008, 32'h0000_0003);
        wr(16'h0010, 32'h0000_1000);
        wr(16'h0014, 32'h0000_2000);
        wr(16'h0018, 32'h0000_0007);
        wr(16'h0008, 32'h0000_0001);
        wr(16'h0020, 32'h0000_1100);
        wr(16'h0024, 32'h0000_0000);
        wr(16'h0028, 32'h0000_0001);
        rd(16'h002c, r);
        if (!(r[0] && r[1] && !r[2] && r[7:4] == 4'h0)) fail("T03_ALLOWED_READ");
        pass_count++; $display("T03_ALLOWED_READ=PASSED");
        wr(16'h0020, 32'h0000_0ffc);
        wr(16'h0028, 32'h0000_0001);
        rd(16'h002c, r);
        if (!(r[0] && !r[1] && r[2] && r[7:4] == 4'h9)) fail("T04_DENY_BELOW_BASE");
        pass_count++; $display("T04_DENY_BELOW_BASE=PASSED");
        rd(16'h0030, r); expect32("T05_LAST_DENIED_ADDR", r, 32'h0000_0ffc);
        rd(16'h0050, r); expect32("T06_EVENT_SEQUENCE", r, 32'h0000_0002);
        rd(16'h0054, r);
        if (!r[0] || !alert_o) fail("T07_STICKY_ALERT");
        pass_count++; $display("T07_STICKY_ALERT=PASSED");
        wr(16'h0058, 32'h0000_0001);
        rd(16'h0054, r); expect32("T08_CLEAR_STICKY", r, 32'h0000_0000);
        if (alert_o) fail("T08B_ALERT_NOT_CLEARED");
        wr(16'h0018, 32'h0000_0001);
        rd(16'h0054, r);
        if (!r[1] || !alert_o) fail("T09_POLICY_UPDATE_REJECTED");
        pass_count++; $display("T09_POLICY_UPDATE_REJECTED=PASSED");
        wr(16'h0060, 32'h0000_0001);
        rd(16'h0064, r);
        if (!(r[0] && r[1] && r[15:8] == 8'h00)) fail("T10_SELFTEST");
        pass_count++; $display("T10_SELFTEST=PASSED");
        $display("P1_MIN_PASS_COUNT=%0d", pass_count);
        $display("P1_MIN_REGRESSION=PASS");
        $finish;
    end
endmodule
