#!/usr/bin/env bash
# usage (on oci-free): scripts/vm_sync.sh
# Bring the VM checkout to origin/main WITHOUT losing VM-only runs.csv rows, or FAIL LOUDLY.
# S6E10: the cron ran `git pull -q --ff-only; python ...` -- a dirty runs.csv made the pull
# fail silently and every later job ran stale code. Every VM entry point (scheduler cron,
# vm_launch.sh) now calls this first and stops if it exits non-zero.
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$PWD/.venv/bin:$PATH"
cp experiments/runs.csv /tmp/vm_runs.bak 2>/dev/null || true
if [ -n "$(git status --porcelain experiments/runs.csv)" ]; then
  git stash push -q experiments/runs.csv
  git pull -q --ff-only
  python scripts/sync_runs.py merge /tmp/vm_runs.bak
  git stash drop -q
else
  git pull -q --ff-only
fi
dirty="$(git status --porcelain --untracked-files=no | grep -v ' experiments/runs.csv$' || true)"
if [ -n "$dirty" ]; then
  echo "VM_SYNC FAILED: tracked files dirty on the VM:" >&2; echo "$dirty" >&2; exit 1
fi
echo "vm_sync: at $(git rev-parse --short HEAD)"
