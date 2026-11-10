# STATUS — S6E11 (credit-card fraud, ROC AUC)

**Updated 2026-11-10 01:45Z · Phase 5: representation + target-first LM · deadline 2026-11-30 23:59 UTC (20 days)**

| | |
|---|---|
| Best public | **FB1st 0.95186** (Final B, with the public LM; ~rank 255). Ours only: **B7st 0.95092** (DK1 0.95071) |
| Leaderboard | top 0.95328 · rank 100 0.95275 · rank 250 0.95188 → Final B 0.0009 short of rank 100 |
| Base | **DK1** (adopted Nov 8) |
| Best OOF, ours only (Final A) | **B7rm** rank mean DK1 DK6 GB1 DK7 DK2 Z1: **0.95077** (old ceiling 0.95055) |
| Best OOF, Final B | **FB3rm** DK1 + public target-first LM: **0.95152** |
| CPU now | **DK9** (DK7 + lead keys) on Kaggle CPU |
| GPU now | **TF1 f2, f3** running (~3.2 h each), f4 next. f0 0.94703, f1 0.94956 |
| GPU this week (Nov 7–13) | ~11 h + TFR 2.2 h + TF1 ~16 h ≈ **29 of 30 h** |

## What's new (Nov 10)
- **Nov 9's 10 all landed where OOF said.** The public LM's +0.001 is real on the leaderboard (FB1st 0.95186). B7st 0.95092 is our best ours-only public score.
- **Our own LM (TF1), folds 0–1:** 0.94703 and 0.94956, inside the prediction. It's ~0.0013 per fold below the public LM (3 epochs vs their 8). Early blend read: **it gets ~55% of the public LM's gain** (+0.00046 over DK1 vs +0.0008).
- Nov 8: M2 (MLP) 0.95087 public was a 2.4 SD public-only draw; kept at its OOF weight.

## Submissions
- **Nov 9 (scored):** FB1st .95186 · FB3rm .95179 · FB2st .95178 · B7st .95092 · B7rm .95088 · DK5 .95084 · DK7 .95073 · GB1 .95070 · DK6 .95069 · DK8 .95025
- **Tonight (Nov 10), pre-registered:** B8rm · B8st · B8wr (ours + TF1) · TF1 solo · FB4st · FB5rm (public LM + TF1) · DK9 · B9rm · FB6st · B8stM. Built once TF1 merges (~09Z).

## Next
1. f2/f3 done (~04:45Z) → launch f4 → merge TF1 (~09Z) → Gate 2 → build and queue the 10.
2. **Next GPU week (Nov 14, ~30 h): TF2**, closing the gap to the public LM. More epochs (5 ep ≈ 5.3 h/fold) and save fold weights this time.
3. DK9 → Gate 2 → into B9rm.

## Open items
- Dashboard: https://claude.ai/artifact/AK3ntv2PnY1a4YkYEEWMfV
