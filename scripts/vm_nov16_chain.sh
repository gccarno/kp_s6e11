#!/bin/bash
# Nov 16 slate on oci-free (README 2026-11-16). One fit (LGI4) -> gate 2 -> blends -> queue.
#   tmux new -d -s n16 'bash scripts/vm_nov16_chain.sh 2>&1 | tee -a logs/nov16_chain.log'
# Needs .kaggle_output/n15cfg/fb20_legs.txt (written on Windows: strip CR, the Nov 15 bug).
set -u
cd "$(dirname "$0")/.."
export PATH="$PWD/.venv/bin:$PATH"
C=.kaggle_output/n15cfg
say() { echo "[$(date -u +%H:%MZ)] $*"; }
N="PRE-REGISTERED README 2026-11-16."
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

python - <<'E'
import json
dk7 = json.load(open("experiments/preds/e3da01d5/cfg.json"))
json.dump(dk7, open(".kaggle_output/n15cfg/DK7.json", "w"))
json.dump(dict(dk7, run_tag="LGI4", init_run="8ad5cf3f"), open(".kaggle_output/n15cfg/LGI4.json", "w"))
E
if has LGI4; then say "LGI4 already in runs.csv"; else
  say "fit LGI4"
  python scripts/run_local.py --cfg "$C/LGI4.json" --diff-vs "$C/DK7.json" \
    --description "LGI4: DK7 boosted from TF2's OOF logit (init_run)" \
    --notes "$N TWIN DK7. PREDICT 0.9508-0.9512. GATE Gate 1 +0.0007 over DK7; Gate 2 vs GB5bag TF2 DK6: ADD > 2 sd and SWAP > 0." \
    2>&1 | grep -E "strict-twin|fold [0-9]|OOF AUC|Appended|Error|error"
fi
has LGI4 && run python scripts/blend.py gate2 --pool GB5bag TF2 DK6 --cand LGI4 LGI3

B19="DK1 DK6 GB1 DK7 DK2 Z1 GL4 GB6 GB5bag TF2 LGI1 LGI2 LGI3 GLI1"
FB20=$(tr -d '\r' < "$C/fb20_legs.txt")
FB19=$(legs FB19sr)
NEW="LGI1 LGI2 LGI3 GLI1"

has FB20sr || run python scripts/blend.py stack $FB20 --rank-logit --C 0.01 --write FB20sr --description "FB20sr: FB17sr recipe on the refreshed public pool" --notes "PRE-REGISTERED README 2026-11-15 (re-run Nov 16 after the CRLF fix). TWIN FB17sr (pool). PREDICT public +0.00000-0.00005."
has FB21sr || run python scripts/blend.py stack $FB20 $NEW --rank-logit --C 0.01 --write FB21sr --description "FB21sr: FB20sr + lm-init legs" --notes "PRE-REGISTERED README 2026-11-15 (re-run Nov 16). TWIN FB20sr (+ lm-init legs). PREDICT +0.0000-0.0002."
has FB22sr || run python scripts/blend.py stack $FB19 $NEW --rank-logit --C 0.01 --write FB22sr --description "FB22sr: FB19sr (no public LMs) + lm-init legs" --notes "$N TWIN FB19sr (+ lm-init legs). PREDICT OOF +0.0000-0.0001 over 0.952176."
has B21sr || run python scripts/blend.py stack $B19 --rank-logit --C 0.01 --write B21sr --description "B21sr: nested rank-logit stack over the B19cl legs" --notes "$N TWIN B15sr (+ lm-init legs). PREDICT OOF 0.95154-0.95165."
has B21rm || run python scripts/blend.py write GB5bag TF2 DK6 LGI3 --tag B21rm --description "B21rm: rank mean GB5bag + TF2 + DK6 + LGI3" --notes "$N TWIN B20rm (LGI1 -> LGI3). PREDICT OOF within 0.0001 of B20rm."
has B23rm || run python scripts/blend.py write B15sr B19cl --tag B23rm --description "B23rm: rank mean of B15sr and B19cl (the two shapes)" --notes "$N TWIN B19cl (+ B15sr). PREDICT OOF 0.95158-0.95166; public between its parents or above."
if has LGI4; then
  has B22cl || run python scripts/blend.py climb $B19 LGI4 --write B22cl --description "B22cl: nested climb over B19cl legs + LGI4" --notes "$N TWIN B19cl (+ LGI4). PREDICT within 0.0001 of B19cl."
  has B22sr || run python scripts/blend.py stack $B19 LGI4 --rank-logit --C 0.01 --write B22sr --description "B22sr: nested rank-logit stack over B19cl legs + LGI4" --notes "$N TWIN B21sr (+ LGI4). PREDICT within 0.0001 of B21sr."
fi

ORDER="FB21sr FB20sr FB22sr B21sr B23rm B22sr B22cl B21rm LGI4 B11st PR3 F4 GL8 NL7 NL15"
python scripts/submit_scheduler.py remove $(for t in $ORDER; do has $t && echo $t; done) 2>&1 | grep -v outdated | grep -c removed
for t in $ORDER; do has $t && python scripts/submit_scheduler.py enqueue $t 2>&1 | grep -v outdated; done
python scripts/submit_scheduler.py list 2>&1 | grep -v outdated | sed -n '/run order/,$p'
python scripts/submit_scheduler.py run --dry-run 2>&1 | grep -v outdated | tail -2
say "CHAIN_DONE"
