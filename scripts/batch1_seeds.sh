#!/usr/bin/env bash
# Batch 1 (Phase 0/1): A0 seed twins. Each is a strict twin of A0 (only model_seed changes)
# and is submitted. PURPOSE: seed-noise floor |OOF(A0s)-OOF(A0)| and the paired public SD
# (split_resolution.py) -- the S6E11 instrument. Rare positives (1.67%) => expect a larger
# floor than S6E10's 0.000039. Run on oci-free in tmux (sequential; 2 cores).
set -u
cd "$(dirname "$0")/.."
PY=.venv/bin/python; [ -x "$PY" ] || PY=python
NOTE="CALIBRATION (seed twin of A0): seed-noise floor + paired public SD; not a shipping candidate, no gate."
for s in 1 2 3 4 5; do
  echo "=================== A0s$s"
  $PY scripts/run_local.py --cfg "{\"run_tag\":\"A0s$s\",\"model_seed\":$((1000 + s))}" \
      --diff-vs '{"run_tag":"A0"}' --description "A0s$s: A0 at model_seed=$((1000 + s))" \
      --notes "$NOTE" --submit 2>&1 | grep -E "strict-twin|^fold|OOF AUC =|Public LB|Appended|Error|Traceback|refus"
done
echo "=================== batch done"
$PY scripts/submit_run.py --today
