`timescale 1ns/1ps
module tb_gts25_p1_min_serial_top;
    logic sclk, rst_n, cs_n, mosi;
    logic miso, alert;
    integer pass_count;
    localparam logic [7:0] OP_READ  = 8'h01;
    localparam logic [7:0] OP_WRITE = 8'h02;

    gts25_p1_min_serial_top #(.BUILD_ID(32'hA5A5_0001)) dut (
        .serial_clock_i(sclk), .reset_n_i(rst_n), .chip_select_n_i(cs_n),
        .serial_data_i(mosi), .serial_data_o(miso), .alert_o(alert)
    );

    always #5 sclk = ~sclk;

    task automatic fail(input string msg);
      begin $display("SERIAL_TEST_FAILURE=%s", msg); $fatal(1, "%s", msg); end
    endtask

    task automatic pass(input string name);
      begin
        pass_count = pass_count + 1;
        $display("%s=PASSED", name);
      end
    endtask

    task automatic tx_bit(input logic b);
      begin @(negedge sclk); mosi = b; @(posedge sclk); #1; end
    endtask

    task automatic serial_write(input logic [15:0] addr, input logic [31:0] data);
      integer i;
      begin
        @(posedge sclk); #1; cs_n = 1'b0;
        for (i=7;i>=0;i=i-1) tx_bit(OP_WRITE[i]);
        for (i=15;i>=0;i=i-1) tx_bit(addr[i]);
        for (i=31;i>=0;i=i-1) tx_bit(data[i]);
        @(negedge sclk); cs_n = 1'b1; mosi = 1'b0;
        @(posedge sclk); #1;
      end
    endtask

    task automatic serial_write_hold_cs(
      input logic [15:0] addr,
      input logic [31:0] data,
      input integer extra_clocks
    );
      integer i;
      begin
        @(posedge sclk); #1; cs_n = 1'b0;
        for (i=7;i>=0;i=i-1) tx_bit(OP_WRITE[i]);
        for (i=15;i>=0;i=i-1) tx_bit(addr[i]);
        for (i=31;i>=0;i=i-1) tx_bit(data[i]);
        repeat (extra_clocks) begin
          @(negedge sclk); mosi = ~mosi;
          @(posedge sclk); #1;
        end
        @(negedge sclk); cs_n = 1'b1; mosi = 1'b0;
        @(posedge sclk); #1;
      end
    endtask

    task automatic serial_read(input logic [15:0] addr, output logic [31:0] data);
      integer i;
      begin
        data = '0;
        @(posedge sclk); #1; cs_n = 1'b0;
        for (i=7;i>=0;i=i-1) tx_bit(OP_READ[i]);
        for (i=15;i>=0;i=i-1) tx_bit(addr[i]);
        for (i=31;i>=0;i=i-1) begin
          @(negedge sclk); mosi = 1'b0;
          @(posedge sclk); #1; data[i] = miso;
        end
        @(negedge sclk); cs_n = 1'b1; mosi = 1'b0;
        @(posedge sclk); #1;
      end
    endtask

    task automatic serial_invalid_opcode(input logic [7:0] opcode);
      integer i;
      begin
        @(posedge sclk); #1; cs_n = 1'b0;
        for (i=7;i>=0;i=i-1) tx_bit(opcode[i]);
        // Once the opcode is rejected, further clocks must remain inert.
        repeat (4) tx_bit(1'b1);
        @(negedge sclk); cs_n = 1'b1; mosi = 1'b0;
        repeat (2) begin @(posedge sclk); #1; end
      end
    endtask

    task automatic serial_abort_partial_write;
      integer i;
      begin
        @(posedge sclk); #1; cs_n = 1'b0;
        for (i=7;i>=0;i=i-1) tx_bit(OP_WRITE[i]);
        for (i=15;i>=12;i=i-1) tx_bit(1'b0);
        @(negedge sclk); cs_n = 1'b1; mosi = 1'b0;
        // First edge detects the abort; second edge latches the error in core.
        repeat (2) begin @(posedge sclk); #1; end
      end
    endtask

    task automatic reset_mid_frame;
      integer i;
      begin
        @(posedge sclk); #1; cs_n = 1'b0;
        for (i=7;i>=4;i=i-1) tx_bit(OP_WRITE[i]);
        @(negedge sclk);
        rst_n = 1'b0;
        cs_n  = 1'b1;
        mosi  = 1'b0;
        repeat (2) @(posedge sclk);
        @(negedge sclk); rst_n = 1'b1;
        repeat (2) @(posedge sclk);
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

    logic [31:0] rdata;
    initial begin
      sclk = 0; rst_n = 0; cs_n = 1; mosi = 0; pass_count = 0;
      repeat (4) @(posedge sclk);
      rst_n = 1;
      repeat (2) @(posedge sclk);

      serial_read(16'h0000, rdata); expect32("S01_VERSION", rdata, 32'h0001_0000);
      serial_read(16'h0004, rdata); expect32("S02_BUILD_ID", rdata, 32'hA5A5_0001);
      serial_write(16'h0008, 32'h0000_0003);
      serial_write(16'h0010, 32'h0000_1000);
      serial_write(16'h0014, 32'h0000_2000);
      serial_write(16'h0018, 32'h0000_0007);
      serial_write(16'h0020, 32'h0000_1100);
      serial_write(16'h0024, 32'h0000_0000);
      serial_write(16'h0028, 32'h0000_0001);
      serial_read(16'h002C, rdata);
      if ((rdata & 32'h0000_0007) !== 32'h0000_0003) fail("S03_ALLOWED_READ");
      pass("S03_ALLOWED_READ");

      serial_write(16'h0020, 32'h0000_0FFC);
      serial_write(16'h0028, 32'h0000_0001);
      serial_read(16'h002C, rdata);
      if ((rdata & 32'h0000_00F7) !== 32'h0000_0095) fail("S04_DENY_BELOW_BASE");
      pass("S04_DENY_BELOW_BASE");

      if (alert !== 1'b1) fail("S05_ALERT");
      pass("S05_ALERT");
      serial_read(16'h0030, rdata); expect32("S06_LAST_DENIED_ADDR", rdata, 32'h0000_0FFC);
      serial_read(16'h0050, rdata); expect32("S07_EVENT_SEQUENCE", rdata, 32'h0000_0002);
      serial_write(16'h0058, 32'h0000_0001);
      if (alert !== 1'b0) fail("S08_CLEAR_ALERT");
      pass("S08_CLEAR_ALERT");

      // The 56th write bit must cause exactly one register transaction even
      // if the host incorrectly leaves chip select asserted for more clocks.
      serial_write(16'h0020, 32'h0000_1100);
      serial_write_hold_cs(16'h0028, 32'h0000_0001, 4);
      serial_read(16'h0050, rdata);
      expect32("S09_SINGLE_COMMIT_WITH_CS_HELD", rdata, 32'h0000_0003);

      // Invalid opcode is a no-op at the register interface and becomes
      // sticky protocol evidence at STICKY_STATUS[3].
      serial_invalid_opcode(8'h7F);
      serial_read(16'h0054, rdata);
      if ((rdata & 32'h0000_0008) != 32'h0000_0008) fail("S10_INVALID_OPCODE_STICKY");
      pass("S10_INVALID_OPCODE_STICKY");
      if (alert !== 1'b1) fail("S11_INVALID_OPCODE_ALERT");
      pass("S11_INVALID_OPCODE_ALERT");
      serial_write(16'h0058, 32'h0000_0008);
      if (alert !== 1'b0) fail("S11B_CLEAR_PROTOCOL_ALERT");

      // Releasing CS in the middle of a frame is deterministic: no write is
      // committed and protocol_error becomes sticky evidence.
      serial_abort_partial_write();
      serial_read(16'h0054, rdata);
      if ((rdata & 32'h0000_0008) != 32'h0000_0008) fail("S12_ABORTED_FRAME_STICKY");
      pass("S12_ABORTED_FRAME_STICKY");
      serial_write(16'h0058, 32'h0000_0008);

      // Asserting reset in the middle of a frame must synchronously recover
      // the externally observed protocol state after reset is released.
      reset_mid_frame();
      serial_read(16'h0000, rdata);
      expect32("S13_RESET_RECOVERY_VERSION", rdata, 32'h0001_0000);
      serial_read(16'h0054, rdata);
      expect32("S14_RESET_CLEARS_STICKY", rdata, 32'h0000_0000);

      $display("P1_MIN_SERIAL_PASS_COUNT=%0d", pass_count);
      $display("P1_MIN_SERIAL_HARDENING=PASS");
      $display("P1_MIN_SERIAL_REGRESSION=PASS");
      $finish;
    end
endmodule
