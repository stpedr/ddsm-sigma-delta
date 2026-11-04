#!/bin/bash
LIB=/home/msuchoa/.volare/volare/sky130/versions/0fe599b2afb6708d281543108caf8310912f54af/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib
cd /home/msuchoa/CI/ddsm-sigma-delta

for mod in ddsm1 ddsm2 ddsm_ef2 ddsm_mash111; do
    echo "================ $mod ================"
    yosys -p "read_verilog sim/sta_out/${mod}_sky130.v; stat -liberty $LIB" 2>/dev/null | grep -E "Chip area for module|Number of cells"
done
