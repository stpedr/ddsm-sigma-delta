#!/usr/bin/env bash
set -euo pipefail

PDK_V="/home/msuchoa/.volare/volare/sky130/versions/0fe599b2afb6708d281543108caf8310912f54af/sky130A/libs.ref/sky130_fd_sc_hd/verilog"
PRIM="$PDK_V/primitives.v"
CELLS="$PDK_V/sky130_fd_sc_hd.v"
LIB="/volare/volare/sky130/versions/0fe599b2afb6708d281543108caf8310912f54af/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib"
IMG="ghcr.io/efabless/openlane2:2.3.10"

mkdir -p sim/power

run_sta_vcd() {
    local arch="$1"
    local stim="$2"
    local vcd="$3"
    local rpt="sim/power/${arch}_${stim}_power.rpt"
    docker run --rm \
        -v /home/msuchoa/CI/ddsm-sigma-delta:/work \
        -v /home/msuchoa/.volare:/volare \
        -w /work \
        -e LIB_FILE="${LIB}" \
        -e NETLIST_FILE="sim/sta_out/${arch}_sky130.v" \
        -e TOP_MODULE="${arch}" \
        -e VCD_FILE="${vcd}" \
        -e VCD_SCOPE="tb_power_gate/dut" \
        -e REPORT_FILE="${rpt}" \
        "${IMG}" sta -no_init scripts/run_sta_power.tcl | grep -E "^===|^Annotated|^Total"
}

run_arch() {
    local arch="$1"
    local macro="$2"
    local vec="$3"
    local netlist="sim/sta_out/${arch}_sky130.v"
    local bin="sim/power/sim_${arch}"

    echo "============================================================"
    echo "ARQUITETURA: ${arch}"
    echo "============================================================"
    iverilog -g2005 -DFUNCTIONAL -DUNIT_DELAY="#0.05" -D"${macro}" \
        -o "${bin}" \
        tb/tb_power_gate.v "${netlist}" "${PRIM}" "${CELLS}"

    # 1. Senoide nominal exata
    echo "--- ${arch}: sine (${vec}) ---"
    "${bin}" +MODE=vec +VEC="${vec}" +VCD="sim/power/${arch}_sine.vcd"
    run_sta_vcd "${arch}" "sine" "sim/power/${arch}_sine.vcd"
    rm -f "sim/power/${arch}_sine.vcd"

    # 2. DC u = 0
    echo "--- ${arch}: dc0 (u=0) ---"
    "${bin}" +MODE=dc +DC=0 +N=65536 +VCD="sim/power/${arch}_dc0.vcd"
    run_sta_vcd "${arch}" "dc0" "sim/power/${arch}_dc0.vcd"
    rm -f "sim/power/${arch}_dc0.vcd"

    # 3. DC u = +0.90 FS (+29491)
    echo "--- ${arch}: dc090 (u=+29491) ---"
    "${bin}" +MODE=dc +DC=29491 +N=65536 +VCD="sim/power/${arch}_dc090.vcd"
    run_sta_vcd "${arch}" "dc090" "sim/power/${arch}_dc090.vcd"
    rm -f "sim/power/${arch}_dc090.vcd"
}

run_arch "ddsm1"        "DUT_DDSM1"   "sim/vetores_ddsm1.txt"
run_arch "ddsm2"        "DUT_DDSM2"   "sim/vetores_ddsm2.txt"
run_arch "ddsm_ef2"     "DUT_EF2"     "sim/vetores_ef2.txt"
run_arch "ddsm_mash111" "DUT_MASH111" "sim/vetores_mash111.txt"

python3 - <<'PY'
import re, pathlib

arqs = ["ddsm1", "ddsm2", "ddsm_ef2", "ddsm_mash111"]
stims = ["sine", "dc0", "dc090"]
f_clk = 100e6
osr = 64
f_nyq = f_clk / osr  # 1.5625e6 conv/s

print("\n=== RESUMO CONSOLIDADO DE POTENCIA DINAMICA (VCD -> OpenSTA, 100 MHz, TT, 25C, 1.80V) ===")
print(f"{'Arquitetura':<14} {'Estimulo':<8} {'Interna(mW)':>12} {'Chaveam(mW)':>12} {'Leakage(nW)':>12} {'Total(mW)':>11} {'E_conv(pJ)':>11}")
print("-" * 86)
for a in arqs:
    for s in stims:
        p = pathlib.Path(f"sim/power/{a}_{s}_power.rpt").read_text()
        m = re.search(r"^Total\s+([0-9.eE+-]+)\s+([0-9.eE+-]+)\s+([0-9.eE+-]+)\s+([0-9.eE+-]+)", p, re.M)
        if not m:
            print(f"{a:<14} {s:<8} PARSE_ERR")
            continue
        p_int, p_sw, p_leak, p_tot = map(float, m.groups())
        e_pj = (p_tot / f_nyq) * 1e12  # J -> pJ
        print(f"{a:<14} {s:<8} {p_int*1e3:12.4f} {p_sw*1e3:12.4f} {p_leak*1e9:12.3f} {p_tot*1e3:11.4f} {e_pj:11.1f}")
PY
