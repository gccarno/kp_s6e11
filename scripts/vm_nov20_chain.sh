#!/bin/bash
# Nov 20 on oci-free (README 2026-11-20): hybrid tests (variance mechanism) + stack C bracket -> queue. No fits.
#   tmux new -d -s n20 'bash scripts/vm_nov20_chain.sh 2>&1 | tee -a logs/nov20_chain.log'
set -u
cd "$(dirname "$0")/.."
export PATH="$PWD/.venv/bin:$PATH"
say() { echo "[$(date -u +%H:%MZ)] $*"; }
N="PRE-REGISTERED README 2026-11-20."
has() { python -c "
import csv,sys; t={r['run_tag'] for r in csv.DictReader(open('experiments/runs.csv',encoding='utf-8'))}
sys.exit(0 if all(a in t for a in sys.argv[1:]) else 1)" "$@"; }
legs() { python -c "
import csv,json,sys
rows=list(csv.DictReader(open('experiments/runs.csv',encoding='utf-8')))
t={r['run_id']:r['run_tag'] for r in rows}
d=[r for r in rows if r['run_tag']==sys.argv[1]][-1]['preds_dir']
print(' '.join(t.get(i, i) for i in json.load(open(d+'/manifest.json'))['legs']))" "$1"; }
run() { echo; echo "##### $*" | cut -c1-200; "$@" 2>&1 | grep -v outdated | tail -4; }
say "chain start at $(git rev-parse --short HEAD)"

# Hybrid tests: rank mean of the fold-mean and refit tests (OOF identical to the twin).
for m in DK6 DK2 DK1 DK7; do
  has ${m}h || run python scripts/blend.py write $m ${m}r --tag ${m}h --description "${m}h: rank mean of ${m} (fold-mean test) and ${m}r (refit test)" --notes "$N TWIN ${m} (test = fold-mean + refit). VARIANCE mechanism: PREDICT OOF identical; public >= ${m}."
done
has GB5h || run python scripts/blend.py write GB5 GB5r --tag GB5h --description "GB5h: rank mean of GB5 (fold-mean test) and GB5r (refit test)" --notes "$N TWIN GB5r (+ fold-mean test). PREDICT OOF identical; public >= GB5r 0.95065."

B34=$(legs B34sr)
B36=$(for x in $B34; do case $x in DK1|DK6|DK7|DK2) echo -n "${x}h ";; *) echo -n "$x ";; esac; done)
has B36sr || run python scripts/blend.py stack $B36 --rank-logit --C 0.1 --write B36sr --description "B36sr: B34sr with the DK legs on hybrid tests" --notes "$N TWIN B34sr (DK test files -> hybrid). PREDICT OOF identical to 0.951626; public >= B34sr 0.95199."
has B35sr || run python scripts/blend.py stack $B34 --rank-logit --C 0.03 --write B35sr --description "B35sr: B34sr legs at C 0.03" --notes "$N TWIN B34sr (C 0.1 -> 0.03). C bracket, finals take the OOF-best. PREDICT OOF within 0.00003 of 0.951626."
has B37sr || run python scripts/blend.py stack $B34 --rank-logit --C 0.3 --write B37sr --description "B37sr: B34sr legs at C 0.3" --notes "$N TWIN B34sr (C 0.1 -> 0.3). C bracket, finals take the OOF-best. PREDICT OOF within 0.00003 of 0.951626."
FB27=$(legs FB27sr)
has FB28sr || run python scripts/blend.py stack $FB27 --rank-logit --C 0.1 --write FB28sr --description "FB28sr: FB27sr at C 0.1" --notes "$N TWIN FB27sr (C 0.01 -> 0.1). PREDICT OOF >= 0.952195; public >= FB27sr 0.95285."
FB29=$(for x in $FB27; do case $x in DK1|DK6|DK7|DK2) echo -n "${x}h ";; *) echo -n "$x ";; esac; done)
has FB29sr || run python scripts/blend.py stack $FB29 --rank-logit --C 0.1 --write FB29sr --description "FB29sr: FB28sr with the DK legs on hybrid tests" --notes "$N TWIN FB28sr (DK test files -> hybrid). PREDICT OOF identical; public >= FB28sr."

ORDER="B36sr FB28sr B37sr B35sr FB29sr DK6h DK2h DK1h DK7h GB5h F4 GL8 NL7 NL15"
python scripts/submit_scheduler.py remove $(for t in $ORDER; do has $t && echo $t; done) 2>&1 | grep -v outdated | grep -c removed
for t in $ORDER; do has $t && python scripts/submit_scheduler.py enqueue $t 2>&1 | grep -v outdated; done
python scripts/submit_scheduler.py list 2>&1 | grep -v outdated | sed -n '/run order/,$p' | head -12
python scripts/submit_scheduler.py run --dry-run 2>&1 | grep -v outdated | tail -1
say "CHAIN_DONE"
