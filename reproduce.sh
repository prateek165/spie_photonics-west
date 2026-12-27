#!/usr/bin/env bash
# Use only in an isolated Linux environment.
set -euo pipefail
base=/home/prateek/spie_project
work="$base/campaign_20261225"
core="$base/fidelity_cc/.venv/bin/python"
net="$base/e11_server/venv/bin/python"
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1 PYTHONDONTWRITEBYTECODE=1
archive="$(cd "$(dirname "$0")" && pwd)/source.tar.gz"
if [[ "${1:-}" == setup ]]; then
    [[ ! -e "$base" && ! -L "$base" ]] || { echo "Refusing existing project. Use a fresh Linux environment."; exit 1; }
    python3.13 -c 'import sys; assert sys.version_info[:3] == (3,13,11)'
    python3.14 -c 'import sys; assert sys.version_info[:3] == (3,14,5)'
    echo "5177b6e7dbe3aaa7a4976d4d07dd35858ae3976dad6f7a3648ac4ad73875eeef  $archive" | sha256sum -c -
    mkdir -p "$(dirname "$base")"
    mkdir "$base"
    cd "$base"
    tar -xzf "$archive"
    sha256sum --quiet -c SHA256SUMS
    mkdir -p "$work"/{analysis,logs,results,checkpoints,network_ext_v2/tables,network_lit/tables}
    python3.13 -m venv fidelity_cc/.venv
    python3.14 -m venv e11_server/venv
    "$core" -m pip install --extra-index-url https://download.pytorch.org/whl/cpu -r core.lock
    "$net" -m pip install -r network.lock
    touch "$work/.spie_minimal"
    echo "Setup complete. No simulations started."
    exit 0
fi
cd "$base"
test -f "$work/.spie_minimal" || { echo "Run setup in a fresh Linux environment first."; exit 1; }
sha256sum --quiet -c SHA256SUMS
cd "$work"
case "${1:-}" in
  all)
    for study in core service network memory; do bash "$(dirname "$archive")/reproduce.sh" "$study"; done
    ;;
  core)
    cd scripts
    bash launch_core.sh A
    bash launch_core.sh B
    for stage in E2 E3 E4; do "$core" -B analyse.py "$stage" > "../logs/analysis_$stage.log"; done
    ;;
  service)
    cd scripts
    bash launch_service.sh A
    bash launch_service.sh B
    "$core" -B service_v2.py analyse > ../logs/service_analysis.log
    ;;
  network)
    cd network_ext_v2
    "$net" -B nx2_run.py full --workers 12 2>&1 | tee full.log
    "$net" -B nx2_tables.py 2>&1 | tee tables_run.log
    ;;
  memory)
    bash network_lit/run_campaign.sh
    ;;
  *) echo "Choose setup, all, core, service, network or memory"; exit 2 ;;
esac
