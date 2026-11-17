#!/bin/bash
# Nov 17 slate on oci-free (README 2026-11-17). Blends only -> queue.
#   tmux new -d -s n17 'bash scripts/vm_nov17_chain.sh 2>&1 | tee -a logs/nov17_chain.log'
set -u
cd "$(dirname "$0")/.."
export PATH="$PWD/.venv/bin:$PATH"
C=.kaggle_output/n15cfg
say() { echo "[$(date -u +%H:%MZ)] $*"; }
N="PRE-REGISTERED README 2026-11-17."
has() { python -c "
import csv,sys; t={r['run_tag'] for r in csv.DictReader(open('experiments/runs.csv',encoding='utf-8'))}
sys.exit(0 if all(a in t for a in sys.argv[1:]) else 1)" "$@"; }
legs() { python -c "
import csv,json,sys
rows=list(csv.DictReader(open('experiments/runs.csv',encoding='utf-8')))
t={r['run_id']:r['run_tag'] for r in rows}
d=[r for r in rows if r['run_tag']==sys.argv[1]][-1]['preds_dir']
print(' '.join(t.get(i, i) for i in json.load(open(d+'/manifest.json'))['legs']))" "$1"; }
run() { echo; echo "##### $*" | cut -c1-200; "$@" 2>&1 | grep -v outdated | tail -9; }
say "chain start at $(git rev-parse --short HEAD)"
B22="DK1 DK6 GB1 DK7 DK2 Z1 GL4 GB6 GB5bag TF2 LGI1 LGI2 LGI3 GLI1 LGI4"
B26="DK6 GB1 DK7 DK2 Z1 GB6 GB5bag TF2 LGI3 GLI1 LGI4"   # B22 minus the legs B22sr weights below 0
FB21=$(legs FB21sr); FB22=$(legs FB22sr)
has FB23sr || run python scripts/blend.py stack $FB21 LGI4 --rank-logit --C 0.01 --write FB23sr --description "FB23sr: FB21sr + LGI4" --notes "$N TWIN FB21sr (+ LGI4). PREDICT OOF +0.0000-0.0001 over 0.952343."
has FB24sr || run python scripts/blend.py stack $FB22 LGI4 --rank-logit --C 0.01 --write FB24sr --description "FB24sr: FB22sr (no public LMs) + LGI4" --notes "$N TWIN FB22sr (+ LGI4). PREDICT OOF +0.0000-0.0001 over 0.952193."
has B24sr || run python scripts/blend.py stack $B22 --rank-logit --C 0.1 --write B24sr --description "B24sr: B22sr at C 0.1 (weaker shrinkage)" --notes "$N TWIN B22sr (C 0.01 -> 0.1). PREDICT OOF within 0.00005 of 0.951587."
has B25sr || run python scripts/blend.py stack $B22 --rank-logit --C 0.001 --write B25sr --description "B25sr: B22sr at C 0.001 (stronger shrinkage)" --notes "$N TWIN B22sr (C 0.01 -> 0.001). PREDICT OOF 0.95155-0.95162 (toward a rank mean)."
has B26sr || run python scripts/blend.py stack $B26 --rank-logit --C 0.01 --write B26sr --description "B26sr: B22sr without its negative-weight legs (DK1 GL4 LGI1 LGI2)" --notes "$N TWIN B22sr (prune rule). PREDICT OOF within 0.00005 of 0.951587."
has B27rm || run python scripts/blend.py write B22sr B21rm --tag B27rm --description "B27rm: rank mean of B22sr (stack) and B21rm (4-leg rank mean)" --notes "$N TWIN B22sr (+ B21rm). PREDICT OOF 0.95163-0.95172."

ORDER="FB23sr FB24sr B24sr B25sr B26sr B27rm F4 GL8 NL7 NL15"
python scripts/submit_scheduler.py remove $(for t in $ORDER; do has $t && echo $t; done) 2>&1 | grep -v outdated | grep -c removed
for t in $ORDER; do has $t && python scripts/submit_scheduler.py enqueue $t 2>&1 | grep -v outdated; done
python scripts/submit_scheduler.py list 2>&1 | grep -v outdated | sed -n '/run order/,$p' | head -12
python scripts/submit_scheduler.py run --dry-run 2>&1 | grep -v outdated | tail -1
say "CHAIN_DONE"
