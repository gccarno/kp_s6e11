#!/bin/bash
# Nov 17 (b) on oci-free (README 2026-11-17 (b)): full_refit fits -> blends -> queue (tonight + Nov 18).
#   tmux new -d -s n17b 'bash scripts/vm_nov17b_chain.sh 2>&1 | tee -a logs/nov17b_chain.log'
set -u
cd "$(dirname "$0")/.."
export PATH="$PWD/.venv/bin:$PATH"
C=.kaggle_output/n15cfg
say() { echo "[$(date -u +%H:%MZ)] $*"; }
N="PRE-REGISTERED README 2026-11-17 (b)."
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
C=.kaggle_output/n17cfg; mkdir -p "$C"
python - <<'P'
import json
T = {"GL6": "e9faada9", "GB5": "5a8ff2d0", "DK6": "adb1234c", "LGI3": "34aac22a", "DK7": "e3da01d5",
     "GLI1": "40da2d3c", "LGI4": "c8538175", "GB6": "2cd1472e", "GB1": "7d376d71", "DK2": "d28a41de"}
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
    --notes "$N TWIN $1. PREDICT OOF bit-identical to $1; public +0.0000-0.0002 over the twin. GATE sign test over the solo pairs. $2" \
    2>&1 | grep -E "strict-twin|OOF AUC =.*features|full refit|Appended|Error|error"
}
for t in GL6 GB5 DK6 LGI3 DK7 GLI1; do fit $t ""; done
for t in LGI4 GB6 GB1 DK2; do fit $t "NOSUBMIT (leg of B28sr)"; done

R="DK6r GB1r DK7r DK2r Z1 GB6r GB5r TF2 LGI3r GLI1r LGI4r"   # B26sr legs, refit where we can
if has GB5r DK6r DK7r LGI3r GLI1r LGI4r GB6r GB1r DK2r; then
  has B28sr || run python scripts/blend.py stack $R --rank-logit --C 0.01 --write B28sr --description "B28sr: B26sr with full-refit test files (GB5r for GB5bag)" --notes "$N TWIN B26sr (test files). PREDICT OOF within 0.00003 of 0.951585."
  has B30rm || { has B28sr && run python scripts/blend.py write B26sr B28sr --tag B30rm --description "B30rm: rank mean of B26sr (fold-mean tests) and B28sr (refit tests)" --notes "$N TWIN B26sr (+ B28sr). PREDICT OOF about 0.95159."; }
  FB25=$(for x in $(legs FB24sr); do case $x in DK6|GB1|DK7|DK2|GB6|LGI3|LGI4|GLI1) echo -n "${x}r ";; *) echo -n "$x ";; esac; done)
  has FB25sr || run python scripts/blend.py stack $FB25 --rank-logit --C 0.01 --write FB25sr --description "FB25sr: FB24sr with full-refit test files for 8 of our legs" --notes "$N TWIN FB24sr (test files). PREDICT OOF identical, 0.952195."
fi
has GB5r DK6r LGI3r && { has B29rm || run python scripts/blend.py write GB5r TF2 DK6r LGI3r --tag B29rm --description "B29rm: B21rm with full-refit legs (GB5r for GB5bag)" --notes "$N TWIN B21rm (test files). PREDICT OOF within 0.00003 of 0.951693."; }

ORDER="B28sr FB25sr B29rm GB5r DK6r LGI3r FB23sr FB24sr B26sr B27rm B30rm GL6r DK7r GLI1r B24sr B25sr F4 GL8 NL7 NL15"
python scripts/submit_scheduler.py remove $(for t in $ORDER; do has $t && echo $t; done) 2>&1 | grep -v outdated | grep -c removed
for t in $ORDER; do has $t && python scripts/submit_scheduler.py enqueue $t 2>&1 | grep -v outdated; done
python scripts/submit_scheduler.py list 2>&1 | grep -v outdated | sed -n '/run order/,$p' | head -12
python scripts/submit_scheduler.py run --dry-run 2>&1 | grep -v outdated | tail -1
say "CHAIN_DONE"
