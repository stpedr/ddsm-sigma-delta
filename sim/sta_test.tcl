read_liberty /home/msuchoa/.volare/volare/sky130/versions/0fe599b2afb6708d281543108caf8310912f54af/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib
read_verilog sim/ddsm1_sky130.v
link_design ddsm1
create_clock -name clk -period 10 [get_ports clk]
set_input_delay -clock clk 0 [get_ports {din* en rst_n}]
set_output_delay -clock clk 0 [get_ports {dout ovf}]
report_checks -path_delay max -format full
report_power
exit
