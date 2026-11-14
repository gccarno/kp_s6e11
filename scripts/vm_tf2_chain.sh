#!/bin/bash
# Nov 14 TF2 chain, run on oci-free in tmux (the laptop's background watchers keep getting
# killed under memory pressure). Pre-registered in README 2026-11-14 (c).
#   1. wait for TF2af1/TF2af2 (launched from the laptop) -> launch TF2af3/TF2af4 -> collect f1, f2
#   2. wait for f3/f4 -> launch TF2b fold 0 on the freed GPU -> collect f3, f4
#   3. merge TF2a + f1..f4 into TF2 -> gate 2 -> nine blends (scripts/vm_tf2_blends.sh)
#   4. queue: if every fold beats TF1's same fold and it is before 22:45Z, put the new runs at
#      the head of tonight's queue; otherwise leave tonight alone and queue them after the cron.
# Configs live in .kaggle_output/tf2cfg/ (copied from the laptop; gitignored).
#   tmux new -d -s tf2 'bash scripts/vm_tf2_chain.sh 2>&1 | tee -a logs/tf2_chain.log'
set -u
cd "$(dirname "$0")/.."
export PATH="$PWD/.venv/bin:$PATH"
C=.kaggle_output/tf2cfg
ts() { date -u +%H:%MZ; }
say() { echo "[$(ts)] $*"; }

status() { kaggle kernels status "gcarno/s6e11-$1" 2>&1 | grep -oE 'Status\.[A-Z_]+' | cut -d. -f2; }
wait_done() {   # blocks until every named kernel has left QUEUED/RUNNING
  for k in "$@"; do
    while :; do
      s=$(status "$k")
      case "$s" in RUNNING|QUEUED|"") sleep 300 ;; *) say "$k finished: $s"; break ;; esac
    done
  done
}
launch() {      # tag, diff-vs tag, projected hours, description, notes
  python scripts/collect_run.py --cfg "$C/$1.json" --diff-vs "$C/$2.json" --launch-only \
    --accelerator NvidiaTeslaT4 --projected-hours "$3" --description "$4" --notes "$5" 2>&1 | grep -v outdated
}
adopt() {       # tag, diff-vs tag, description, notes
  python scripts/collect_run.py --adopt --cfg "$C/$1.json" --diff-vs "$C/$2.json" \
    --description "$3" --notes "$4" 2>&1 | grep -v outdated | cut -c1-300 | tail -4
}
FN="PART of TF2 (merge_folds). PRE-REGISTERED README 2026-11-14 (c). GATE fold AUC above TF1's same fold. NOSUBMIT"
fold_desc() { echo "TF2af$1: TF2a cfg (target-first LM, pos_oversample 3), fold $1"; }

say "chain start at $(git rev-parse --short HEAD)"
wait_done tf2af1 tf2af2
for k in 3 4; do launch TF2af$k TF2a 3.4 "$(fold_desc $k)" "$FN"; done
for k in 1 2; do adopt TF2af$k TF2a "$(fold_desc $k)" "$FN"; done

wait_done tf2af3 tf2af4
launch TF2b TF1f0_sw 4.9 "TF2b: TF1f0 at 6 epochs (save_weights), fold 0" \
  "PRE-REGISTERED README 2026-11-11 / 2026-11-14 (c): probe for TF3 (oversample + 6 epochs). PREDICT 0.9478-0.9485. NOSUBMIT (one fold)"
for k in 3 4; do adopt TF2af$k TF2a "$(fold_desc $k)" "$FN"; done

# Fold check: each fold must beat TF1's same fold.
python - <<'E' > /tmp/tf2_foldcheck.txt
import csv
rows = {r["run_tag"]: r for r in csv.DictReader(open("experiments/runs.csv", encoding="utf-8"))}
bar = {1: 0.949558, 2: 0.953529, 3: 0.947915, 4: 0.943842}
ok = True
for k, b in bar.items():
    r = rows.get(f"TF2af{k}")
    v = float(r["final_oof_auc"]) if r and r.get("final_oof_auc") else None
    good = v is not None and v > b
    ok &= good
    print(f"fold {k}: {v} vs TF1 {b} -> {'ok' if good else 'FAIL'}")
print("FOLDS_OK" if ok else "FOLDS_BAD")
E
cat /tmp/tf2_foldcheck.txt
have_all=$(python -c "
import csv; t={r['run_tag'] for r in csv.DictReader(open('experiments/runs.csv',encoding='utf-8'))}
print(all(f'TF2af{k}' in t for k in (1,2,3,4)))")
if [ "$have_all" != True ]; then say "STOP: a fold is missing; no merge, queue untouched"; exit 1; fi

python scripts/merge_folds.py --tag TF2 --parts TF2a TF2af1 TF2af2 TF2af3 TF2af4 \
  --description "TF2: target-first LM with pos_oversample 3, 5 folds merged" \
  --notes "PRE-REGISTERED README 2026-11-14 (c). TWIN TF1 (pos_oversample 3). PREDICT OOF 0.9500-0.9508. GATE Gate 2 vs B11rm legs: ADD > 2 sd and SWAP > 0." 2>&1 | tail -6
bash scripts/vm_tf2_blends.sh

NEW_TONIGHT="FB17sr B15cl TF2 B16rm B15rm FB18rm"
OLD_TONIGHT="FB16rm FB15rm B11cl"
NEW_LATER="B17rm B15sr B18cl FB19sr"
OLD_LATER="B14cl B11st PR3 F4 GL8 NL7 NL15"
exists() { python -c "
import csv,sys; t={r['run_tag'] for r in csv.DictReader(open('experiments/runs.csv',encoding='utf-8'))}
sys.exit(0 if sys.argv[1] in t else 1)" "$1"; }
enq() { for t in "$@"; do exists "$t" && python scripts/submit_scheduler.py enqueue "$t" 2>&1 | grep -v outdated; done; }

now=$(date -u +%H%M)
if grep -q FOLDS_OK /tmp/tf2_foldcheck.txt && [ "$now" -lt 2245 ]; then
  say "re-ordering tonight's queue"
  python scripts/submit_scheduler.py remove $OLD_TONIGHT $OLD_LATER 2>&1 | grep -v outdated
  enq $NEW_TONIGHT $OLD_TONIGHT $NEW_LATER $OLD_LATER
else
  say "tonight left as banked (fold check or clock); new runs queue after the 23:15Z cron"
  while [ "$(date -u +%H%M)" -lt 2340 ] && [ "$(date -u +%H%M)" -ge 1200 ]; do sleep 300; done
  enq $NEW_TONIGHT $NEW_LATER
fi
python scripts/submit_scheduler.py list 2>&1 | grep -v outdated
python scripts/submit_scheduler.py run --dry-run 2>&1 | grep -v outdated | tail -15
say "CHAIN_DONE"
