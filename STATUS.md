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

## GPU (week Nov 21–27): TF4 running
- **What:** TF4 is our LM TF2 re-run with a different seed (5 folds × ~3.3 h on a T4, ~16.5 of 30 h).
- **Status:** folds 0 and 1 have been running since 02:00Z. The VM chain then launches folds 2+3 and 4, merges them, and builds TF24rm (TF2 and TF4 averaged), B53sr, B54sr and FB39sr.
- **Banking:** they join the queue behind tonight's 10.
- **When:** about 13:00Z, the chain's ETA.
- Check: `ssh oci-free tail -20 /data/kp_s6e11/logs/tf4_chain.log`
- About 13 h of GPU are left this week, not yet allocated.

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
   - TF2 seed 2 on this week's GPU.
2. Tomorrow: score the floor bracket and the Final B rebuild.

## Open items
- Dashboard: https://claude.ai/artifact/AK3ntv2PnY1a4YkYEEWMfV
- Check the VM: `ssh oci-free tail -30 /data/kp_s6e11/logs/nov22_chain.log`
