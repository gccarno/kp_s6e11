#!/bin/bash
# Nov 30 on oci-free (README 2026-11-30): final-day slate. 57 members compressed to library-mean legs, C sweep,
# D1 and public-fit hedges -> submitted at once (finals are picked today). Blends only.
#   tmux new -d -s n30 'bash scripts/vm_nov30_chain.sh 2>&1 | tee -a logs/nov30_chain.log'
set -u
cd "$(dirname "$0")/.."
export PATH="$PWD/.venv/bin:$PATH"
say() { echo "[$(date -u +%H:%MZ)] $*"; }
N="PRE-REGISTERED README 2026-11-30."
has() { python -c "
import csv,sys; t={r['run_tag'] for r in csv.DictReader(open('experiments/runs.csv',encoding='utf-8'))}
sys.exit(0 if all(a in t for a in sys.argv[1:]) else 1)" "$@"; }
legs() { python -c "
import csv,json,sys
rows=list(csv.DictReader(open('experiments/runs.csv',encoding='utf-8')))
t={r['run_id']:r['run_tag'] for r in rows}
d=[r for r in rows if r['run_tag']==sys.argv[1]][-1]['preds_dir']
print(' '.join(t.get(i, i) for i in json.load(open(d+'/manifest.json'))['legs']))" "$1"; }
oof() { python -c "
import csv,sys; print([r for r in csv.DictReader(open('experiments/runs.csv',encoding='utf-8')) if r['run_tag']==sys.argv[1]][-1].get('final_oof_auc',''))" "$1"; }
run() { echo; echo "##### $*" | cut -c1-200; "$@" 2>&1 | grep -v outdated | tail -3; }
st() { local tag=$1 C=$2 desc=$3 note=$4; shift 4
  has $tag || run python scripts/blend.py stack "$@" --rank-logit --C $C --write $tag --description "$tag: $desc" --notes "$N $note"; }
say "chain start at $(git rev-parse --short HEAD)"
grp() { python -c "
import csv,sys; print(' '.join(r['run_tag'] for r in csv.DictReader(open('experiments/runs.csv',encoding='utf-8')) if r['run_tag'].startswith(sys.argv[1])))" "$1"; }
wr() { local tag=$1 desc=$2 note=$3; shift 3
  has $tag || run python scripts/blend.py write "$@" --tag $tag --description "$tag: $desc" --notes "$N $note"; }
has FB69sr FB70sr FB75sr FB76sr B46sr B58sr || { say "STOP: a base run is missing"; exit 1; }
F69=$(legs FB69sr); F70=$(legs FB70sr); F75=$(legs FB75sr); F76=$(legs FB76sr)
# Library groups = exactly the members FB75sr kept (test-file rule already applied there).
inF75() { for x in $F75; do case $x in $1*) echo -n "$x ";; esac; done; }
BUSY=$(inF75 P_busyaprime_); WENI=$(inF75 P_wenimohame_); DIMI=$(inF75 P_dimitriost_); DARI=$(inF75 P_dariushafs_gx_)
say "FB69 $(echo $F69|wc -w) FB70 $(echo $F70|wc -w) FB75 $(echo $F75|wc -w) FB76 $(echo $F76|wc -w); busy $(echo $BUSY|wc -w) weni $(echo $WENI|wc -w) dimi $(echo $DIMI|wc -w) dari $(echo $DARI|wc -w)"

wr FLIBbusyrm "rank mean of kept busyaprime members" "NOSUBMIT stack leg." $BUSY
wr FLIBwenirm "rank mean of kept wenimohamed members" "NOSUBMIT stack leg." $WENI
wr FLIBdimirm "rank mean of kept dimitriostsiakoulias members" "NOSUBMIT stack leg." $DIMI
wr FLIBdarirm "rank mean of kept dariushafshar gx members" "NOSUBMIT stack leg." $DARI
wr FLIBallrm "rank mean of all kept new members" "NOSUBMIT stack leg." $BUSY $WENI $DIMI $DARI
LIB4="FLIBbusyrm FLIBwenirm FLIBdimirm FLIBdarirm"

st FB85sr 0.1 "FB69sr legs + 4 library-mean legs (DL1)" "TWIN FB75sr (57 member legs -> 4 library means). PREDICT OOF >= FB69sr 0.952476." $F69 $LIB4
st FB86sr 0.1 "FB70sr legs + 4 library-mean legs (no DL1)" "TWIN FB76sr (57 -> 4 library means). PREDICT OOF >= FB70sr 0.952367." $F70 $LIB4
st FB88sr 0.01 "FB75sr legs at C 0.01" "TWIN FB84sr (C 0.03 -> 0.01). PREDICT OOF >= FB84sr 0.952453." $F75
st FB89sr 0.03 "FB76sr legs at C 0.03" "TWIN FB76sr (C 0.1 -> 0.03). PREDICT +0.00002-0.00004." $F76
st FB87sr 0.1 "FB69sr legs + 1 mean leg of all new members" "TWIN FB85sr (4 library legs -> 1). PREDICT within 0.00002 of FB85sr." $F69 FLIBallrm
wr FB90rm "rank mean of FB69sr and FB70sr (half-DL1 Final B hedge)" "PREDICT OOF between them." FB69sr FB70sr
wr B65rm "rank mean of B46sr and B58sr (half-DL1 Final A hedge)" "PREDICT OOF between them." B46sr B58sr
wr FB91rm "rank mean of FB69sr and FB76sr (CV-best + public-best hedge)" "PREDICT OOF between them." FB69sr FB76sr
st FB92sr 0.1 "FB69sr legs + wenimohamed + dimitriostsiakoulias" "TWIN FB79sr (+ wenimohamed). PREDICT ~ FB79sr 0.952482." $F69 $WENI $DIMI
st FB93sr 0.1 "FB70sr legs + dimitriostsiakoulias (no DL1)" "TWIN FB70sr (+ dimitriostsiakoulias). PREDICT >= FB70sr." $F70 $DIMI

NEWT="FB85sr FB86sr FB88sr FB89sr FB87sr FB90rm B65rm FB91rm FB92sr FB93sr"
for t in $NEWT; do has $t && say "$t OOF $(oof $t)"; done
python scripts/submit_scheduler.py remove $(for t in $NEWT; do has $t && echo $t; done) 2>&1 | grep -v outdated | grep -c removed
for t in $NEWT; do has $t && python scripts/submit_scheduler.py enqueue $t 2>&1 | grep -v outdated; done
python scripts/submit_scheduler.py list 2>&1 | grep -v outdated | sed -n '/run order/,$p' | head -12
# Final day: submit now rather than at the 23:15Z cron, so the scores exist before finals are picked.
python scripts/submit_scheduler.py run 2>&1 | grep -v outdated | tail -4
say "CHAIN_DONE"
