#!/bin/bash
# Nov 14 TF2 slate (README 2026-11-14 (c)); called by scripts/vm_tf2_chain.sh after TF2 is merged.
set -u
cd "$(dirname "$0")/.."
P=.venv/bin/python   # run from the repo root on oci-free
B="DK1 DK6 GB1 DK7 DK2 Z1 GL4 GB6 GB5bag"
W="NL7 NL15 PR3 F4 GL8"
LM="P_megayak_megayak_lm P_masayakawa_gpt2_target_first_oof"
FB13=$($P -c "
import json,csv
rows=list(csv.DictReader(open('experiments/runs.csv',encoding='utf-8')))
t={r['run_id']:r['run_tag'] for r in rows}
d=[r for r in rows if r['run_tag']=='FB13sr'][-1]['preds_dir']
print(' '.join(t.get(i, i) for i in json.load(open(d+'/manifest.json'))['legs']))")
FB19=$(for x in $FB13; do case $x in P_megayak_megayak_lm|P_masayakawa_gpt2_target_first_oof|P_goodpjw200_gpt2_s2026|P_goodpjw200_lm7) ;; *) echo -n "$x ";; esac; done)
N="PRE-REGISTERED README 2026-11-14 (c)."
run() { echo; echo "##### $*"; "$@" 2>&1 | grep -v 'outdated' | tail -12; }

run $P scripts/blend.py gate2 --pool $B TF1 --cand TF2
run $P scripts/blend.py write $B TF2 --tag B15rm --description "B15rm: B11rm legs with TF1 replaced by TF2 (rank mean)" --notes "$N TWIN B11rm (swap TF1->TF2). PREDICT 0.9513-0.9517."
run $P scripts/blend.py write $B TF1 TF2 --tag B17rm --description "B17rm: B11rm legs + TF2, TF1 kept (rank mean)" --notes "$N TWIN B11rm (add TF2). PREDICT about B15rm."
run $P scripts/blend.py write GB5bag TF2 --tag B16rm --description "B16rm: GB5bag + TF2, 50/50 rank mean" --notes "$N Twin of the LM-gap analysis (GB5 + public LM = 0.951624). PREDICT 0.9512-0.9516."
run $P scripts/blend.py climb $B TF2 --write B15cl --description "B15cl: nested Caruana climb over the B15rm legs" --notes "$N TWIN B11cl (TF1->TF2). PREDICT 0.9514-0.9519."
run $P scripts/blend.py climb $B TF2 $W --write B18cl --description "B18cl: nested climb over B15rm legs + wave-1 legs" --notes "$N TWIN B14cl (TF1->TF2). PREDICT about B15cl."
run $P scripts/blend.py stack $B TF2 --rank-logit --C 0.01 --write B15sr --description "B15sr: nested rank-logit stack (C 0.01) over the B15rm legs" --notes "$N TWIN B15cl (blend shape). PREDICT within 0.0001 of B15cl."
run $P scripts/blend.py write B15cl $LM --tag FB18rm --description "FB18rm: rank mean of B15cl + megayak LM + masaya GPT-2" --notes "$N TWIN FB16rm (B11cl->B15cl). PREDICT 0.9517-0.9521."
run $P scripts/blend.py stack $FB13 TF2 --rank-logit --C 0.01 --write FB17sr --description "FB17sr: FB13sr members + TF2 (nested rank-logit stack, C 0.01)" --notes "$N TWIN FB13sr (+TF2). PREDICT +0.0000-0.0002 over 0.952291."
run $P scripts/blend.py stack $FB19 TF2 --rank-logit --C 0.01 --write FB19sr --description "FB19sr: FB13sr with the 4 public LM members replaced by TF2" --notes "$N TWIN FB13sr (LM source). PREDICT below FB13sr."
echo; echo ALL_DONE
