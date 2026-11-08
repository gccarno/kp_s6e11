# STATUS — S6E11 (credit-card fraud, ROC AUC)

**Updated 2026-11-08 21:25Z · Phase 5: representation + target-first LM · deadline 2026-11-30 23:59 UTC (22 days)**

| | |
|---|---|
| Best public | **DK1**: OOF 0.95048, public **0.95071**. Rank ~452 / 1115 |
| Leaderboard | top 0.95328 · rank 100 0.95275 · rank 250 0.95188 → 0.0020 short of rank 100 |
| Base | **DK1** (adopted Nov 8) |
| Best OOF, ours only (Final A) | **B7rm** rank mean DK1 DK6 GB1 DK7 DK2 Z1: **0.95077** (old ceiling 0.95055) |
| Best OOF, Final B | **FB3rm** DK1 + public target-first LM: **0.95152** |
| CPU now | idle (Track A done) |
| GPU now | **TFR** (compact LM replica, 30 ep on the original rows). Then **TF1 f0–f4** (~2.8 h each) |
| GPU this week (from Nov 7) | ~11 h used + TFR ~2 h + TF1 ~14 h ≈ 27 of ~30 h |

## What's new (Nov 8 night)
- **Read 8 top public notebooks.** The big idea we lacked is a **target-first GPT-2** (label first, every field written given the label, the S6E10 winning recipe).
- **Measured it before building it.** megayak publishes their LM on our exact folds. On our stack: **Gate 2 ADD +0.0010 (12 sd)**, rank corr 0.962 with DK1, stack weight 0.60. That's +0.001 over our ceiling.
- **Built our own: the compact LM** (one learned token per column, softmax over the 1,373 used tokens). Rows are 68 tokens instead of 225: **training 9× faster, scoring 10× faster** than our old text mode.
- **Track A** (GB1 GLM-offset, DK5 counts, DK6 lead-digit keys, DK7 pair keys, DK8 2 leaves): **all fail Gate 1 and pass Gate 2.** None beats DK1 alone, but together they lift the ours-only rank mean to 0.95077.

## Submissions
- **Tonight (Nov 8):** B6st · B5st · DK2 · X3 · M2 · K3 · DK1s1 · DK3 · DK4 · GL1
- **Nov 9:** B7rm · B7st · FB3rm · FB1st · FB2st · DK6 · GB1 · DK7 · DK5 · DK8

## Next
1. TFR → launch TF1 f0, f1 (2 GPUs), then f2–f4. Check every launch 15 minutes in.
2. Merge TF1 → Gate 2 → **ours-only Final A with our own LM**.
3. CPU: exact (unbinned) pair keys in a GLM, as the public notebooks used.

## Open items
- Dashboard: https://claude.ai/artifact/AK3ntv2PnY1a4YkYEEWMfV
