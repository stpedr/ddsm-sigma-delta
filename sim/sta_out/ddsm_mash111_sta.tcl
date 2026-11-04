read_liberty /home/msuchoa/.volare/volare/sky130/versions/0fe599b2afb6708d281543108caf8310912f54af/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib
read_verilog sim/sta_out/ddsm_mash111_sky130.v
link_design ddsm_mash111
create_clock -name clk -period 10.0 [get_ports clk]
set_input_delay -clock clk 0.0 [get_ports din*]
set_input_delay -clock clk 0.0 [get_ports en]
set_input_delay -clock clk 0.0 [get_ports rst_n]
set_output_delay -clock clk 0.0 [all_outputs]
report_checks -path_delay max -format full > sim/sta_out/ddsm_mash111_timing.rpt
report_power > sim/sta_out/ddsm_mash111_power.rpt
report_checks -path_delay max -endpoint_count 1
report_power
exit
