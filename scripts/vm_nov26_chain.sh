#!/bin/bash
# Nov 26 on oci-free (README 2026-11-26): best Final B file for each D1 answer (DL1 in/out) x base (10 / key 5),
# the three small extras combined, half-DL1 hedges, Final A no-DL1 + TF4 -> queue. Blends only.
#   tmux new -d -s n26 'bash scripts/vm_nov26_chain.sh 2>&1 | tee -a logs/nov26_chain.log'
set -u
cd "$(dirname "$0")/.."
export PATH="$PWD/.venv/bin:$PATH"
say() { echo "[$(date -u +%H:%MZ)] $*"; }
N="PRE-REGISTERED README 2026-11-26."
has() { python -c "
import csv,sys; t={r['run_tag'] for r in csv.DictReader(open('experiments/runs.csv',encoding='utf-8'))}
sys.exit(0 if all(a in t for a in sys.argv[1:]) else 1)" "$@"; }
legs() { python -c "
import csv,json,sys
rows=list(csv.DictReader(open('experiments/runs.csv',encoding='utf-8')))
t={r['run_id']:r['run_tag'] for r in rows}
d=[r for r in rows if r['run_tag']==sys.argv[1]][-1]['preds_dir']
print(' '.join(t.get(i, i) for i in json.load(open(d+'/manifest.json'))['legs']))" "$1"; }
oof() { python -c "
import csv,sys; print([r for r in csv.DictReader(open('experiments/runs.csv',encoding='utf-8')) if r['run_tag']==sys.argv[1]][-1].get('final_oof_auc',''))" "$1"; }
run() { echo; echo "##### $*" | cut -c1-200; "$@" 2>&1 | grep -v outdated | tail -3; }
st() { local tag=$1 C=$2 desc=$3 note=$4; shift 4
  has $tag || run python scripts/blend.py stack "$@" --rank-logit --C $C --write $tag --description "$tag: $desc" --notes "$N $note"; }
say "chain start at $(git rev-parse --short HEAD)"

KEY="P_next2060_glmboost P_next2060_glmboost_pair P_next2060_realmlp P_megayak_mlp P_alexchilto_LightGBM_4_leaves_boosted_from_the_joint"
EXT="TF4 P_xiffly_10_xgb_freq_block P_xiffly_09_catboost_ctr2_group"
has FB28sr FB50sr FB55sr FB59sr B46sr B58sr $KEY $EXT || { say "STOP: a base run is missing"; exit 1; }
F28=$(legs FB28sr); F50=$(legs FB50sr); F55=$(legs FB55sr); F59=$(legs FB59sr); A=$(legs B46sr)
say "FB28 $(echo $F28 | wc -w); FB50 $(echo $F50 | wc -w); FB55 $(echo $F55 | wc -w); FB59 $(echo $F59 | wc -w); B46 $(echo $A | wc -w)"

st FB65sr 0.1 "FB28sr legs + the key 5 new members (no DL1)" "TWIN FB50sr (- bizziberri 5). PREDICT OOF within 0.00002 of FB50sr." $F28 $KEY
st FB66sr 0.1 "FB65sr legs + TF4 + xiffly_10 + xiffly_09" "TWIN FB65sr (+ 3 extras). PREDICT OOF +0.00002-0.00004." $F28 $KEY $EXT
st FB70sr 0.1 "FB50sr legs + TF4 + xiffly_10 + xiffly_09 (no DL1)" "TWIN FB50sr (+ 3 extras). PREDICT OOF +0.00002-0.00004; no-DL1 gate 0.952330." $F50 $EXT
st FB69sr 0.1 "FB55sr legs + TF4 + xiffly_10 + xiffly_09" "TWIN FB55sr (+ 3 extras). PREDICT OOF 0.95246-0.95248; DL1 gate 0.952463." $F55 $EXT
st FB71sr 0.1 "FB59sr legs + TF4 + xiffly_10 + xiffly_09" "TWIN FB59sr (+ 3 extras). PREDICT OOF ~ FB69sr." $F59 $EXT
st FB74sr 0.1 "FB28sr legs + TF4 + xiffly_10 + xiffly_09" "TWIN FB28sr (+ 3 extras). PREDICT OOF +0.00002-0.00004." $F28 $EXT
has FB72rm || run python scripts/blend.py write FB50sr FB55sr --tag FB72rm --description "FB72rm: rank mean of FB50sr and FB55sr (half-DL1 hedge)" --notes "$N PREDICT OOF between FB50sr and FB55sr."
has FB69sr FB70sr && { has FB73rm || run python scripts/blend.py write FB70sr FB69sr --tag FB73rm --description "FB73rm: rank mean of FB70sr and FB69sr (half-DL1 hedge with extras)" --notes "$N PREDICT OOF between FB70sr and FB69sr."; }
st B63sr 0.1 "B46sr legs + TF4 (Final A, no DL1)" "TWIN B46sr (+ TF4). PREDICT OOF within 0.00002 of B46sr." $A TF4
has B64rm || run python scripts/blend.py write B46sr B58sr --tag B64rm --description "B64rm: rank mean of B46sr and B58sr (Final A half-DL1 hedge)" --notes "$N PREDICT OOF between B46sr and B58sr."

NEWT="FB65sr FB66sr FB70sr FB69sr FB71sr FB74sr FB72rm FB73rm B63sr B64rm"
for t in $NEWT; do has $t && say "$t OOF $(oof $t)"; done
ORDER="$NEWT FB47sr FB54sr FB51sr FB49sr FB58sr B61sr B62sr F4 GL8 NL7 NL15"
python scripts/submit_scheduler.py remove $(for t in $ORDER; do has $t && echo $t; done) 2>&1 | grep -v outdated | grep -c removed
for t in $ORDER; do has $t && python scripts/submit_scheduler.py enqueue $t 2>&1 | grep -v outdated; done
python scripts/submit_scheduler.py list 2>&1 | grep -v outdated | sed -n '/run order/,$p' | head -12
python scripts/submit_scheduler.py run --dry-run 2>&1 | grep -v outdated | tail -1
say "CHAIN_DONE"
