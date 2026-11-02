#!/usr/bin/env bash
# Batch 2: seed twins of the new champion L7 (banked). Seed floor at the champion.
set -u
cd "$(dirname "$0")/.."
PY=.venv/bin/python; [ -x "$PY" ] || PY=python
for s in 1 2; do
  $PY scripts/run_local.py --cfg "{\"run_tag\":\"L7s$s\",\"lgb_params\":{\"num_leaves\":7},\"model_seed\":$((2000 + s))}" \
      --diff-vs '{"run_tag":"L7","lgb_params":{"num_leaves":7}}' --description "L7s$s: L7 at model_seed=$((2000 + s))" \
      --notes "CALIBRATION (seed twin of L7): seed floor at the champion; no gate." 2>&1 | grep -E "^fold|OOF AUC =|Appended|Error|Traceback|refus"
done
