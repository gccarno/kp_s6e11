#!/bin/bash
# Nov 19 on oci-free (README 2026-11-19): DK6r8 fit -> mixed-refit blends -> queue.
#   tmux new -d -s n19 'bash scripts/vm_nov19_chain.sh 2>&1 | tee -a logs/nov19_chain.log'
set -u
cd "$(dirname "$0")/.."
export PATH="$PWD/.venv/bin:$PATH"
C=.kaggle_output/n15cfg
say() { echo "[$(date -u +%H:%MZ)] $*"; }
N="PRE-REGISTERED README 2026-11-19."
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
C=.kaggle_output/n17cfg
python - <<'P'
import json
c = json.load(open(".kaggle_output/n17cfg/DK6r.json"))
json.dump(dict(c, run_tag="DK6r8", full_refit=0.8), open(".kaggle_output/n17cfg/DK6r8.json", "w"))
P
if has DK6r8; then say "DK6r8 already in runs.csv"; else
  say "fit DK6r8"
  python scripts/run_local.py --cfg "$C/DK6r8.json" --diff-vs "$C/DK6r.json" \
    --description "DK6r8: DK6r with full_refit 0.8 (fewer trees in the refit)" \
    --notes "$N TWIN DK6r (full_refit 1.1 -> 0.8). MECHANISM test: if overshooting trees is why from-scratch boosters lose on refit, fewer trees recovers. PREDICT OOF identical; public > DK6r 0.95026." \
    2>&1 | grep -E "strict-twin|OOF AUC =.*features|full refit|Appended|Error|error"
fi
B32="DK1 DK6 GB1r DK7 DK2 Z1 GL4r GB6r GB5r TF2 LGI1r LGI2r LGI3r GLI1r LGI4r"   # B31sr, DK legs back on fold-mean tests
has B32sr || run python scripts/blend.py stack $B32 --rank-logit --C 0.01 --write B32sr --description "B32sr: B31sr with the from-scratch DK legs on fold-mean tests (mixed refit)" --notes "$N TWIN B31sr (test files of DK1 DK6 DK7 DK2). PREDICT OOF within 0.00003 of 0.951594; public > B31sr 0.95192."
has B34sr || run python scripts/blend.py stack $B32 --rank-logit --C 0.1 --write B34sr --description "B34sr: B32sr at C 0.1" --notes "$N TWIN B32sr (C 0.01 -> 0.1). PREDICT OOF +0.00000-0.00004; public >= B32sr (B24sr was +0.00006 over B22sr)."
FB27=$(for x in $(legs FB26sr); do case $x in DK1r|DK6r|DK7r|DK2r) echo -n "${x%r} ";; *) echo -n "$x ";; esac; done)
has FB27sr || run python scripts/blend.py stack $FB27 --rank-logit --C 0.01 --write FB27sr --description "FB27sr: FB26sr with the from-scratch DK legs on fold-mean tests (mixed refit)" --notes "$N TWIN FB26sr (test files of DK1 DK6 DK7 DK2). PREDICT OOF within 0.00001 of 0.952195; public >= FB26sr 0.95286."

ORDER="B32sr FB27sr B34sr DK2r GB6r GB1r LGI4r GL4r LGI2r DK6r8 F4 GL8 NL7 NL15"
python scripts/submit_scheduler.py remove $(for t in $ORDER; do has $t && echo $t; done) 2>&1 | grep -v outdated | grep -c removed
for t in $ORDER; do has $t && python scripts/submit_scheduler.py enqueue $t 2>&1 | grep -v outdated; done
python scripts/submit_scheduler.py list 2>&1 | grep -v outdated | sed -n '/run order/,$p' | head -12
python scripts/submit_scheduler.py run --dry-run 2>&1 | grep -v outdated | tail -1
say "CHAIN_DONE"
