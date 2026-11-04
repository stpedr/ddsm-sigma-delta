#!/bin/bash
LIB=/home/msuchoa/.volare/volare/sky130/versions/0fe599b2afb6708d281543108caf8310912f54af/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib
cd /home/msuchoa/CI/ddsm-sigma-delta

modules=("ddsm1" "ddsm2" "ddsm_ef2" "ddsm_mash111")
rtl_files=("rtl/ddsm1.v" "rtl/ddsm2.v" "rtl/ddsm_ef2.v" "rtl/ddsm_mash111.v")

for i in 0 1 2 3; do
    mod=${modules[$i]}
    rtl=${rtl_files[$i]}
    echo "==================== $mod ===================="
    yosys -p "
        read_verilog -Irtl $rtl
        synth -top $mod
        dfflibmap -liberty $LIB
        abc -liberty $LIB
        stat -liberty $LIB
    " 2>&1 | grep -E "Chip area for module|Number of cells|=== $mod ==="
done
