#!/usr/bin/env bash
# Batch 3 (Phase 2a): strict twins of the champion L7. Pre-registered in README §8 (2026-11-02).
# Gate 1 (proposed): +0.0005 OOF over L7 0.946601. Banked for the scheduler.
set -u
cd "$(dirname "$0")/.."
PY=.venv/bin/python; [ -x "$PY" ] || PY=python
L7='"lgb_params":{"num_leaves":7}'
BASE="{\"run_tag\":\"L7\",$L7}"
run() {  # tag, extra-json, description, notes
  echo "=================== $1"
  $PY scripts/run_local.py --cfg "{\"run_tag\":\"$1\",$L7,$2}" --diff-vs "$BASE" \
      --description "$1: $3" --notes "$4" 2>&1 | grep -E "OOF AUC =|Appended|Error|Traceback|refus"
}
run T1 '"te_cols":["customer_age"]' "L7 + smoothed in-fold TE of customer_age" \
  "HYPOTHESIS age is a lookup the trees cannot read (L7 residual chi2/df 5.4). MECHANISM smoothed per-age rate (inner 5-fold, smooth 20) gives one monotone column instead of 64-way splits. GATE +0.0005 OOF over L7."
run T2 '"teacher":true' "L7 + original-data teacher logit" \
  "HYPOTHESIS the original's clean decision function denoises the label. MECHANISM teacher logit summarises all columns; only 339 original frauds so expect smaller than S6E10. GATE +0.0005 OOF."
run O1 '"use_origin_extra":true' "L7 + original rows appended to training folds" \
  "HYPOTHESIS extra 20k rows add signal. MECHANISM more fraud examples (339). Expect ~null (20k vs 560k). GATE +0.0005 OOF."
run F1 '"fe_flag_count":true' "L7 + count of risk flags set" \
  "HYPOTHESIS fraud probability rises with the number of flags. MECHANISM one additive column saves 7-leaf trees several splits. GATE +0.0005 OOF."
run F2 '"freq_cols":["amount_usd","account_balance_usd","distance_from_home_km","hours_since_last_txn"]' "L7 + train+test frequency of high-card numerics" \
  "HYPOTHESIS value frequency marks synthetic-generator artefacts. MECHANISM rare/common values differ in fraud rate. Residuals say ~null (chi2/df ~1). GATE +0.0005 OOF."
run C1 '"lgb_params":{"num_leaves":4}' "num_leaves 4 (capacity below L7)" \
  "HYPOTHESIS the capacity trend continues below 7 leaves. MECHANISM signal mostly additive (GLM only 0.003 behind). GATE +0.0005 OOF."
run C2 '"lgb_params":{"num_leaves":7,"learning_rate":0.02}' "L7 with learning_rate 0.02" \
  "HYPOTHESIS LR02 (+0.0013 at A0) stacks on L7. MECHANISM finer steps with early stopping. GATE +0.0005 OOF."
echo "=================== batch done"
