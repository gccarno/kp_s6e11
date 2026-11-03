#!/usr/bin/env bash
# Batch 6 (Phase 2d): seed-bagged (seed_bag 3) twins to decide the age TE and 3 leaves at lower noise.
# Pre-registered in README §8 (2026-11-03). Gate 1 (proposed) +0.0005 OOF.
set -u
cd "$(dirname "$0")/.."
PY=.venv/bin/python; [ -x "$PY" ] || PY=python
run() {  # tag, cfg-extra, base-json, description, notes
  echo "=================== $1"
  $PY scripts/run_local.py --cfg "{\"run_tag\":\"$1\",$2}" --diff-vs "$3" \
      --description "$1: $4" --notes "$5" 2>&1 | grep -E "OOF AUC =|Appended|Error|Traceback|refus"
}
L4='"lgb_params":{"num_leaves":4}'
L3='"lgb_params":{"num_leaves":3}'
H='"te_cols":["hours_since_last_txn"]'
HA='"te_cols":["hours_since_last_txn","customer_age"]'
B='"seed_bag":3'
run T5b "$L4,$H,$B" "{\"run_tag\":\"T5\",$L4,$H}" "T5 with seed_bag 3" \
  "CALIBRATION/BASE: seed bagging cuts model noise (T5 vs T5s1 differ by 0.00039). Expect OOF ~ T5 seed mean or slightly above."
run T6b "$L4,$HA,$B" "{\"run_tag\":\"T5b\",$L4,$H,$B}" "T5b + age TE" \
  "HYPOTHESIS age TE is real (+0.00049/+0.00046/+0.00041 in three single-seed twins). Bagged twin decides it. GATE +0.0005 OOF over T5b (or re-fitted gate)."
run N3c "$L3,$HA,$B" "{\"run_tag\":\"T6b\",$L4,$HA,$B}" "T6b with num_leaves 3" \
  "HYPOTHESIS 3 leaves (+0.00028, +0.00026 single-seed) is real. GATE +0.0005 OOF."
run T5s2 "$L4,$H,\"model_seed\":4002" "{\"run_tag\":\"T5\",$L4,$H}" "T5 at model_seed=4002" "CALIBRATION (seed twin of T5); no gate."
echo "=================== batch done"
