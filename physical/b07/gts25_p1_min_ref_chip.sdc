current_design $::env(DESIGN_NAME)
set_units -time ns

set clock_port [lindex $::env(CLOCK_PORT) 0]
if {$::env(CLOCK_PORT) == $::env(CLOCK_NET)} {
  set clock_obj [get_ports $clock_port]
} else {
  set clock_obj [get_pins [lindex $::env(CLOCK_NET) 0]]
}
create_clock {*}$clock_obj -name $clock_port -period $::env(CLOCK_PERIOD)
set clocks [get_clocks $clock_port]

set input_delay_value [expr $::env(CLOCK_PERIOD) * $::env(IO_DELAY_CONSTRAINT) / 100]
set output_delay_value [expr $::env(CLOCK_PERIOD) * $::env(IO_DELAY_CONSTRAINT) / 100]

set input_ports [get_ports {
  reset_n_PAD
  chip_select_n_PAD
  serial_data_i_PAD
}]
set_input_delay -min 0 -clock $clocks $input_ports
set_input_delay -max $input_delay_value -clock $clocks $input_ports

set output_ports [get_ports {
  serial_data_o_PAD
  alert_PAD
}]
set_output_delay -min 0 -clock $clocks $output_ports
set_output_delay -max $output_delay_value -clock $clocks $output_ports
set_max_fanout $::env(MAX_FANOUT_CONSTRAINT) [current_design]
if {[info exists ::env(MAX_TRANSITION_CONSTRAINT)]} {
  set_max_transition $::env(MAX_TRANSITION_CONSTRAINT) [current_design]
}
if {[info exists ::env(MAX_CAPACITANCE_CONSTRAINT)]} {
  set_max_capacitance $::env(MAX_CAPACITANCE_CONSTRAINT) [current_design]
}

set cap_load [expr $::env(OUTPUT_CAP_LOAD) / 1000.0]
set_load $cap_load [all_outputs]
set_clock_uncertainty $::env(CLOCK_UNCERTAINTY_CONSTRAINT) $clocks
set_clock_transition $::env(CLOCK_TRANSITION_CONSTRAINT) $clocks
set_timing_derate -early [expr 1-($::env(TIME_DERATING_CONSTRAINT) / 100.0)]
set_timing_derate -late [expr 1+($::env(TIME_DERATING_CONSTRAINT) / 100.0)]

if {[info exists ::env(OPENLANE_SDC_IDEAL_CLOCKS)] && $::env(OPENLANE_SDC_IDEAL_CLOCKS)} {
  unset_propagated_clock [all_clocks]
} else {
  set_propagated_clock [all_clocks]
}
