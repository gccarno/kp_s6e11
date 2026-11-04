#!/usr/bin/env bash
# Batch 7 (Phase 2 closure): digit features, strict twins of N3c.
# Pre-registered in README §8 (2026-11-03). Motive: residual test on N3c finds digit keys at
# z 14 (amount tens-of-cents) and z 15.6 (balance thousands) - the only z>10 keys left.
set -u
cd "$(dirname "$0")/.."
PY=.venv/bin/python; [ -x "$PY" ] || PY=python
run() {  # tag, cfg-extra, base-json, description, notes
  echo "=================== $1"
  $PY scripts/run_local.py --cfg "{\"run_tag\":\"$1\",$2}" --diff-vs "$3" \
      --description "$1: $4" --notes "$5" 2>&1 | grep -E "OOF AUC =|Appended|Error|Traceback|refus|TWIN"
}
# N3c, plus the inert digit settings (they do nothing while fe_digit_cols is empty)
N3C='"lgb_params":{"num_leaves":3},"te_cols":["hours_since_last_txn","customer_age"],"seed_bag":3,"fe_digit_decimals":2,"fe_digit_powers":[-2,-1,0,1,2,3]'
BASE="{\"run_tag\":\"N3c\",$N3C}"
G="GATE +0.0005 OOF over N3c 0.948823 (or the frozen Gate 1)."
run DG1 "$N3C,\"fe_digit_cols\":[\"amount_usd\"]" "$BASE" "N3c + amount_usd digits (cents..thousands)" \
  "HYPOTHESIS amount digits carry label signal (N3c residual z 14 on tens-of-cents, 5.5 on units). MECHANISM synthetic generator leaves digit-level artifacts a split on the raw value can't isolate. $G"
run DG2 "$N3C,\"fe_digit_cols\":[\"account_balance_usd\"]" "$BASE" "N3c + account_balance_usd digits" \
  "HYPOTHESIS balance digits carry signal (residual z 15.6 on thousands digit). MECHANISM as DG1. $G"
run DG3 "$N3C,\"fe_digit_cols\":[\"distance_from_home_km\"]" "$BASE" "N3c + distance_from_home_km digits" \
  "HYPOTHESIS weaker (residual z 8.5 on tens-of-hundredths). Expect smaller than DG1/DG2. $G"
run DG4 "$N3C,\"fe_digit_cols\":[\"amount_usd\",\"account_balance_usd\",\"distance_from_home_km\",\"merchant_risk_score\"]" "$BASE" "N3c + digits of all four" \
  "HYPOTHESIS combined digit set >= best single (merchant_risk units digit z 7.4 added). $G"
echo "=================== batch done"
