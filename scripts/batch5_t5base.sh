#!/usr/bin/env bash
# Batch 5 (Phase 2c): strict twins of the new champion T5 (C1 + TE hours_since_last_txn,
# OOF 0.948183). Pre-registered in README §8 (2026-11-03). Gate 1 (proposed) +0.0005 OOF.
set -u
cd "$(dirname "$0")/.."
PY=.venv/bin/python; [ -x "$PY" ] || PY=python
T5='"lgb_params":{"num_leaves":4},"te_cols":["hours_since_last_txn"]'
B5='"lgb_params":{"num_leaves":4}'
BASE="{\"run_tag\":\"T5\",$T5}"
run() {  # tag, full-extra-json, description, notes
  echo "=================== $1"
  $PY scripts/run_local.py --cfg "{\"run_tag\":\"$1\",$2}" --diff-vs "$BASE" \
      --description "$1: $3" --notes "$4" 2>&1 | grep -E "OOF AUC =|Appended|Error|Traceback|refus"
}
te() { echo "$B5,\"te_cols\":[\"hours_since_last_txn\",$1]"; }
run T6 "$(te '"customer_age"')" "T5 + age TE" \
  "HYPOTHESIS age TE (+0.00049 on L7, +0.00046 on C1, replicated) adds on T5; age residual z=19.6 under T5. GATE +0.0005 OOF over T5."
run T7 "$(te '"merchant_risk_score"')" "T5 + merchant_risk_score TE" \
  "HYPOTHESIS residual z=3.6 (726 values). MECHANISM per-value rate. GATE +0.0005 OOF."
run T8 "$(te '"account_balance_usd"')" "T5 + account_balance_usd TE" \
  "HYPOTHESIS residual z=3.8 (5984 values; sparse, smoothing does the work). GATE +0.0005 OOF."
run T9 "$(te '"amount_usd"')" "T5 + amount_usd TE" \
  "HYPOTHESIS residual z=3.0 (3686 values). GATE +0.0005 OOF."
run T10 "$(te '"distance_from_home_km"')" "T5 + distance_from_home_km TE" \
  "HYPOTHESIS residual z=2.6 (2816 values). Weakest; expect null. GATE +0.0005 OOF."
run N3b '"lgb_params":{"num_leaves":3},"te_cols":["hours_since_last_txn"]' "T5 with num_leaves 3" \
  "HYPOTHESIS N3 +0.0003 on C1 holds with the TE column. GATE +0.0005 OOF."
run S1 "$T5,\"te_smooth\":5.0" "T5 with te_smooth 5" \
  "HYPOTHESIS less shrinkage reads hours' per-value rates better (3633 values, median 31 rows/value). GATE +0.0005 OOF."
run S2 "$T5,\"te_smooth\":100.0" "T5 with te_smooth 100" \
  "HYPOTHESIS more shrinkage removes noise. Bracket with S1. GATE +0.0005 OOF."
run T5s1 "$T5,\"model_seed\":4001" "T5 at model_seed=4001" "CALIBRATION (seed twin of T5); no gate."
echo "=================== batch done"
