#!/usr/bin/env bash
# usage (on oci-free): scripts/vm_sync.sh
# Bring the VM checkout to origin/main WITHOUT losing VM-only runs.csv rows, or FAIL LOUDLY.
# S6E10: the cron ran `git pull -q --ff-only; python ...` -- a dirty runs.csv made the pull
# fail silently and every later job ran stale code. Every VM entry point (scheduler cron,
# vm_launch.sh) now calls this first and stops if it exits non-zero.
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$PWD/.venv/bin:$PATH"
# Back up the VM's runs.csv (tracked-and-dirty OR untracked -- the first commit of the file
# hits the untracked case, which `git stash` cannot handle), drop the local copy, pull, then
# merge the backup back in by run_id.
BAK=/tmp/vm_runs.$$.bak
had=0
if [ -f experiments/runs.csv ]; then cp experiments/runs.csv "$BAK"; had=1; fi
if git ls-files --error-unmatch experiments/runs.csv >/dev/null 2>&1; then
  git checkout -q -- experiments/runs.csv
else
  rm -f experiments/runs.csv
fi
if ! git pull -q --ff-only; then
  [ "$had" = 1 ] && cp "$BAK" experiments/runs.csv
  echo "VM_SYNC FAILED: git pull --ff-only refused (runs.csv restored)" >&2; exit 1
fi
if [ "$had" = 1 ]; then
  if [ -f experiments/runs.csv ]; then python scripts/sync_runs.py merge "$BAK"; else cp "$BAK" experiments/runs.csv; fi
fi
dirty="$(git status --porcelain --untracked-files=no | grep -v ' experiments/runs.csv$' || true)"
if [ -n "$dirty" ]; then
  echo "VM_SYNC FAILED: tracked files dirty on the VM:" >&2; echo "$dirty" >&2; exit 1
fi
echo "vm_sync: at $(git rev-parse --short HEAD)"
