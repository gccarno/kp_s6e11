#!/usr/bin/env bash
# Phase 1 calibration batch -- pre-registered in README Phase 1 (2026-11-02).
# Every run is a strict twin of A0 and is BANKED (no --submit): the nightly scheduler on
# oci-free submits them (4 slots tonight, 10 tomorrow). Run on oci-free in tmux.
# K1 (CatBoost) runs separately on a Kaggle kernel (12 GB VM is too small).
set -u
cd "$(dirname "$0")/.."
PY=.venv/bin/python; [ -x "$PY" ] || PY=python
NOTE="CALIBRATION point (README Phase 1): buys OOF<->LB spread for oof_lb_fit.py; not a shipping candidate, no gate."
run() {  # tag cfg description [extra notes]
  echo "=================== $1"
  $PY scripts/run_local.py --cfg "$2" --diff-vs '{"run_tag":"A0"}' \
      --description "$3" --notes "$NOTE ${4:-}" 2>&1 \
    | grep -E "strict-twin|^fold|OOF AUC =|Appended|Error|error|Traceback|NOT A STRICT|refus"
}
FLAGS='["is_foreign_transaction","is_new_merchant","used_vpn","ip_country_mismatch","billing_shipping_mismatch","is_ai_generated_scam_attempt"]'
CATS='["merchant_category","card_type","auth_method","channel","device_type"]'
run AGEC  '{"run_tag":"AGEC","num_as_cat":["customer_age"]}'          "AGEC: A0 + customer_age also as a categorical" "LOOKUP PROBE (pre-registered): residual chi2/df 6.5 on customer_age; per-age fraud rates jagged (age 30: 0/1370, age 70: 6.7%). MECHANISM: age is a key, not a magnitude; a categorical split reads each age's rate directly. EXPECT a clear OOF gain."
run L15   '{"run_tag":"L15","lgb_params":{"num_leaves":15}}'           "L15: A0 with num_leaves=15"
run L7    '{"run_tag":"L7","lgb_params":{"num_leaves":7}}'             "L7: A0 with num_leaves=7"
run L255  '{"run_tag":"L255","lgb_params":{"num_leaves":255}}'         "L255: A0 with num_leaves=255"
run LR02  '{"run_tag":"LR02","lgb_params":{"learning_rate":0.02}}'     "LR02: A0 with learning_rate=0.02"
run MC200 '{"run_tag":"MC200","lgb_params":{"min_child_samples":200}}' "MC200: A0 with min_child_samples=200"
run D1    '{"run_tag":"D1","drop_cols":["customer_age"]}'              "D1: A0 minus customer_age (degraded)"
run D2    "{\"run_tag\":\"D2\",\"drop_cols\":$FLAGS}"                  "D2: A0 minus the 6 risk flags (degraded)"
run D3    "{\"run_tag\":\"D3\",\"drop_cols\":$CATS}"                   "D3: A0 minus the 5 categoricals (degraded)"
run X1    '{"run_tag":"X1","learner":"xgb"}'                           "X1: XGBoost on raw features (family point)"
run G1    '{"run_tag":"G1","learner":"glm"}'                           "G1: logistic regression on raw features (non-GBDT family point)"
echo "=================== batch done"
