#!/bin/bash
# DL1 = our LM on distilgpt2 (README 2026-11-22 (d)), run on oci-free in tmux.
#   0. wait until tf4f4 has left Kaggle's queue (a queued kernel checks the code sha when it starts),
#      then push src at HEAD (src unchanged; only the sha moves)
#   1. DTR (distilgpt2 replica) -> DL1f0 -> fold-0 gate -> f1..f4, two kernels at a time
#   2. merge DL1 -> B55sr FB40sr -> append to the queue
#   tmux new -d -s dlm 'bash scripts/vm_dlm_chain.sh 2>&1 | tee -a logs/dlm_chain.log'
set -u
cd "$(dirname "$0")/.."
export PATH="$PWD/.venv/bin:$PATH"
C=.kaggle_output/tf2cfg
say() { echo "[$(date -u +%H:%MZ)] $*"; }
N="PRE-REGISTERED README 2026-11-22 (d)."
has() { python -c "
import csv,sys; t={r['run_tag'] for r in csv.DictReader(open('experiments/runs.csv',encoding='utf-8'))}
sys.exit(0 if all(a in t for a in sys.argv[1:]) else 1)" "$@"; }
oof() { python -c "
import csv,sys; r=[x for x in csv.DictReader(open('experiments/runs.csv',encoding='utf-8')) if x['run_tag']==sys.argv[1]]
print(r[-1]['final_oof_auc'] if r else 0)" "$1"; }
status() { kaggle kernels status "gcarno/s6e11-$1" 2>&1 | grep -oE 'Status\.[A-Z_]+' | cut -d. -f2; }
wait_done() {
  for k in "$@"; do
    local blank=0
    while :; do
      s=$(status "$k")
      case "$s" in
        RUNNING|QUEUED) blank=0; sleep 300 ;;
        "") blank=$((blank+1)); [ $blank -ge 6 ] && { say "$k: no status for 30 min (launch failed?)"; break; }; sleep 300 ;;
        *) say "$k finished: $s"; break ;;
      esac
    done
  done
}
twin() { [ "$1" = 0 ] && echo TF2a || echo TF2af$1; }
FN="$N PART of DL1 (merge_folds). TWIN TF2 same fold (backbone gpt2 -> distilgpt2, init TFR -> DTR). NOSUBMIT"
DESC() { echo "DL1f$1: TF2 fold $1 cfg on distilgpt2 (init DTR)"; }
launch() { has DL1f$1 && return; python scripts/collect_run.py --cfg "$C/DL1f$1.json" --diff-vs "$C/$(twin $1).json" --launch-only \
  --accelerator NvidiaTeslaT4 --projected-hours 2.5 --description "$(DESC $1)" --notes "$FN" 2>&1 | grep -v outdated | tail -2; }
adopt() { has DL1f$1 && return; python scripts/collect_run.py --adopt --cfg "$C/DL1f$1.json" --diff-vs "$C/$(twin $1).json" \
  --description "$(DESC $1)" --notes "$FN" 2>&1 | grep -v outdated | cut -c1-250 | tail -3; }
run() { echo; echo "##### $*" | cut -c1-200; "$@" 2>&1 | grep -v outdated | tail -3; }

say "chain start at $(git rev-parse --short HEAD)"
python - <<'P'
import csv, json
C = ".kaggle_output/tf2cfg"
r = [x for x in csv.DictReader(open("experiments/runs.csv", encoding="utf-8")) if x["run_tag"] == "TFR"][-1]
t = json.load(open(r["preds_dir"] + "/cfg.json"))
assert t["run_tag"] == "TFR" and t["llm_params"]["backbone"] == "gpt2" and t["llm_params"]["replica_only"], t["llm_params"]
json.dump(t, open(f"{C}/TFR.json", "w"))
json.dump(dict(t, run_tag="DTR", llm_params=dict(t["llm_params"], backbone="distilgpt2")), open(f"{C}/DTR.json", "w"))
for k in range(5):
    src = "TF2a" if k == 0 else f"TF2af{k}"
    c = json.load(open(f"{C}/{src}.json"))
    lp = c["llm_params"]
    assert c["only_folds"] == [k] and c["model_seed"] == 42 and lp["backbone"] == "gpt2" and lp["init_from"] == "s6e11-tfr", src
    json.dump(dict(c, run_tag=f"DL1f{k}", llm_params=dict(lp, backbone="distilgpt2", init_from="s6e11-dtr")),
              open(f"{C}/DL1f{k}.json", "w"))
print("wrote TFR.json DTR.json DL1f0..f4")
P

while [ "$(status tf4f4)" = QUEUED ]; do sleep 300; done
say "tf4f4 left the queue ($(status tf4f4)); pushing code"
python scripts/push_code.py 2>&1 | grep -v outdated | tail -2

