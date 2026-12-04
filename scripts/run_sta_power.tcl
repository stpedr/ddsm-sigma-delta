# run_sta_power.tcl — Avaliacao de potencia dinamica no OpenSTA com VCD nativo
# Variaveis de ambiente esperadas:
#   LIB_FILE, NETLIST_FILE, TOP_MODULE, VCD_FILE, VCD_SCOPE, REPORT_FILE

set lib_file    $::env(LIB_FILE)
set netlist     $::env(NETLIST_FILE)
set top_mod     $::env(TOP_MODULE)
set vcd_file    $::env(VCD_FILE)
set vcd_scope   $::env(VCD_SCOPE)
set rpt_file    $::env(REPORT_FILE)

read_liberty $lib_file
read_verilog $netlist
link_design $top_mod

create_clock -name clk -period 10.0 [get_ports clk]
set_input_delay  -clock clk 0.0 [get_ports din*]
set_input_delay  -clock clk 0.0 [get_ports en]
set_input_delay  -clock clk 0.0 [get_ports rst_n]
set_output_delay -clock clk 0.0 [all_outputs]

puts "=== READING VCD: $vcd_file (scope: $vcd_scope) ==="
read_vcd -scope $vcd_scope $vcd_file

puts "=== DYNAMIC POWER WITH VCD ($top_mod) ==="
report_power > $rpt_file
report_power
exit
