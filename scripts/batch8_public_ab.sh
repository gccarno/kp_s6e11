#!/usr/bin/env bash
# Batch 8 (Phase 2 closure): public A/B of the two candidate bases, DG4 vs T5.
# Pre-registered in README §8 (2026-11-04). Runs on oci-free (sequential, 2 cores).
set -u
cd "$(dirname "$0")/.."
PY=.venv/bin/python; [ -x "$PY" ] || PY=python
run() {  # tag, cfg-extra, base-json, description, notes
  echo "=================== $1"
  $PY scripts/run_local.py --cfg "{\"run_tag\":\"$1\",$2}" --diff-vs "$3" \
      --description "$1: $4" --notes "$5" 2>&1 | grep -E "OOF AUC =|Appended|Error|Traceback|refus|TWIN"
}
D='"fe_digit_decimals":2,"fe_digit_powers":[-2,-1,0,1,2,3],"fe_digit_cols":["amount_usd","account_balance_usd","distance_from_home_km","merchant_risk_score"]'
DG4="\"lgb_params\":{\"num_leaves\":3},\"te_cols\":[\"hours_since_last_txn\",\"customer_age\"],\"seed_bag\":3,$D"
T5B="\"lgb_params\":{\"num_leaves\":4},\"te_cols\":[\"hours_since_last_txn\"],\"seed_bag\":3,$D"
run DG4s1 "$DG4,\"model_seed\":5001" "{\"run_tag\":\"DG4\",$DG4}" "DG4 at model_seed=5001" \
  "CALIBRATION/PUBLIC A-B: seed twin of DG4, so DG4's public score is a mean of 3, not 1. No gate."
run DG4s2 "$DG4,\"model_seed\":5002" "{\"run_tag\":\"DG4\",$DG4}" "DG4 at model_seed=5002" \
  "CALIBRATION/PUBLIC A-B: second seed twin of DG4. No gate."
T5BASE='"lgb_params":{"num_leaves":4},"te_cols":["hours_since_last_txn"],"seed_bag":3,"fe_digit_decimals":2,"fe_digit_powers":[-2,-1,0,1,2,3]'
run T5D "$T5B" "{\"run_tag\":\"T5b\",$T5BASE}" "T5b + all digits (no age TE, 4 leaves)" \
  "HYPOTHESIS digits help on the T5 base too (strict twin of T5b 0.948232; the inert digit settings are no-ops). Splits the DG4 vs T5 question: digits vs the OOF-only age/leaves gains. GATE +0.0007 OOF; public vs T5b 0.94856."
echo "=================== batch done"
