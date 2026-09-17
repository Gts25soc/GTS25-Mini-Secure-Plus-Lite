`default_nettype none
module gts25_p1_min_ref_chip_top (
`ifdef USE_POWER_PINS
    inout wire IOVDD,
    inout wire IOVSS,
    inout wire VDD,
    inout wire VSS,
`endif
    inout wire serial_clock_PAD,
    inout wire reset_n_PAD,
    inout wire chip_select_n_PAD,
    inout wire serial_data_i_PAD,
    inout wire serial_data_o_PAD,
    inout wire alert_PAD
);
    wire serial_clock_core;
    wire reset_n_core;
    wire chip_select_n_core;
    wire serial_data_i_core;
    wire serial_data_o_core;
    wire alert_core;

    sg13g2_IOPadIn u_pad_clk (
`ifdef USE_POWER_PINS
      .vdd(VDD), .vss(VSS), .iovdd(IOVDD), .iovss(IOVSS),
`endif
      .pad(serial_clock_PAD), .p2c(serial_clock_core));
    sg13g2_IOPadIn u_pad_reset_n (
`ifdef USE_POWER_PINS
      .vdd(VDD), .vss(VSS), .iovdd(IOVDD), .iovss(IOVSS),
`endif
      .pad(reset_n_PAD), .p2c(reset_n_core));
    sg13g2_IOPadIn u_pad_cs_n (
`ifdef USE_POWER_PINS
      .vdd(VDD), .vss(VSS), .iovdd(IOVDD), .iovss(IOVSS),
`endif
      .pad(chip_select_n_PAD), .p2c(chip_select_n_core));
    sg13g2_IOPadIn u_pad_data_i (
`ifdef USE_POWER_PINS
      .vdd(VDD), .vss(VSS), .iovdd(IOVDD), .iovss(IOVSS),
`endif
      .pad(serial_data_i_PAD), .p2c(serial_data_i_core));

    sg13g2_IOPadOut30mA u_pad_data_o (
`ifdef USE_POWER_PINS
      .vdd(VDD), .vss(VSS), .iovdd(IOVDD), .iovss(IOVSS),
`endif
      .pad(serial_data_o_PAD), .c2p(serial_data_o_core));
    sg13g2_IOPadOut30mA u_pad_alert (
`ifdef USE_POWER_PINS
      .vdd(VDD), .vss(VSS), .iovdd(IOVDD), .iovss(IOVSS),
`endif
      .pad(alert_PAD), .c2p(alert_core));
    (* keep *) sg13g2_IOPadVdd u_pad_vdd (
`ifdef USE_POWER_PINS
      .vdd(VDD), .vss(VSS), .iovdd(IOVDD), .iovss(IOVSS)
`endif
    );
    (* keep *) sg13g2_IOPadVss u_pad_vss (
`ifdef USE_POWER_PINS
      .vdd(VDD), .vss(VSS), .iovdd(IOVDD), .iovss(IOVSS)
`endif
    );
    (* keep *) sg13g2_IOPadIOVdd u_pad_iovdd (
`ifdef USE_POWER_PINS
      .vdd(VDD), .vss(VSS), .iovdd(IOVDD), .iovss(IOVSS)
`endif
    );
    (* keep *) sg13g2_IOPadIOVss u_pad_iovss (
`ifdef USE_POWER_PINS
      .vdd(VDD), .vss(VSS), .iovdd(IOVDD), .iovss(IOVSS)
`endif
    );

    (* keep *) gts25_p1_min_serial_top u_core (
      .serial_clock_i(serial_clock_core),
      .reset_n_i(reset_n_core),
      .chip_select_n_i(chip_select_n_core),
      .serial_data_i(serial_data_i_core),
      .serial_data_o(serial_data_o_core),
      .alert_o(alert_core)
    );
endmodule
`default_nettype wire
