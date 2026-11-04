#!/bin/bash
set -e

LIB=/home/msuchoa/.volare/volare/sky130/versions/0fe599b2afb6708d281543108caf8310912f54af/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib
mkdir -p sim/sta_out

modules=("ddsm1" "ddsm2" "ddsm_ef2" "ddsm_mash111")
rtl_files=("rtl/ddsm1.v" "rtl/ddsm2.v" "rtl/ddsm_ef2.v" "rtl/ddsm_mash111.v")

for i in 0 1 2 3; do
    mod=${modules[$i]}
    rtl=${rtl_files[$i]}
    echo "=========================================================="
    echo "  [1/2] Sintetizando $mod para Sky130 HD com Yosys..."
    echo "=========================================================="
    yosys -q -p "
        read_verilog -Irtl $rtl
        synth -top $mod
        dfflibmap -liberty $LIB
        abc -liberty $LIB
        stat -liberty $LIB
        write_verilog -noattr sim/sta_out/${mod}_sky130.v
    " > sim/sta_out/${mod}_yosys.log
    
    echo "=========================================================="
    echo "  [2/2] Analisando Temporizacao e Potencia com OpenSTA: $mod..."
    echo "=========================================================="
    cat << TCL > sim/sta_out/${mod}_sta.tcl
read_liberty $LIB
read_verilog sim/sta_out/${mod}_sky130.v
link_design $mod
create_clock -name clk -period 10.0 [get_ports clk]
set_input_delay -clock clk 0.0 [get_ports din*]
set_input_delay -clock clk 0.0 [get_ports en]
set_input_delay -clock clk 0.0 [get_ports rst_n]
set_output_delay -clock clk 0.0 [all_outputs]
report_checks -path_delay max -format full > sim/sta_out/${mod}_timing.rpt
report_power > sim/sta_out/${mod}_power.rpt
report_checks -path_delay max -endpoint_count 1
report_power
exit
TCL

    docker run --rm --entrypoint /bin/bash \
        -v /home/msuchoa/CI/ddsm-sigma-delta:/work \
        -v /home/msuchoa/.volare:/home/msuchoa/.volare \
        -w /work isaiassh/unic-cass-tools:1.2.3 \
        -c "/opt/openroad/ee97594/bin/sta sim/sta_out/${mod}_sta.tcl"
done

echo "=========================================================="
echo "  TODAS AS 4 ARQUITETURAS CARACTERIZADAS COM SUCESSO!"
echo "=========================================================="
