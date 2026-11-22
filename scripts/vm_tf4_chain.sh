#!/bin/bash
# TF4 = TF2 with model_seed 7 (README 2026-11-22 (c)), run on oci-free in tmux.
#   1. write TF4f0..f4 cfgs from TF2's fold cfgs (.kaggle_output/tf2cfg) -> push src at HEAD
#   2. launch f0+f1 -> wait -> launch f2+f3, adopt f0 f1 -> wait -> launch f4, adopt f2 f3 -> wait -> adopt f4
#   3. merge TF4 -> TF24rm (rank mean TF2+TF4) -> B53sr B54sr FB39sr -> append to the queue
#   tmux new -d -s tf4 'bash scripts/vm_tf4_chain.sh 2>&1 | tee -a logs/tf4_chain.log'
set -u
cd "$(dirname "$0")/.."
export PATH="$PWD/.venv/bin:$PATH"
C=.kaggle_output/tf2cfg
say() { echo "[$(date -u +%H:%MZ)] $*"; }
N="PRE-REGISTERED README 2026-11-22 (c)."
has() { python -c "
import csv,sys; t={r['run_tag'] for r in csv.DictReader(open('experiments/runs.csv',encoding='utf-8'))}
sys.exit(0 if all(a in t for a in sys.argv[1:]) else 1)" "$@"; }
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
FN="$N PART of TF4 (merge_folds). TWIN TF2 same fold (model_seed 42 -> 7). PREDICT within +-0.001 of TF2's fold. NOSUBMIT"
launch() { has TF4f$1 && return; python scripts/collect_run.py --cfg "$C/TF4f$1.json" --diff-vs "$C/$(twin $1).json" --launch-only \
  --accelerator NvidiaTeslaT4 --projected-hours 3.5 --description "TF4f$1: TF2 fold $1 cfg with model_seed 7" --notes "$FN" 2>&1 | grep -v outdated | tail -2; }
adopt() { has TF4f$1 && return; python scripts/collect_run.py --adopt --cfg "$C/TF4f$1.json" --diff-vs "$C/$(twin $1).json" \
  --description "TF4f$1: TF2 fold $1 cfg with model_seed 7" --notes "$FN" 2>&1 | grep -v outdated | cut -c1-250 | tail -3; }
run() { echo; echo "##### $*" | cut -c1-200; "$@" 2>&1 | grep -v outdated | tail -3; }

say "chain start at $(git rev-parse --short HEAD)"
python - <<'P'
import json
C = ".kaggle_output/tf2cfg"
for k in range(5):
    src = "TF2a" if k == 0 else f"TF2af{k}"
    c = json.load(open(f"{C}/{src}.json"))
    assert c["only_folds"] == [k] and c["model_seed"] == 42, (src, c["only_folds"], c["model_seed"])
    json.dump(dict(c, run_tag=f"TF4f{k}", model_seed=7), open(f"{C}/TF4f{k}.json", "w"))
print("wrote TF4f0..f4")
P
python scripts/push_code.py 2>&1 | grep -v outdated | tail -2

launch 0; launch 1
wait_done tf4f0 tf4f1
launch 2; launch 3
adopt 0; adopt 1
wait_done tf4f2 tf4f3
launch 4
adopt 2; adopt 3
wait_done tf4f4
adopt 4

python - <<'E'
import csv
r = {x["run_tag"]: x for x in csv.DictReader(open("experiments/runs.csv", encoding="utf-8"))}
for k in range(5):
    a = r.get(f"TF4f{k}"); b = r["TF2a" if k == 0 else f"TF2af{k}"]
    print(f"fold {k}: TF4 {a['final_oof_auc'] if a else None} vs TF2 {b['final_oof_auc']}")
E
if ! has TF4f0 TF4f1 TF4f2 TF4f3 TF4f4; then say "STOP: a fold is missing; no merge, queue untouched"; exit 1; fi

has TF4 || python scripts/merge_folds.py --tag TF4 --parts TF4f0 TF4f1 TF4f2 TF4f3 TF4f4 \
  --description "TF4: TF2 with model_seed 7, 5 folds merged" \
  --notes "$N TWIN TF2 (model_seed 42 -> 7). PREDICT OOF 0.9498-0.9506." 2>&1 | tail -3
has TF24rm || run python scripts/blend.py write TF2 TF4 --tag TF24rm --description "TF24rm: rank mean of TF2 and TF4 (our LM, two seeds)" \
  --notes "$N TWIN TF2 (+ seed 7). PREDICT OOF +0.0002-0.0006 over 0.950255."

source <(sed -n '/^pool() {/,/^print/p' scripts/vm_nov22_chain.sh)   # pool FLOOR: own full-OOF legs, mixed refit
QUAL=$(pool 0.949)
B44=$(for x in $QUAL; do case $x in TF4) ;; *) echo -n "$x ";; esac; done)
B53=$(for x in $B44; do case $x in TF2) echo -n "TF24rm ";; *) echo -n "$x ";; esac; done)
legs() { python -c "
import csv,json,sys
rows=list(csv.DictReader(open('experiments/runs.csv',encoding='utf-8')))
t={r['run_id']:r['run_tag'] for r in rows}
d=[r for r in rows if r['run_tag']==sys.argv[1]][-1]['preds_dir']
print(' '.join(t.get(i, i) for i in json.load(open(d+'/manifest.json'))['legs']))" "$1"; }
FB39=$(for x in $(legs FB36sr); do case $x in TF2) echo -n "TF24rm ";; *) echo -n "$x ";; esac; done)
say "B44 pool $(echo $B44 | wc -w) legs; B53 $(echo $B53 | wc -w); FB39 $(echo $FB39 | wc -w)"

has B53sr || run python scripts/blend.py stack $B53 --rank-logit --C 0.1 --write B53sr --description "B53sr: B44 pool with TF2 -> TF24rm" \
  --notes "$N TWIN B44sr (TF2 -> TF24rm). PREDICT OOF >= 0.951861."
has B54sr || run python scripts/blend.py stack $B44 TF4 --rank-logit --C 0.1 --write B54sr --description "B54sr: B44 pool + TF4 as its own leg" \
  --notes "$N TWIN B53sr (TF24rm -> TF2 and TF4 as separate legs). PREDICT OOF within 0.00002 of B53sr."
has FB39sr || run python scripts/blend.py stack $FB39 --rank-logit --C 0.1 --write FB39sr --description "FB39sr: FB36sr legs with TF2 -> TF24rm" \
  --notes "$N TWIN FB36sr (TF2 -> TF24rm). PREDICT OOF >= 0.952313."

for t in B53sr FB39sr TF24rm B54sr TF4; do has $t && python scripts/submit_scheduler.py enqueue $t 2>&1 | grep -v outdated; done
python scripts/submit_scheduler.py list 2>&1 | grep -v outdated | sed -n '/run order/,$p' | head -16
say "CHAIN_DONE"
