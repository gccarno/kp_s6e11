#!/bin/bash
# Nov 24 on oci-free (README 2026-11-24): how the three LM legs (TF2, TF4, DL1) should enter the finals'
# legs (Final A = B46sr, Final B = FB28sr) -> queue. Blends only.
#   tmux new -d -s n24 'bash scripts/vm_nov24_chain.sh 2>&1 | tee -a logs/nov24_chain.log'
set -u
cd "$(dirname "$0")/.."
export PATH="$PWD/.venv/bin:$PATH"
say() { echo "[$(date -u +%H:%MZ)] $*"; }
N="PRE-REGISTERED README 2026-11-24."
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
st() { local tag=$1 desc=$2 note=$3; shift 3
  has $tag || run python scripts/blend.py stack "$@" --rank-logit --C 0.1 --write $tag --description "$tag: $desc" --notes "$N $note"; }
sub() { local from=$1 to=$2; shift 2; for x in $*; do if [ "$x" = "$from" ]; then [ -n "$to" ] && echo -n "$to "; else echo -n "$x "; fi; done; return 0; }
say "chain start at $(git rev-parse --short HEAD)"

A=$(legs B46sr); B=$(legs FB28sr)
say "B46sr $(echo $A | wc -w) legs; FB28sr $(echo $B | wc -w) legs"
has LM3rm || run python scripts/blend.py write TF2 TF4 DL1 --tag LM3rm --description "LM3rm: rank mean of our three LMs (TF2, TF4, DL1)" \
  --notes "$N TWIN TF24rm (+ DL1). PREDICT OOF >= 0.9507."
st B58sr  "B46sr legs + DL1" "TWIN B46sr (+ DL1). PREDICT OOF >= +0.0001." $A DL1
st B59sr  "B46sr legs + TF4 + DL1 (three separate LM legs)" "TWIN B57sr (TF24rm -> TF2 and TF4 separate). PREDICT OOF within 0.00002 of B57sr." $A TF4 DL1
st B60sr  "B46sr legs, TF2 -> LM3rm" "TWIN B57sr (TF24rm + DL1 -> one averaged LM leg). PREDICT OOF below B57sr." $(sub TF2 LM3rm $A)
st FB44sr "FB28sr legs, TF1 -> DL1" "TWIN FB28sr (TF1 -> DL1). PREDICT OOF >= +0.0001." $(sub TF1 DL1 $B)
st FB45sr "FB28sr legs, TF1 dropped, TF2 -> TF24rm, + DL1" "TWIN FB43sr (- TF1). PREDICT OOF within 0.00002 of FB43sr." $(sub TF2 TF24rm $(sub TF1 "" $B)) DL1
st FB46sr "FB28sr legs + TF4 + DL1 (three separate LM legs)" "TWIN FB42sr (+ TF4). PREDICT OOF within 0.00002 of FB42sr." $B TF4 DL1

ORDER="B58sr FB44sr B59sr B60sr FB45sr FB46sr LM3rm B54sr TF4 FB40sr F4 GL8 NL7 NL15"
python scripts/submit_scheduler.py remove $(for t in $ORDER; do has $t && echo $t; done) 2>&1 | grep -v outdated | grep -c removed
for t in $ORDER; do has $t && python scripts/submit_scheduler.py enqueue $t 2>&1 | grep -v outdated; done
python scripts/submit_scheduler.py list 2>&1 | grep -v outdated | sed -n '/run order/,$p' | head -12
python scripts/submit_scheduler.py run --dry-run 2>&1 | grep -v outdated | tail -1
say "CHAIN_DONE"
