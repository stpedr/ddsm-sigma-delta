#!/usr/bin/env bash
set -euo pipefail

PDK_V="/home/msuchoa/.volare/volare/sky130/versions/0fe599b2afb6708d281543108caf8310912f54af/sky130A/libs.ref/sky130_fd_sc_hd/verilog"
PRIM="$PDK_V/primitives.v"
CELLS="$PDK_V/sky130_fd_sc_hd.v"

mkdir -p sim/power

run_arch() {
    local arch="$1"
    local macro="$2"
    local netlist="sim/sta_out/${arch}_sky130.v"
    local vec="$3"
    local bin="sim/power/sim_${arch}"

    echo "=== Compilando gate-level: ${arch} ==="
    iverilog -g2005 -DFUNCTIONAL -DUNIT_DELAY="#0.05" -D"${macro}" \
        -o "${bin}" \
        tb/tb_power_gate.v "${netlist}" "${PRIM}" "${CELLS}"

    # 1. Senoide nominal exata (A=0.50, OSR=64, N=65536)
    echo "--- ${arch}: senoide nominal (${vec}) ---"
    out=$("${bin}" +MODE=vec +VEC="${vec}" +VCD="sim/power/${arch}_sine.vcd")
    echo "$out"
    t_start=$(echo "$out" | sed -n 's/.*T_START=\([0-9]*\).*/\1/p')
    t_end=$(echo "$out" | sed -n 's/.*T_END=\([0-9]*\).*/\1/p')
    python3 scripts/vcd2saif.py "sim/power/${arch}_sine.vcd" "sim/power/${arch}_sine.saif" \
        --top dut --t-start-ns "${t_start}" --t-end-ns "${t_end}"
    rm -f "sim/power/${arch}_sine.vcd"

    # 2. DC u = 0 (N=65536)
    echo "--- ${arch}: DC u=0 ---"
    out=$("${bin}" +MODE=dc +DC=0 +N=65536 +VCD="sim/power/${arch}_dc0.vcd")
    echo "$out"
    t_start=$(echo "$out" | sed -n 's/.*T_START=\([0-9]*\).*/\1/p')
    t_end=$(echo "$out" | sed -n 's/.*T_END=\([0-9]*\).*/\1/p')
    python3 scripts/vcd2saif.py "sim/power/${arch}_dc0.vcd" "sim/power/${arch}_dc0.saif" \
        --top dut --t-start-ns "${t_start}" --t-end-ns "${t_end}"
    rm -f "sim/power/${arch}_dc0.vcd"

    # 3. DC u = +0.90 FS = +29491 (N=65536)
    echo "--- ${arch}: DC u=+29491 (+0.90 FS) ---"
    out=$("${bin}" +MODE=dc +DC=29491 +N=65536 +VCD="sim/power/${arch}_dc090.vcd")
    echo "$out"
    t_start=$(echo "$out" | sed -n 's/.*T_START=\([0-9]*\).*/\1/p')
    t_end=$(echo "$out" | sed -n 's/.*T_END=\([0-9]*\).*/\1/p')
    python3 scripts/vcd2saif.py "sim/power/${arch}_dc090.vcd" "sim/power/${arch}_dc090.saif" \
        --top dut --t-start-ns "${t_start}" --t-end-ns "${t_end}"
    rm -f "sim/power/${arch}_dc090.vcd"
}

run_arch "ddsm1"        "DUT_DDSM1"   "sim/vetores_ddsm1.txt"
run_arch "ddsm2"        "DUT_DDSM2"   "sim/vetores_ddsm2.txt"
run_arch "ddsm_ef2"     "DUT_EF2"     "sim/vetores_ef2.txt"
run_arch "ddsm_mash111" "DUT_MASH111" "sim/vetores_mash111.txt"

echo "=== TODOS OS 12 ARQUIVOS SAIF GERADOS COM SUCESSO ==="
ls -lh sim/power/*.saif
