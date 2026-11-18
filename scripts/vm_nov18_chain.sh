#!/bin/bash
# Nov 18 on oci-free (README 2026-11-18): more full_refit fits -> blends -> queue.
#   tmux new -d -s n18 'bash scripts/vm_nov18_chain.sh 2>&1 | tee -a logs/nov18_chain.log'
set -u
cd "$(dirname "$0")/.."
export PATH="$PWD/.venv/bin:$PATH"
C=.kaggle_output/n15cfg
say() { echo "[$(date -u +%H:%MZ)] $*"; }
N="PRE-REGISTERED README 2026-11-18."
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
C=.kaggle_output/n17cfg; mkdir -p "$C"
python - <<'P'
import json
T = {"DK1": "f5c480cd", "LGI1": "1c484ac6", "GL4": "ed6e9ef5", "LGI2": "97f4d8a1"}
for tag, rid in T.items():
    c = json.load(open(f"experiments/preds/{rid}/cfg.json"))
    assert c["run_tag"] == tag, (tag, c["run_tag"])
    json.dump(c, open(f".kaggle_output/n17cfg/{tag}.json", "w"))
    json.dump(dict(c, run_tag=tag + "r", full_refit=1.1), open(f".kaggle_output/n17cfg/{tag}r.json", "w"))
P
fit() {   # twin tag, extra note
  if has "$1r"; then say "$1r already in runs.csv"; return; fi
  say "fit $1r"
  python scripts/run_local.py --cfg "$C/$1r.json" --diff-vs "$C/$1.json" \
    --description "$1r: $1 + full_refit 1.1 (test from one fit on all rows)" \
    --notes "$N TWIN $1. PREDICT OOF bit-identical to $1; public +0.0000-0.0002 over the twin. GATE sign test over the solo pairs (amended Nov 18: >= 6 of 8). $2" \
    2>&1 | grep -E "strict-twin|OOF AUC =.*features|full refit|Appended|Error|error"
}
fit LGI1 ""
fit DK1 ""
for t in GL4 LGI2; do fit $t "NOSUBMIT (leg of B31sr)"; done

if has DK1r LGI1r GL4r LGI2r; then
  B31="DK1r DK6r GB1r DK7r DK2r Z1 GL4r GB6r GB5r TF2 LGI1r LGI2r LGI3r GLI1r LGI4r"
  has B31sr || run python scripts/blend.py stack $B31 --rank-logit --C 0.01 --write B31sr --description "B31sr: B22sr with full-refit test files on every leg we can refit" --notes "$N TWIN B22sr (test files). PREDICT OOF within 0.00003 of 0.951587; public >= B22sr."
  FB26=$(for x in $(legs FB25sr); do case $x in DK1|GL4|LGI1|LGI2) echo -n "${x}r ";; *) echo -n "$x ";; esac; done)
  has FB26sr || run python scripts/blend.py stack $FB26 --rank-logit --C 0.01 --write FB26sr --description "FB26sr: FB25sr with refit test files for DK1 GL4 LGI1 LGI2 too" --notes "$N TWIN FB25sr (test files). PREDICT OOF within 0.00001 of 0.952195."
fi

ORDER="B31sr FB26sr GL6r DK7r GLI1r DK1r LGI1r B30rm B24sr B25sr F4 GL8 NL7 NL15"
python scripts/submit_scheduler.py remove $(for t in $ORDER; do has $t && echo $t; done) 2>&1 | grep -v outdated | grep -c removed
for t in $ORDER; do has $t && python scripts/submit_scheduler.py enqueue $t 2>&1 | grep -v outdated; done
python scripts/submit_scheduler.py list 2>&1 | grep -v outdated | sed -n '/run order/,$p' | head -12
python scripts/submit_scheduler.py run --dry-run 2>&1 | grep -v outdated | tail -1
say "CHAIN_DONE"
