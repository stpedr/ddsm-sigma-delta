#!/usr/bin/env bash
set -euo pipefail

IMG="ghcr.io/efabless/openlane2:2.3.10"

for arch in ddsm2 ddsm_ef2 ddsm_mash111; do
    echo "============================================================"
    echo "OPENLANE v2.3.10 CLASSIC FLOW: ${arch}"
    echo "============================================================"
    docker run --rm \
        -v /home/msuchoa/CI/ddsm-sigma-delta:/work \
        -v /home/msuchoa/.volare:/pdk \
        -w /work \
        "${IMG}" openlane --pdk-root /pdk --run-tag final "openlane/${arch}/config.json"
done
echo "=== TODAS AS 4 ARQUITETURAS CONCLUIDAS NO OPENLANE ==="
