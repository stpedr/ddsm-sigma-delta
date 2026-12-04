#!/usr/bin/env python3
"""
extract_openlane_metrics.py — Extrai e consolida metricas pos-layout do OpenLane v2.3.10
para as 4 arquiteturas DDSM e copia os relatorios leves para results/openlane/.
"""

import json
import pathlib
import re
import shutil

WSL_ROOT = pathlib.Path("/home/msuchoa/CI/ddsm-sigma-delta")
WIN_DEST = pathlib.Path(
    "/mnt/c/Users/pedro/ufam/CI/Repo CI Inovador/ddsm-sigma-delta/ddsm-sigma-delta/results/openlane"
)

ARQS = ["ddsm1", "ddsm2", "ddsm_ef2", "ddsm_mash111"]


def main():
    summary = {}
    print(
        f"{'Arq':<13} {'Core(um2)':>9} {'Die(um2)':>9} {'StdCell':>9} {'Util%':>6} "
        f"{'Cells':>5} {'WL(um)':>6} {'DRC':>3} {'LVS':>3} "
        f"{'WS_TT':>6} {'fmax_TT':>7} {'r2r_TT':>6} {'fmax_r2r':>8} {'WS_SS':>6}"
    )
    print("-" * 116)

    for a in ARQS:
        run = WSL_ROOT / f"openlane/{a}/runs/final"
        m = json.loads((run / "final/metrics.json").read_text())

        d = WIN_DEST / a
        d.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(run / "final/metrics.json", d / "metrics.json")

        mfg = list(run.glob("*reportmanufacturability/manufacturability.rpt"))
        if mfg:
            shutil.copyfile(mfg[-1], d / "manufacturability.rpt")

        sta_dirs = sorted(run.glob("*openroad-stapostpnr"))
        sta_dir = sta_dirs[-1]
        for corner in ["nom_tt_025C_1v80", "nom_ss_100C_1v60"]:
            for fn in ["max.rpt", "summary.rpt"]:
                src = sta_dir / corner / fn
                if src.exists():
                    shutil.copyfile(src, d / f"sta_{corner}_{fn}")

        core = m.get("design__core__area", 0.0)
        die = m.get("design__die__area", 0.0)
        stdcell = m.get("design__instance__area__stdcell", 0.0)
        util = m.get("design__instance__utilization", 0.0) * 100.0
        cells = m.get("design__instance__count__stdcell", 0)
        wl = m.get("route__wirelength", 0)
        drc = m.get("magic__drc_error__count", -1)
        lvs = m.get("design__lvs_error__count", -1)

        ws_tt = m.get("timing__setup__ws__corner:nom_tt_025C_1v80")
        r2r_tt = m.get("timing__setup_r2r__ws__corner:nom_tt_025C_1v80")
        ws_ss = m.get("timing__setup__ws__corner:nom_ss_100C_1v60")
        r2r_ss = m.get("timing__setup_r2r__ws__corner:nom_ss_100C_1v60")
        wh_min = m.get("timing__hold__ws")

        fmax_tt = 1000.0 / (10.0 - ws_tt) if ws_tt is not None else 0.0
        fmax_r2r = 1000.0 / (10.0 - r2r_tt) if r2r_tt is not None else 0.0
        fmax_ss = 1000.0 / (10.0 - ws_ss) if ws_ss is not None else 0.0

        print(
            f"{a:<13} {core:9.1f} {die:9.1f} {stdcell:9.1f} {util:6.2f} "
            f"{cells:5d} {wl:6d} {drc:3d} {lvs:3d} "
            f"{ws_tt:6.3f} {fmax_tt:7.1f} {r2r_tt if r2r_tt is not None else -99:6.3f} "
            f"{fmax_r2r:8.1f} {ws_ss:6.3f}"
        )

        # Parse critical path details in TT
        tt_txt = (sta_dir / "nom_tt_025C_1v80/max.rpt").read_text()
        sp = re.search(r"Startpoint:\s+(.+)", tt_txt)
        ep = re.search(r"Endpoint:\s+(.+)", tt_txt)
        arr = re.search(r"([0-9.]+)\s+data arrival time", tt_txt)
        req = re.search(r"([0-9.]+)\s+data required time", tt_txt)
        slk = re.search(r"([-0-9.]+)\s+slack \(", tt_txt)

        summary[a] = {
            "core_area_um2": round(core, 2),
            "die_area_um2": round(die, 2),
            "stdcell_area_um2": round(stdcell, 2),
            "utilization_pct": round(util, 2),
            "stdcell_count": int(cells),
            "wirelength_um": int(wl),
            "drc_errors": int(drc),
            "lvs_errors": int(lvs),
            "setup_ws_tt_ns": round(ws_tt, 3) if ws_tt is not None else None,
            "fmax_tt_mhz": round(fmax_tt, 1),
            "setup_r2r_ws_tt_ns": round(r2r_tt, 3) if r2r_tt is not None else None,
            "fmax_r2r_tt_mhz": round(fmax_r2r, 1),
            "setup_ws_ss_ns": round(ws_ss, 3) if ws_ss is not None else None,
            "fmax_ss_mhz": round(fmax_ss, 1),
            "setup_r2r_ws_ss_ns": round(r2r_ss, 3) if r2r_ss is not None else None,
            "hold_ws_min_ns": round(wh_min, 3) if wh_min is not None else None,
            "crit_path_tt": {
                "startpoint": sp.group(1).strip() if sp else None,
                "endpoint": ep.group(1).strip() if ep else None,
                "arrival_ns": float(arr.group(1)) if arr else None,
                "required_ns": float(req.group(1)) if req else None,
                "slack_ns": float(slk.group(1)) if slk else None,
            },
        }

    print("\n=== CAMINHOS CRITICOS POS-LAYOUT (nom_tt_025C_1v80, SPEF) ===")
    for a in ARQS:
        cp = summary[a]["crit_path_tt"]
        print(
            f"  {a:<13}: {cp['startpoint']} -> {cp['endpoint']} | "
            f"arr={cp['arrival_ns']} ns, req={cp['required_ns']} ns, slack={cp['slack_ns']} ns"
        )

    out_json = WIN_DEST / "summary_post_layout.json"
    out_json.write_text(json.dumps(summary, indent=2))
    print(f"\nResumo salvo em {out_json}")


if __name__ == "__main__":
    main()
