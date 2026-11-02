#!/usr/bin/env bash
# usage (on oci-free, usually from a one-shot cron): scripts/vm_launch.sh BATCH_SCRIPT TAG [extra args]
#   e.g. scripts/vm_launch.sh scripts/batchNN_x.sh Z4 --launch-only
# Syncs the VM checkout (scripts/vm_sync.sh -- aborts on failure), pushes src/ as the code
# dataset at that HEAD, then launches the kernel. Collect later with the same batch script
# and --adopt, on this VM (the push dir lives here).
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$PWD/.venv/bin:$PATH"
echo "=== $(date -u +%FT%TZ) vm_launch $*"
bash scripts/vm_sync.sh
python scripts/push_code.py
bash "$@"
# Collection cron pattern (hourly; a no-op once the tag is logged, and safe while the kernel runs:
# --adopt logs nothing unless the kernel is COMPLETE):
#   0 * * * * cd /data/kp_s6e11 && ! grep -q ',Z4,' experiments/runs.csv && bash scripts/vm_sync.sh && PATH=/data/kp_s6e11/.venv/bin:$PATH bash scripts/batchNN_x.sh Z4 --adopt >> logs/z4.log 2>&1
