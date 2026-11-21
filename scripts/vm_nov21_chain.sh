#!/bin/bash
# Nov 21 on oci-free (README 2026-11-21): pool breadth (wide own pool) + stack C bracket -> queue. No fits.
#   tmux new -d -s n21 'bash scripts/vm_nov21_chain.sh 2>&1 | tee -a logs/nov21_chain.log'
set -u
cd "$(dirname "$0")/.."
export PATH="$PWD/.venv/bin:$PATH"
say() { echo "[$(date -u +%H:%MZ)] $*"; }
N="PRE-REGISTERED README 2026-11-21."
has() { python -c "
import csv,sys; t={r['run_tag'] for r in csv.DictReader(open('experiments/runs.csv',encoding='utf-8'))}
sys.exit(0 if all(a in t for a in sys.argv[1:]) else 1)" "$@"; }
legs() { python -c "
import csv,json,sys
rows=list(csv.DictReader(open('experiments/runs.csv',encoding='utf-8')))
t={r['run_id']:r['run_tag'] for r in rows}
d=[r for r in rows if r['run_tag']==sys.argv[1]][-1]['preds_dir']
print(' '.join(t.get(i, i) for i in json.load(open(d+'/manifest.json'))['legs']))" "$1"; }
# Own full-OOF runs with OOF >= $1, one test style per model (mixed refit: Xr for init/GLM, X for scratch DK).
pool() { python -c "
import csv,sys,pathlib
rows=list(csv.DictReader(open('experiments/runs.csv',encoding='utf-8')))
cnt={}
for r in rows: cnt[r['run_tag']]=cnt.get(r['run_tag'],0)+1
last={r['run_tag']:r for r in rows}
ok=[]
for t,r in last.items():
    if cnt[t]!=1 or r['learner'] in ('blend','public') or r['sample_frac']!='1.0': continue
    if len(r['fold_aucs'].split())!=5 or not r['final_oof_auc'] or float(r['final_oof_auc'])<float(sys.argv[1]): continue
    d=pathlib.Path(r['preds_dir'])
    if len(list(d.glob('oof_proba_*.csv')))!=1 or len(list(d.glob('test_proba_*.csv')))!=1: continue
    ok.append(t)
s=set(ok); out=[]
for t in ok:
    if t=='DK6r8': continue
    if t.endswith('r') and t[:-1] in s:            # refit twin present
        if t.startswith('DK'): continue            # scratch booster: keep fold-mean
        out.append(t); continue
    if t+'r' in s and not t.startswith('DK'): continue   # init/GLM: keep refit
    out.append(t)
print(' '.join(out))" "$1"; }
run() { echo; echo "##### $*" | cut -c1-200; "$@" 2>&1 | grep -v outdated | tail -3; }
say "chain start at $(git rev-parse --short HEAD)"

WIDE=$(pool 0.945); QUAL=$(pool 0.949)
say "wide pool: $(echo $WIDE | wc -w) legs; quality pool: $(echo $QUAL | wc -w) legs"
echo "WIDE: $WIDE"
FB28=$(legs FB28sr)
FBW=$(echo $FB28 $WIDE | tr ' ' '\n' | awk '!s[$0]++' | tr '\n' ' ')
say "FB28 legs: $(echo $FB28 | wc -w); FB28 + wide: $(echo $FBW | wc -w)"

st() { local tag=$1 C=$2 desc=$3 note=$4; shift 4
  has $tag || run python scripts/blend.py stack "$@" --rank-logit --C $C --write $tag --description "$tag: $desc" --notes "$N $note"; }
st B39sr 0.1  "wide own pool (OOF >= 0.945, mixed refit), C 0.1" "TWIN B34sr (15 hand-picked legs -> wide pool). PREDICT OOF 0.95163-0.95175; public >= 0.95199." $WIDE
st B40sr 0.03 "wide own pool, C 0.03" "TWIN B39sr (C 0.1 -> 0.03). PREDICT OOF within 0.00005 of B39sr." $WIDE
st B41sr 0.3  "wide own pool, C 0.3" "TWIN B39sr (C 0.1 -> 0.3). PREDICT OOF within 0.00005 of B39sr." $WIDE
st B45sr 1.0  "wide own pool, C 1.0" "TWIN B39sr (C 0.1 -> 1.0). PREDICT OOF within 0.00005 of B39sr." $WIDE
st B44sr 0.1  "quality own pool (OOF >= 0.949, mixed refit), C 0.1" "TWIN B39sr (OOF floor 0.945 -> 0.949). PREDICT OOF within 0.00003 of B39sr." $QUAL
st FB30sr 0.3  "FB28sr legs at C 0.3" "TWIN FB28sr (C 0.1 -> 0.3). PREDICT OOF >= 0.952230." $FB28
st FB31sr 1.0  "FB28sr legs at C 1.0" "TWIN FB30sr (C 0.3 -> 1.0). PREDICT OOF within 0.00003 of FB30sr." $FB28
st FB32sr 0.03 "FB28sr legs at C 0.03" "TWIN FB28sr (C 0.1 -> 0.03). PREDICT OOF below FB28sr." $FB28
st FB33sr 0.1  "FB28sr legs + wide own pool, C 0.1" "TWIN FB28sr (+ wide own pool). PREDICT OOF >= FB28sr + 0.00002." $FBW
st FB34sr 0.3  "FB28sr legs + wide own pool, C 0.3" "TWIN FB33sr (C 0.1 -> 0.3). PREDICT OOF within 0.00003 of FB33sr." $FBW

ORDER="B39sr FB33sr FB30sr B44sr B41sr FB34sr FB31sr B40sr B45sr FB32sr F4 GL8 NL7 NL15"
python scripts/submit_scheduler.py remove $(for t in $ORDER; do has $t && echo $t; done) 2>&1 | grep -v outdated | grep -c removed
for t in $ORDER; do has $t && python scripts/submit_scheduler.py enqueue $t 2>&1 | grep -v outdated; done
python scripts/submit_scheduler.py list 2>&1 | grep -v outdated | sed -n '/run order/,$p' | head -12
python scripts/submit_scheduler.py run --dry-run 2>&1 | grep -v outdated | tail -1
say "CHAIN_DONE"
