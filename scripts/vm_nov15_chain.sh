#!/bin/bash
# Nov 15 slate on oci-free (README 2026-11-15). Sequential: the VM has 2 cores.
#   lm-init fits (LGI1, GLI1, LGI3, LGI2) -> gate 2 -> blends -> queue -> collect TF3f0.
#   tmux new -d -s n15 'bash scripts/vm_nov15_chain.sh 2>&1 | tee -a logs/nov15_chain.log'
# Needs .kaggle_output/n15cfg/fb20_legs.txt (FB17sr legs + the refreshed public members).
set -u
cd "$(dirname "$0")/.."
export PATH="$PWD/.venv/bin:$PATH"
C=.kaggle_output/n15cfg
mkdir -p "$C"
say() { echo "[$(date -u +%H:%MZ)] $*"; }
N="PRE-REGISTERED README 2026-11-15."
has() { python -c "
import csv,sys; t={r['run_tag'] for r in csv.DictReader(open('experiments/runs.csv',encoding='utf-8'))}
sys.exit(0 if all(a in t for a in sys.argv[1:]) else 1)" "$@"; }

python - <<'E'
import json
P = lambda r: json.load(open(f"experiments/preds/{r}/cfg.json"))
gb5, dk6, gl6 = P("5a8ff2d0"), P("adb1234c"), P("e9faada9")
out = ".kaggle_output/n15cfg/"
for c in (gb5, dk6, gl6):
    json.dump(c, open(out + c["run_tag"] + ".json", "w"))
lgi1 = dict(gb5, run_tag="LGI1", init_run="8ad5cf3f")
lgi2 = dict(lgi1, run_tag="LGI2", lgb_params=dict(gb5["lgb_params"], num_leaves=7))
lgi3 = dict(dk6, run_tag="LGI3", init_run="8ad5cf3f")
gli1 = dict(gl6, run_tag="GLI1", init_run="8ad5cf3f")
for c in (lgi1, lgi2, lgi3, gli1):
    json.dump(c, open(out + c["run_tag"] + ".json", "w"))
E
say "chain start at $(git rev-parse --short HEAD)"

fit() {   # tag, twin, description, predict
  if has "$1"; then say "$1 already in runs.csv"; return; fi
  say "fit $1"
  python scripts/run_local.py --cfg "$C/$1.json" --diff-vs "$C/$2.json" --description "$3" \
    --notes "$N TWIN $2. $4 GATE Gate 1 +0.0007 over the twin; Gate 2 vs GB5bag TF2 DK6: ADD > 2 sd and SWAP > 0." \
    2>&1 | grep -E "strict-twin|fold [0-9]|OOF AUC|Appended|Error|error"
}
fit LGI1 GB5 "LGI1: GB5 boosted from TF2's OOF logit (init_run; the GLM gets it as a feature)" "PREDICT 0.9512-0.9520."
fit GLI1 GL6 "GLI1: GL6 + TF2's OOF logit as a feature (init_run)" "PREDICT 0.9510-0.9516."
fit LGI3 DK6 "LGI3: DK6 boosted from TF2's OOF logit (init_run)" "PREDICT 0.9510-0.9518."
fit LGI2 LGI1 "LGI2: LGI1 + num_leaves 7" "PREDICT within 0.0001 of LGI1."

NEW=""; for t in LGI1 LGI2 LGI3 GLI1; do has $t && NEW="$NEW $t"; done
say "lm-init legs available:$NEW"
run() { echo; echo "##### $*" | cut -c1-200; "$@" 2>&1 | grep -v outdated | tail -9; }
[ -n "$NEW" ] && run python scripts/blend.py gate2 --pool GB5bag TF2 DK6 --cand $NEW
B15="DK1 DK6 GB1 DK7 DK2 Z1 GL4 GB6 GB5bag TF2"
if [ -n "$NEW" ]; then
  has B19cl || run python scripts/blend.py climb $B15 $NEW --write B19cl --description "B19cl: nested climb over B15rm legs + lm-init legs" --notes "$N TWIN B15cl (+ lm-init legs). PREDICT +0.0000-0.0004 over 0.951608."
fi
if has LGI1 && ! has B20rm; then
  run python scripts/blend.py write GB5bag TF2 DK6 LGI1 --tag B20rm --description "B20rm: rank mean GB5bag + TF2 + DK6 + LGI1" --notes "$N TWIN B15cl's picks (+ LGI1). PREDICT about B19cl."
fi
if [ -s "$C/fb20_legs.txt" ]; then
  FB20=$(cat "$C/fb20_legs.txt")
  has FB20sr || run python scripts/blend.py stack $FB20 --rank-logit --C 0.01 --write FB20sr --description "FB20sr: FB17sr recipe on the refreshed public pool" --notes "$N TWIN FB17sr (pool). PREDICT +0.0000-0.0002 over 0.952311."
  [ -n "$NEW" ] && ! has FB21sr && run python scripts/blend.py stack $FB20 $NEW --rank-logit --C 0.01 --write FB21sr --description "FB21sr: FB20sr + lm-init legs" --notes "$N TWIN FB20sr (+ lm-init legs). PREDICT +0.0000-0.0002."
else
  say "no fb20_legs.txt: FB20sr/FB21sr skipped"
fi

ORDER="FB21sr FB20sr B19cl LGI1 B20rm FB19sr LGI3 GLI1 LGI2 B15sr B18cl B14cl B11st PR3 F4 GL8 NL7 NL15"
requeue() {
  python scripts/submit_scheduler.py remove $(for t in $ORDER; do has $t && echo $t; done) 2>&1 | grep -v outdated | grep -c removed
  for t in $ORDER; do has $t && python scripts/submit_scheduler.py enqueue $t 2>&1 | grep -v outdated; done
}
now=$(date -u +%H%M)
if [ "$now" -lt 2300 ] && [ "$now" -ge 1200 ]; then
  say "re-ordering tonight's queue"; requeue
else
  say "past 23:00Z: waiting for the cron, then queueing for tomorrow"
  while [ "$(date -u +%H%M)" -lt 2340 ] && [ "$(date -u +%H%M)" -ge 1200 ]; do sleep 300; done
  requeue
fi
python scripts/submit_scheduler.py list 2>&1 | grep -v outdated | sed -n '/run order/,$p'
python scripts/submit_scheduler.py run --dry-run 2>&1 | grep -v outdated | tail -2
say "QUEUE_DONE"

# TF3f0 (launched from this VM at ~13:00Z, ~4.9 h)
while :; do
  s=$(kaggle kernels status gcarno/s6e11-tf3f0 2>&1 | grep -oE 'Status\.[A-Z_]+' | cut -d. -f2)
  case "$s" in RUNNING|QUEUED|"") sleep 300 ;; *) say "tf3f0 finished: $s"; break ;; esac
done
python scripts/collect_run.py --adopt --cfg .kaggle_output/tf2cfg/TF3f0.json --diff-vs .kaggle_output/tf2cfg/TF2a.json \
  --description "TF3f0: TF2a + epochs 6 (oversample 3 and 6 epochs together), fold 0" \
  --notes "PRE-REGISTERED README 2026-11-15. HYPOTHESIS the two TF2 levers stack. PREDICT 0.9496-0.9502 (TF2a 0.949226). GATE >= +0.0004 over TF2a -> folds 1-4 next week. NOSUBMIT (one fold)" \
  2>&1 | grep -v outdated | cut -c1-200 | tail -2
say "CHAIN_DONE"