if ! has DTR; then
  python scripts/collect_run.py --cfg "$C/DTR.json" --diff-vs "$C/TFR.json" --launch-only --accelerator NvidiaTeslaT4 \
    --projected-hours 1.5 --description "DTR: compact replica on distilgpt2 (TFR cfg, backbone swapped)" \
    --notes "$N TWIN TFR (backbone gpt2 -> distilgpt2). PREDICT final replica loss within 0.1 of TFR's 1.79. NOSUBMIT" 2>&1 | grep -v outdated | tail -2
  wait_done dtr
  python scripts/collect_run.py --adopt --cfg "$C/DTR.json" --diff-vs "$C/TFR.json" \
    --description "DTR: compact replica on distilgpt2 (TFR cfg, backbone swapped)" \
    --notes "$N TWIN TFR (backbone gpt2 -> distilgpt2). PREDICT final replica loss within 0.1 of TFR's 1.79. NOSUBMIT" 2>&1 | grep -v outdated | cut -c1-250 | tail -3
fi
has DTR || { say "STOP: DTR missing"; exit 1; }
kaggle kernels output gcarno/s6e11-dtr -p .kaggle_output/_dtr_log >/dev/null 2>&1; grep -ohE "loss [0-9.]+" .kaggle_output/_dtr_log/*.log 2>/dev/null | tail -3

launch 0
wait_done tf4f4
launch 1
wait_done dl1f0
adopt 0
F0=$(oof DL1f0); say "DL1f0 = $F0 (gate 0.9470; TF2a 0.949226)"
if ! python -c "import sys; sys.exit(0 if float('$F0') >= 0.9470 else 1)"; then
  say "FOLD-0 GATE FAIL: no f2-f4; adopting f1 for the record"; wait_done dl1f1; adopt 1; exit 0
fi
launch 2
wait_done dl1f1
launch 3
adopt 1
wait_done dl1f2
launch 4
adopt 2
wait_done dl1f3 dl1f4
adopt 3; adopt 4

if ! has DL1f0 DL1f1 DL1f2 DL1f3 DL1f4; then say "STOP: a fold is missing; no merge, queue untouched"; exit 1; fi
has DL1 || python scripts/merge_folds.py --tag DL1 --parts DL1f0 DL1f1 DL1f2 DL1f3 DL1f4 \
  --description "DL1: our LM on distilgpt2 (init DTR), 5 folds merged" \
  --notes "$N TWIN TF2 (backbone gpt2 -> distilgpt2). PREDICT OOF 0.9475-0.9500; rank corr with TF2 below TF4's." 2>&1 | tail -3

python - <<'E'
import csv, glob
import pandas as pd
r = {x["run_tag"]: x for x in csv.DictReader(open("experiments/runs.csv", encoding="utf-8"))}
def o(t):
    f = glob.glob(r[t]["preds_dir"] + "/oof_proba_*.csv")[0]
    d = pd.read_csv(f); return d.iloc[:, -1].rank()
for k in range(5):
    print(f"fold {k}: DL1 {r[f'DL1f{k}']['final_oof_auc']} vs TF2 {r['TF2a' if k == 0 else f'TF2af{k}']['final_oof_auc']}")
for t in ("TF4", "DL1"):
    if t in r: print(f"rank corr {t}~TF2 = {o(t).corr(o('TF2')):.4f}")
E

source <(sed -n '/^pool() {/,/^print/p' scripts/vm_nov22_chain.sh)   # pool FLOOR: own full-OOF legs, mixed refit
QUAL=$(pool 0.949)
B44=$(for x in $QUAL; do case $x in TF4|DL1) ;; *) echo -n "$x ";; esac; done)
legs() { python -c "
import csv,json,sys
rows=list(csv.DictReader(open('experiments/runs.csv',encoding='utf-8')))
t={r['run_id']:r['run_tag'] for r in rows}
d=[r for r in rows if r['run_tag']==sys.argv[1]][-1]['preds_dir']
print(' '.join(t.get(i, i) for i in json.load(open(d+'/manifest.json'))['legs']))" "$1"; }
FB36=$(legs FB36sr)
say "B44 pool $(echo $B44 | wc -w) legs; FB36 $(echo $FB36 | wc -w) legs"

has B55sr || run python scripts/blend.py stack $B44 DL1 --rank-logit --C 0.1 --write B55sr --description "B55sr: B44 pool + DL1 (distilgpt2 LM)" \
  --notes "$N TWIN B44sr (+ DL1). PREDICT OOF >= 0.951861."
has FB40sr || run python scripts/blend.py stack $FB36 DL1 --rank-logit --C 0.1 --write FB40sr --description "FB40sr: FB36sr legs + DL1 (distilgpt2 LM)" \
  --notes "$N TWIN FB36sr (+ DL1). PREDICT OOF >= 0.952313."

for t in B55sr FB40sr DL1; do has $t && python scripts/submit_scheduler.py enqueue $t 2>&1 | grep -v outdated; done
python scripts/submit_scheduler.py list 2>&1 | grep -v outdated | sed -n '/run order/,$p' | head -20
say "CHAIN_DONE"
