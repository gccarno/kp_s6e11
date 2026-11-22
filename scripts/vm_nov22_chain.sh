#!/bin/bash
# Nov 22 on oci-free (README 2026-11-22): pool floor + Final B on the quality pool -> queue. No fits.
#   tmux new -d -s n22 'bash scripts/vm_nov22_chain.sh 2>&1 | tee -a logs/nov22_chain.log'
set -u
cd "$(dirname "$0")/.."
export PATH="$PWD/.venv/bin:$PATH"
say() { echo "[$(date -u +%H:%MZ)] $*"; }
N="PRE-REGISTERED README 2026-11-22."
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

QUAL=$(pool 0.949)
NOSEED=$(for x in $QUAL; do case $x in GB5s2|GB5s3|GB5s4|DK1s1|DG4s1|DG4s2) ;; *) echo -n "$x ";; esac; done)
FB28=$(legs FB28sr)
PUB=$(for x in $FB28; do case $x in P_*) echo -n "$x ";; esac; done)
FBU=$(echo $FB28 $QUAL | tr ' ' '\n' | awk 'NF && !s[$0]++' | tr '\n' ' ')
say "quality $(echo $QUAL | wc -w); noseed $(echo $NOSEED | wc -w); FB28 public $(echo $PUB | wc -w); FB28+qual $(echo $FBU | wc -w)"

st() { local tag=$1 C=$2 desc=$3 note=$4; shift 4
  has $tag || run python scripts/blend.py stack "$@" --rank-logit --C $C --write $tag --description "$tag: $desc" --notes "$N $note"; }
st B46sr 0.1 "own pool, OOF floor 0.950, C 0.1" "TWIN B44sr (floor 0.949 -> 0.950). PREDICT OOF within 0.00003 of 0.951831." $(pool 0.950)
st B47sr 0.1 "own pool, OOF floor 0.9505, C 0.1" "TWIN B44sr (floor 0.949 -> 0.9505). PREDICT OOF below B44sr." $(pool 0.9505)
st B48sr 0.1 "own pool, OOF floor 0.9485, C 0.1" "TWIN B44sr (floor 0.949 -> 0.9485). PREDICT OOF within 0.00003 of B44sr." $(pool 0.9485)
st B49sr 0.1 "own pool, OOF floor 0.948, C 0.1" "TWIN B44sr (floor 0.949 -> 0.948). PREDICT OOF within 0.00003 of B44sr." $(pool 0.948)
st B50sr 0.3 "B44 pool, C 0.3" "TWIN B44sr (C 0.1 -> 0.3). PREDICT OOF below B44sr." $QUAL
st B51sr 0.03 "B44 pool, C 0.03" "TWIN B44sr (C 0.1 -> 0.03). PREDICT OOF below B44sr." $QUAL
st B52sr 0.1 "B44 pool minus 6 seed copies" "TWIN B44sr (- GB5s2-4 DK1s1 DG4s1-2). PREDICT OOF within 0.00002 of B44sr." $NOSEED
st FB35sr 0.1 "FB28sr legs + B44 quality pool, C 0.1" "TWIN FB28sr (+ B44 pool). PREDICT OOF >= 0.952230 + 0.00002." $FBU
st FB36sr 0.1 "FB28 public legs + B44 quality pool, C 0.1" "TWIN FB28sr (own legs B34 -> B44 pool). PREDICT OOF >= 0.952230 + 0.00002." $PUB $QUAL
has FB38rm || run python scripts/blend.py write FB28sr B44sr --tag FB38rm --description "FB38rm: rank mean of FB28sr and B44sr" --notes "$N TWIN FB28sr (+ B44sr, rank mean). PREDICT OOF below FB28sr."

ORDER="B46sr FB36sr FB35sr B48sr B49sr B52sr B47sr B50sr B51sr FB38rm F4 GL8 NL7 NL15"
python scripts/submit_scheduler.py remove $(for t in $ORDER; do has $t && echo $t; done) 2>&1 | grep -v outdated | grep -c removed
for t in $ORDER; do has $t && python scripts/submit_scheduler.py enqueue $t 2>&1 | grep -v outdated; done
python scripts/submit_scheduler.py list 2>&1 | grep -v outdated | sed -n '/run order/,$p' | head -12
python scripts/submit_scheduler.py run --dry-run 2>&1 | grep -v outdated | tail -1
say "CHAIN_DONE"
