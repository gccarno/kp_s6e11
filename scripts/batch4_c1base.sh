#!/usr/bin/env bash
# Batch 4 (Phase 2b): strict twins of the new champion C1 (num_leaves 4, OOF 0.947378).
# Pre-registered in README §8 (2026-11-03). Gate 1 (proposed) +0.0005 OOF -> >= 0.947878.
set -u
cd "$(dirname "$0")/.."
PY=.venv/bin/python; [ -x "$PY" ] || PY=python
C1='"lgb_params":{"num_leaves":4}'
BASE="{\"run_tag\":\"C1\",$C1}"
run() {  # tag, extra-json, description, notes
  echo "=================== $1"
  $PY scripts/run_local.py --cfg "{\"run_tag\":\"$1\",$C1,$2}" --diff-vs "$BASE" \
      --description "$1: $3" --notes "$4" 2>&1 | grep -E "OOF AUC =|Appended|Error|Traceback|refus"
}
run T4 '"te_cols":["customer_age"]' "C1 + smoothed in-fold TE of customer_age" \
  "HYPOTHESIS T1's +0.00049 on L7 holds on C1 (age residual chi2/df 4.3 under C1). MECHANISM one smoothed per-age rate column. GATE +0.0005 OOF over C1."
run T5 '"te_cols":["hours_since_last_txn"]' "C1 + smoothed in-fold TE of hours_since_last_txn" \
  "HYPOTHESIS hours is a weak lookup (chi2/df 1.44, 1850 values). MECHANISM per-value rate, smooth 20. Expect small. GATE +0.0005 OOF."
run N3 '"lgb_params":{"num_leaves":3}' "num_leaves 3" \
  "HYPOTHESIS capacity trend continues (63>15>7>4 all improved). GATE +0.0005 OOF."
run N2 '"lgb_params":{"num_leaves":2}' "num_leaves 2 (stumps: purely additive GBDT)" \
  "HYPOTHESIS signal is additive, so stumps (no interactions) match or beat 4 leaves. Also a mechanism probe: the gap N2-C1 measures interaction value. GATE +0.0005 OOF."
run F3 '"freq_cols":["amount_usd","account_balance_usd","distance_from_home_km","hours_since_last_txn"]' "C1 + frequency of 4 high-card numerics" \
  "HYPOTHESIS F2's +0.0002 on L7 replicates on C1. GATE +0.0005 OOF (Gate 2 candidate otherwise)."
run C3 '"lgb_params":{"num_leaves":4,"learning_rate":0.02}' "C1 with learning_rate 0.02" \
  "HYPOTHESIS lower lr helps small trees (C2 +0.0003 on L7). GATE +0.0005 OOF."
for s in 1 2; do
  run C1s$s "\"model_seed\":$((3000 + s))" "C1 at model_seed=$((3000 + s))" "CALIBRATION (seed twin of C1); no gate."
done
echo "=================== batch done"
