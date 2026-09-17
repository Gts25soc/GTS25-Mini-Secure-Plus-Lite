set out $env(B06_OUT)
set root $env(B06_ROOT)
set top gts25_p1_min_serial_top
set lib "$out/b05_replay/pdk/sg13g2_stdcell_typ_1p20V_25C.lib"
set netlist "$out/b05_replay/ihp_sg13g2_typ_netlist.v"
set sdc "$root/constraints/gts25_p1_min_core_reference.sdc"

proc save_report {path text} {
  set fh [open $path w]
  puts -nonewline $fh $text
  close $fh
}

read_liberty $lib
read_verilog $netlist
if {![link_design -no_black_boxes $top]} {
  puts "B06_LINK_DESIGN=FAIL"
  exit 2
}
puts "B06_LINK_DESIGN=PASS"
read_sdc $sdc

with_output_to_variable rpt { report_units }
save_report "$out/units.rpt" $rpt
with_output_to_variable rpt { report_clock_properties }
save_report "$out/clock_properties.rpt" $rpt
set setup_ok [check_setup]
with_output_to_variable rpt { check_setup -verbose }
if {[string trim $rpt] eq ""} {
  set rpt "B06_CHECK_SETUP_NO_ISSUES\n"
}
save_report "$out/check_setup.rpt" $rpt
if {!$setup_ok} {
  puts "B06_CHECK_SETUP=FAIL"
  exit 3
}
puts "B06_CHECK_SETUP=PASS"

with_output_to_variable rpt {
  report_checks -path_delay max -group_path_count 20 -endpoint_path_count 1 -sort_by_slack -format full_clock_expanded -fields {slew capacitance fanout input_pin net}
}
save_report "$out/setup_paths.rpt" $rpt
with_output_to_variable rpt {
  report_checks -path_delay min -group_path_count 20 -endpoint_path_count 1 -sort_by_slack -format full_clock_expanded -fields {slew capacitance fanout input_pin net}
}
save_report "$out/hold_paths.rpt" $rpt
with_output_to_variable rpt {
  report_checks -unconstrained -path_delay min_max -group_path_count 50 -format summary
}
save_report "$out/unconstrained_paths.rpt" $rpt
with_output_to_variable rpt { report_worst_slack -max -digits 6 }
save_report "$out/worst_setup_slack.rpt" $rpt
with_output_to_variable rpt { report_worst_slack -min -digits 6 }
save_report "$out/worst_hold_slack.rpt" $rpt
with_output_to_variable rpt { report_wns -max -digits 6 }
save_report "$out/wns_setup.rpt" $rpt
with_output_to_variable rpt { report_wns -min -digits 6 }
save_report "$out/wns_hold.rpt" $rpt
with_output_to_variable rpt { report_tns -max -digits 6 }
save_report "$out/tns_setup.rpt" $rpt
with_output_to_variable rpt { report_tns -min -digits 6 }
save_report "$out/tns_hold.rpt" $rpt
with_output_to_variable rpt {
  report_check_types -violators -verbose -max_delay -min_delay -recovery -removal -min_pulse_width -min_period
}
save_report "$out/timing_violators.rpt" $rpt

puts "B06_REFERENCE_STA=PASS"
exit 0
