# STATUS — S6E11 (credit-card fraud, ROC AUC)

**Updated 2026-11-22 · Phase 6 (CP6 write-up pending) · deadline 2026-11-30 23:59 UTC (9 days)**

| | |
|---|---|
| Best public | **FB31sr 0.95298 / FB28sr 0.95297** (Final B, C 0.1). Ours only: **B44sr 0.95212** |
| Best OOF, ours only (Final A) | **B44sr 0.951831** · B39sr 0.951779 · B29rm 0.951698 |
| Best OOF, Final B | FB23sr 0.952348 · FB28sr 0.952230 |
| Best single model | GB5 0.950776 OOF. Best public solo: LGI4r 0.95165 |

## What's new (Nov 22)
- **Final A has a new champion: B44sr.** It stacks a pool of our 40 models with OOF ≥ 0.949, against 15 hand-picked before. OOF +0.000205 and public +0.00013 over B34sr.
  - Fitting the weights for 40 models at once picks up small signals that adding models one at a time rejected.
  - The wider pool of 89 (floor 0.945) was worse: the weakest old models add noise.
- **Stack C is settled at 0.1** for both finals; it is the OOF-best in every pool.
- **Widening Final B with all 89 own models failed** (public −0.00014).

## Leaderboard (Nov 22): rank 503 of 2,612
- The crowd at 0.9550–0.9555 submits forks of public files steered by the public board: models fitted on about 195 scored files.
  - Those files' own authors replay them on OOF and find they don't carry to private.
- The honest ceiling is about 0.9526 nested CV. We're at 0.95229 (FB36sr), so the real gap is about 0.0003.
- **Proposed next axis:** add davutkursun's published members to our pool (TabM, RealMLP, newer LMs).
- Q17 recommendation: both finals CV-backed. Details are in the README log for 2026-11-22 (b).

## GPU (week Nov 21–27): TF4 finishing, DL1 starting
- **TF4** (TF2 re-run with seed 7): folds 0–3 done (0.9489 / 0.9502 / 0.9557 / f3). Fold 4 is queued on Kaggle; when it's done the chain builds TF24rm, B53sr, B54sr and FB39sr.
- **DL1, a different LM:** the same recipe on **distilgpt2** (half the depth, different pretrained weights, same tokenizer). It's the backbone the GReaT examples use. The aim is variety for the stack, not a stronger solo model.
  - Order: DTR (its own replica on the original rows, ~1.1 h), then fold 0, then a gate (≥ 0.9470), then folds 1–4 (~1.7 h each). ETA ~03:30Z Nov 23.
  - It's adopted if it adds ≥ +0.00003 OOF to the B44 pool (B55sr) or ≥ +0.00002 to FB36 (FB40sr).
- Everything is banked behind tonight's 10.
- Check: `ssh oci-free tail -20 /data/kp_s6e11/logs/dlm_chain.log` (and `tf4_chain.log`).

## Tonight (Nov 22 23:15Z): building on oci-free, blends only
- **Final A, where to set the floor:**
  - B47sr (0.9505, 22 legs) · B46sr (0.950, 35) · B48sr (0.9485, 49) · B49sr (0.948, 59);
  - C check on the B44 pool: B50sr (C 0.3) · B51sr (C 0.03);
  - seed copies dropped: B52sr.
- **Final B rebuilt on the quality pool:**
  - FB35sr: FB28's members plus the B44 pool;
  - FB36sr: FB28's public members plus the B44 pool;
  - FB38rm: rank mean of FB28sr and B44sr.

**Gates:**
- Final A changes floor only if OOF gains ≥ +0.00003 and public is ≥ 0.95212.
- Final B is rebuilt if OOF gains ≥ +0.00002 and public is ≥ 0.95297.

## Next
1. **CP6 write-up.** It needs your approval before Phase 7 (finals):
   - Final A ≈ B44sr family; Final B ≈ FB28 family (or FB35/36);
   - mixed refit and C 0.1 are settled;
   - the Q17 question;
   - this week's LMs: TF4 (seed) and DL1 (distilgpt2).
2. Tomorrow: score the floor bracket and the Final B rebuild.

## Open items
- Dashboard: https://claude.ai/artifact/AK3ntv2PnY1a4YkYEEWMfV
- Check the VM: `ssh oci-free tail -30 /data/kp_s6e11/logs/nov22_chain.log`
