#!/bin/bash
# Nov 25 on oci-free (README 2026-11-25 (b)): Final B member refresh. 20 new public members
# (xiffly, bizziberri, next2060, megayak RealMLP, alexchilton) stacked on FB28 / FB42 legs -> queue.
#   tmux new -d -s n25 'bash scripts/vm_nov25_chain.sh 2>&1 | tee -a logs/nov25_chain.log'
set -u
cd "$(dirname "$0")/.."
export PATH="$PWD/.venv/bin:$PATH"
say() { echo "[$(date -u +%H:%MZ)] $*"; }
N="PRE-REGISTERED README 2026-11-25 (b)."
has() { python -c "
import csv,sys; t={r['run_tag'] for r in csv.DictReader(open('experiments/runs.csv',encoding='utf-8'))}
sys.exit(0 if all(a in t for a in sys.argv[1:]) else 1)" "$@"; }
legs() { python -c "
import csv,json,sys
rows=list(csv.DictReader(open('experiments/runs.csv',encoding='utf-8')))
t={r['run_id']:r['run_tag'] for r in rows}
d=[r for r in rows if r['run_tag']==sys.argv[1]][-1]['preds_dir']
print(' '.join(t.get(i, i) for i in json.load(open(d+'/manifest.json'))['legs']))" "$1"; }
run() { echo; echo "##### $*" | cut -c1-200; "$@" 2>&1 | grep -v outdated | tail -3; }
st() { local tag=$1 C=$2 desc=$3 note=$4; shift 4
  has $tag || run python scripts/blend.py stack "$@" --rank-logit --C $C --write $tag --description "$tag: $desc" --notes "$N $note"; }
say "chain start at $(git rev-parse --short HEAD)"

XIF="P_xiffly_01_xgb_token_plan_v0 P_xiffly_02_xgb_token_plan_v1 P_xiffly_03_xgb_token_plan_v2 P_xiffly_04_xgb_token_plan_v3 P_xiffly_05_xgb_token_plan_x P_xiffly_06_xgb_token_plan_z P_xiffly_07_xgb_token_plan_w P_xiffly_09_catboost_ctr2_group P_xiffly_10_xgb_freq_block P_xiffly_11_posterior_bpe_token"
GBM="P_bizziberri_glm P_bizziberri_lgb3_s1 P_bizziberri_xgb2 P_bizziberri_glmboost P_bizziberri_glmboost_s1 P_next2060_glmboost P_next2060_glmboost_pair P_next2060_realmlp P_megayak_mlp P_alexchilto_LightGBM_4_leaves_boosted_from_the_joint"
NEW="$XIF $GBM"
has $NEW || { say "STOP: a new member is missing from runs.csv"; exit 1; }
B=$(legs FB28sr); OURS=$(for x in $(legs B58sr); do echo -n "$x "; done)
say "FB28 $(echo $B | wc -w) legs; new $(echo $NEW | wc -w); B58 (ours + DL1) $(echo $OURS | wc -w)"

st FB47sr 0.1 "FB28sr legs + 20 new public members" "TWIN FB28sr (+ 20 new members). PREDICT OOF >= 0.952330." $B $NEW
st FB48sr 0.1 "FB28sr legs + DL1 + 20 new public members" "TWIN FB42sr (+ 20 new members). PREDICT OOF >= 0.952463." $B DL1 $NEW
st FB49sr 0.1 "FB28sr legs + xiffly's 10 token-plan members" "TWIN FB28sr (+ xiffly). PREDICT OOF >= 0.952280." $B $XIF
st FB50sr 0.1 "FB28sr legs + 10 GLM-boost/RealMLP members" "TWIN FB28sr (+ GLM-boost/RealMLP). PREDICT OOF >= 0.952280." $B $GBM
st FB51sr 0.3 "FB48sr legs at C 0.3" "TWIN FB48sr (C 0.1 -> 0.3; 96 legs). PREDICT OOF within 0.00003 of FB48sr." $B DL1 $NEW
st FB54sr 0.1 "B58sr legs (ours + DL1) + 20 new public members only" "TWIN B58sr (+ 20 new members). PREDICT OOF between B58sr 0.952018 and FB48sr." $OURS $NEW

ORDER="FB48sr FB47sr FB54sr FB49sr FB50sr FB51sr F4 GL8 NL7 NL15"
python scripts/submit_scheduler.py remove $(for t in $ORDER; do has $t && echo $t; done) 2>&1 | grep -v outdated | grep -c removed
for t in $ORDER; do has $t && python scripts/submit_scheduler.py enqueue $t 2>&1 | grep -v outdated; done
python scripts/submit_scheduler.py list 2>&1 | grep -v outdated | sed -n '/run order/,$p' | head -12
python scripts/submit_scheduler.py run --dry-run 2>&1 | grep -v outdated | tail -1
say "CHAIN_DONE"
