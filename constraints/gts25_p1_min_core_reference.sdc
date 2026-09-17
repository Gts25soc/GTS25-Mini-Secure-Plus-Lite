# B06 core-only reference STA constraints.
# 100 ns is a characterization period, not a product frequency commitment.
create_clock -name serial_clock -period 100.000 [get_ports serial_clock_i]

# Explicitly constrain every non-clock top-level port so check_setup can audit coverage.
set_input_delay -clock serial_clock 0.000 [get_ports {chip_select_n_i serial_data_i reset_n_i}]
set_output_delay -clock serial_clock 0.000 [get_ports {serial_data_o alert_o}]

# B06 measures the internal sequential core ceiling only. External controller,
# pad, package and board budgets are intentionally deferred to later physical/provider gates.
set_false_path -from [get_ports {chip_select_n_i serial_data_i reset_n_i}]
set_false_path -to [get_ports {serial_data_o alert_o}]
