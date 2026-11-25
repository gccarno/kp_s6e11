#!/bin/bash
# Nov 25 (d) on oci-free (README 2026-11-25 (d)): FB55sr's shape (C, which new members, + one xiffly, + TF4),
# a FB55/FB28 rank-mean hedge, and B58sr's C -> queue. Blends only.
#   tmux new -d -s n25b 'bash scripts/vm_nov25b_chain.sh 2>&1 | tee -a logs/nov25b_chain.log'
set -u
cd "$(dirname "$0")/.."
export PATH="$PWD/.venv/bin:$PATH"
say() { echo "[$(date -u +%H:%MZ)] $*"; }
N="PRE-REGISTERED README 2026-11-25 (d)."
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

BIZ="P_bizziberri_glm P_bizziberri_lgb3_s1 P_bizziberri_xgb2 P_bizziberri_glmboost P_bizziberri_glmboost_s1"
OTH="P_next2060_glmboost P_next2060_glmboost_pair P_next2060_realmlp P_megayak_mlp P_alexchilto_LightGBM_4_leaves_boosted_from_the_joint"
has FB55sr B58sr FB42sr FB28sr $BIZ $OTH || { say "STOP: a base run is missing"; exit 1; }
F55=$(legs FB55sr); F42=$(legs FB42sr); A=$(legs B58sr)
say "FB55 $(echo $F55 | wc -w) legs; FB42 $(echo $F42 | wc -w); B58 $(echo $A | wc -w)"

st FB56sr 0.03 "FB55sr legs at C 0.03" "TWIN FB55sr (C 0.1 -> 0.03). PREDICT OOF within 0.00003 of FB55sr." $F55
st FB57sr 0.3  "FB55sr legs at C 0.3"  "TWIN FB55sr (C 0.1 -> 0.3). PREDICT OOF within 0.00003 of FB55sr." $F55
st FB58sr 0.1  "FB42sr legs + bizziberri's 5" "TWIN FB55sr (- next2060/megayak/alexchilton 5). PREDICT OOF >= FB42sr + 0.00003." $F42 $BIZ
st FB59sr 0.1  "FB42sr legs + next2060 3 + megayak RealMLP + alexchilton" "TWIN FB55sr (- bizziberri 5). PREDICT OOF >= FB42sr + 0.00003 and >= FB58sr." $F42 $OTH
st FB60sr 0.1  "FB55sr legs + xiffly_10" "TWIN FB55sr (+ xiffly_10). PREDICT OOF within 0.00002 of FB55sr." $F55 P_xiffly_10_xgb_freq_block
st FB61sr 0.1  "FB55sr legs + xiffly_09 (CatBoost)" "TWIN FB55sr (+ xiffly_09). PREDICT OOF >= FB55sr." $F55 P_xiffly_09_catboost_ctr2_group
st FB62sr 0.1  "FB55sr legs + TF4 (three LM legs)" "TWIN FB55sr (+ TF4). PREDICT OOF within 0.00002 of FB55sr." $F55 TF4
has FB64rm || run python scripts/blend.py write FB55sr FB28sr --tag FB64rm --description "FB64rm: rank mean of FB55sr and FB28sr (hedge)" \
  --notes "$N TWIN FB55sr (averaged with FB28sr). PREDICT OOF between FB28sr and FB55sr."
st B61sr  0.03 "B58sr legs at C 0.03" "TWIN B58sr (C 0.1 -> 0.03). PREDICT OOF within 0.00003 of B58sr." $A
st B62sr  0.3  "B58sr legs at C 0.3"  "TWIN B58sr (C 0.1 -> 0.3). PREDICT OOF within 0.00003 of B58sr." $A

NEWT="FB56sr FB57sr FB58sr FB59sr FB60sr FB61sr FB62sr FB64rm B61sr B62sr"
for t in $NEWT; do has $t && say "$t OOF $(oof $t)"; done
# Tonight's order (pre-registered): FB55sr FB48sr, then new runs with OOF >= 0.952400 (best first), then the old queue.
HI=$(for t in $NEWT; do has $t && echo "$(oof $t) $t"; done | awk '$1>=0.9524' | sort -r | awk '{print $2}')
ORDER="FB55sr FB48sr $HI FB50sr FB47sr FB54sr FB51sr FB49sr"
for t in $NEWT; do echo " $HI " | grep -q " $t " || ORDER="$ORDER $t"; done
ORDER="$ORDER F4 GL8 NL7 NL15"
say "order: $ORDER"
python scripts/submit_scheduler.py remove $(for t in $ORDER; do has $t && echo $t; done) 2>&1 | grep -v outdated | grep -c removed
for t in $ORDER; do has $t && python scripts/submit_scheduler.py enqueue $t 2>&1 | grep -v outdated; done
python scripts/submit_scheduler.py list 2>&1 | grep -v outdated | sed -n '/run order/,$p' | head -24
python scripts/submit_scheduler.py run --dry-run 2>&1 | grep -v outdated | tail -1
say "CHAIN_DONE"
