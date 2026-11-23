#!/bin/bash
# Nov 23 on oci-free (README 2026-11-23): TF24rm and DL1 tested on the actual finals' legs
# (Final A = B46sr, Final B = FB28sr) -> queue. Blends only.
#   now: B56sr FB41sr; after the DL1 chain ends (or 22:30Z): FB42sr B57sr FB43sr; then the queue order.
#   tmux new -d -s n23 'bash scripts/vm_nov23_chain.sh 2>&1 | tee -a logs/nov23_chain.log'
set -u
cd "$(dirname "$0")/.."
export PATH="$PWD/.venv/bin:$PATH"
say() { echo "[$(date -u +%H:%MZ)] $*"; }
N="PRE-REGISTERED README 2026-11-23."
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
swap() { for x in $1; do [ "$x" = TF2 ] && echo -n "TF24rm " || echo -n "$x "; done; }
say "chain start at $(git rev-parse --short HEAD)"

A=$(legs B46sr); B=$(legs FB28sr)
say "B46sr $(echo $A | wc -w) legs; FB28sr $(echo $B | wc -w) legs"
A2=$(swap "$A"); B2=$(swap "$B")
st B56sr  "B46sr legs with TF2 -> TF24rm" "TWIN B46sr (TF2 -> TF24rm). PREDICT OOF >= 0.951896." $A2
st FB41sr "FB28sr legs with TF2 -> TF24rm" "TWIN FB28sr (TF2 -> TF24rm). PREDICT OOF >= 0.952250." $B2

# DL1 comes from scripts/vm_dlm_chain.sh (tmux dlm). Wait for it to end, or give up at 22:30Z.
while ! grep -qE 'CHAIN_DONE|GATE FAIL|STOP' logs/dlm_chain.log && [ "$(date -u +%H%M)" -lt 2230 ] && [ "$(date -u +%H%M)" -ge 0100 ]; do sleep 300; done
say "DL1 chain: $(grep -oE 'CHAIN_DONE|FOLD-0 GATE FAIL|STOP.*' logs/dlm_chain.log | tail -1)"
if has DL1; then
  st FB42sr "FB28sr legs + DL1" "TWIN FB28sr (+ DL1). PREDICT OOF >= 0.952250." $B DL1
  st B57sr  "B46sr legs, TF2 -> TF24rm, + DL1" "TWIN B56sr (+ DL1). PREDICT OOF >= B56sr + 0.00002." $A2 DL1
  st FB43sr "FB28sr legs, TF2 -> TF24rm, + DL1" "TWIN FB41sr (+ DL1). PREDICT OOF >= FB41sr + 0.00002." $B2 DL1
fi

ORDER="B53sr FB41sr B56sr B55sr FB42sr B57sr FB43sr DL1 FB39sr TF24rm TF4 B54sr FB40sr F4 GL8 NL7 NL15"
python scripts/submit_scheduler.py remove $(for t in $ORDER; do has $t && echo $t; done) 2>&1 | grep -v outdated | grep -c removed
for t in $ORDER; do has $t && python scripts/submit_scheduler.py enqueue $t 2>&1 | grep -v outdated; done
python scripts/submit_scheduler.py list 2>&1 | grep -v outdated | sed -n '/run order/,$p' | head -12
python scripts/submit_scheduler.py run --dry-run 2>&1 | grep -v outdated | tail -1
say "CHAIN_DONE"
