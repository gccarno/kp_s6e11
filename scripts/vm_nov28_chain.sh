#!/bin/bash
# Nov 28 on oci-free (README 2026-11-28): 57 new public members (busyaprime, wenimohamed, dimitriostsiakoulias,
# dariushafshar) on the two current Final B candidates (FB69sr DL1, FB70sr no-DL1) -> queue. Blends only.
#   tmux new -d -s n28 'bash scripts/vm_nov28_chain.sh 2>&1 | tee -a logs/nov28_chain.log'
set -u
cd "$(dirname "$0")/.."
export PATH="$PWD/.venv/bin:$PATH"
say() { echo "[$(date -u +%H:%MZ)] $*"; }
N="PRE-REGISTERED README 2026-11-28."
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

grp() { python -c "
import csv,sys; print(' '.join(r['run_tag'] for r in csv.DictReader(open('experiments/runs.csv',encoding='utf-8')) if r['run_tag'].startswith(sys.argv[1])))" "$1"; }
has FB69sr FB70sr FB28sr || { say "STOP: a base run is missing"; exit 1; }
ALLNEW="$(grp P_busyaprime_) $(grp P_wenimohame_) $(grp P_dimitriost_) $(grp P_dariushafs_gx_)"
say "new members: $(echo $ALLNEW | wc -w)"
# Test-file rule (pre-registered): drop any member with rho_test - rho_oof (vs FB28sr) < -0.01.
python scripts/member_testcheck.py FB28sr $ALLNEW 2>&1 | grep -v outdated | tee /tmp/n28_testcheck.txt | awk '{print $1, $3, $9}'
BAD=$(awk '$9+0 < -0.01 {print $1}' /tmp/n28_testcheck.txt)
say "dropped by the test-file rule: ${BAD:-none}"
keep() { for x in "$@"; do echo " $BAD " | grep -q " $x " || echo -n "$x "; done; }
BUSY=$(keep $(grp P_busyaprime_)); WENI=$(keep $(grp P_wenimohame_)); DIMI=$(keep $(grp P_dimitriost_)); DARI=$(keep $(grp P_dariushafs_gx_))
ALL="$BUSY $WENI $DIMI $DARI"
F69=$(legs FB69sr); F70=$(legs FB70sr)
say "FB69 $(echo $F69 | wc -w); FB70 $(echo $F70 | wc -w); new kept $(echo $ALL | wc -w)"

st FB75sr 0.1 "FB69sr legs + all new members (DL1)" "TWIN FB69sr (+ new). PREDICT OOF +0.00002-0.00006; gate 0.952576." $F69 $ALL
st FB76sr 0.1 "FB70sr legs + all new members (no DL1)" "TWIN FB70sr (+ new). PREDICT OOF +0.00002-0.00006; gate 0.952467." $F70 $ALL
st FB77sr 0.1 "FB69sr legs + busyaprime" "TWIN FB69sr (+ busyaprime). PREDICT largest single group." $F69 $BUSY
st FB78sr 0.1 "FB69sr legs + wenimohamed" "TWIN FB69sr (+ wenimohamed). PREDICT >= 0." $F69 $WENI
st FB79sr 0.1 "FB69sr legs + dimitriostsiakoulias" "TWIN FB69sr (+ dimitriostsiakoulias). PREDICT >= 0." $F69 $DIMI
st FB80sr 0.1 "FB69sr legs + dariushafshar" "TWIN FB69sr (+ dariushafshar). PREDICT ~ 0." $F69 $DARI
B=$(oof FB69sr); SEL=""; NSEL=0
for g in FB77sr:BUSY FB78sr:WENI FB79sr:DIMI FB80sr:DARI; do t=${g%%:*}; v=${g##*:}
  has $t && python -c "import sys; sys.exit(0 if float(sys.argv[1])-float(sys.argv[2])>=0.00002 else 1)" $(oof $t) $B && { SEL="$SEL ${!v}"; NSEL=$((NSEL+1)); say "group $v passes (+>=0.00002)"; }
done
say "groups selected: $NSEL"
if [ $NSEL -ge 2 ] && [ $NSEL -le 3 ]; then
  st FB81sr 0.1 "FB69sr legs + new groups that add >= +0.00002 alone" "TWIN FB75sr (selected groups only). PREDICT OOF >= FB75sr." $F69 $SEL
  st FB82sr 0.1 "FB70sr legs + the same groups (no DL1)" "TWIN FB76sr (selected groups only). PREDICT OOF >= FB76sr." $F70 $SEL
  has FB81sr FB82sr && { has FB83rm || run python scripts/blend.py write FB81sr FB82sr --tag FB83rm --description "FB83rm: rank mean of FB81sr and FB82sr (half-DL1 hedge)" --notes "$N PREDICT OOF between FB81sr and FB82sr."; }
else say "FB81/82/83 not built (selection = all or one group)"; fi
st FB84sr 0.03 "FB75sr legs at C 0.03" "TWIN FB75sr (C 0.1 -> 0.03). PREDICT OOF within 0.00003 of FB75sr." $F69 $ALL

NEWT="FB75sr FB76sr FB81sr FB82sr FB83rm FB77sr FB78sr FB79sr FB80sr FB84sr"
for t in $NEWT; do has $t && say "$t OOF $(oof $t)"; done
ORDER="$NEWT NL15"
python scripts/submit_scheduler.py remove $(for t in $ORDER; do has $t && echo $t; done) 2>&1 | grep -v outdated | grep -c removed
for t in $ORDER; do has $t && python scripts/submit_scheduler.py enqueue $t 2>&1 | grep -v outdated; done
python scripts/submit_scheduler.py list 2>&1 | grep -v outdated | sed -n '/run order/,$p' | head -12
python scripts/submit_scheduler.py run --dry-run 2>&1 | grep -v outdated | tail -1
say "CHAIN_DONE"
