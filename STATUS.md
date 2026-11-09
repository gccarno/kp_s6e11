# STATUS — S6E11 (credit-card fraud, ROC AUC)

**Updated 2026-11-09 12:30Z · Phase 5: representation + target-first LM · deadline 2026-11-30 23:59 UTC (21 days)**

| | |
|---|---|
| Best public | **M2** (MLP) 0.95087, but public-only (OOF −0.0016). Best where OOF agrees: **B5st** 0.95080 (DK2 0.95085 is +1.2 SD public-only) · DK1 0.95071 |
| Leaderboard | top 0.95328 · rank 100 0.95275 · rank 250 0.95188 → 0.0020 short of rank 100 |
| Base | **DK1** (adopted Nov 8) |
| Best OOF, ours only (Final A) | **B7rm** rank mean DK1 DK6 GB1 DK7 DK2 Z1: **0.95077** (old ceiling 0.95055) |
| Best OOF, Final B | **FB3rm** DK1 + public target-first LM: **0.95152** |
| CPU now | idle (Track A done) |
| GPU now | **TF1 f0, f1** running (~2.8 h each). TFR done (30 ep, loss 1.79). Then f2–f4 |
| GPU this week (from Nov 7) | ~13 h used + TF1 ~14 h ≈ 27 of ~30 h |

## What's new (Nov 9)
- **Nov 8's 10 scored.** Blends and DK variants land where OOF said (B5st +0.00009, B6st +0.00006, DK1s1 −0.00004 vs DK1).
- **M2 (MLP) is our best public, 0.95087, but it's 0.0016 below DK1 on OOF.** A model that different from DK1 swings ±0.00073 on a 60k public subset; this is a 2.4 SD draw. Kept at its OOF weight; not trusted.
- **TFR replica done** (30 ep, 2.15 h). **TF1 f0, f1 launched.**

## What's new (Nov 8 night)
- **Read 8 top public notebooks.** The big idea we lacked is a **target-first GPT-2** (label first, every field written given the label, the S6E10 winning recipe).
- **Measured it before building it.** megayak publishes their LM on our exact folds. On our stack: **Gate 2 ADD +0.0010 (12 sd)**, rank corr 0.962 with DK1, stack weight 0.60. That's +0.001 over our ceiling.
- **Built our own: the compact LM** (one learned token per column, softmax over the 1,373 used tokens). Rows are 68 tokens instead of 225: **training 9× faster, scoring 10× faster** than our old text mode.
- **Track A** (GB1 GLM-offset, DK5 counts, DK6 lead-digit keys, DK7 pair keys, DK8 2 leaves): **all fail Gate 1 and pass Gate 2.** None beats DK1 alone, but together they lift the ours-only rank mean to 0.95077.

## Submissions
- **Nov 8 (scored):** M2 .95087 · DK2 .95085 · B5st .95080 · B6st .95077 · DK1s1 .95067 · DK3 .95060 · DK4 .95055 · K3 .94999 · X3 .94984 · GL1 .94651
- **Tonight (Nov 9):** B7rm · B7st · FB3rm · FB1st · FB2st · DK6 · GB1 · DK7 · DK5 · DK8

## Next
1. TF1 f0, f1 running → collect with `--adopt`, then launch f2–f4. Check every launch 15 minutes in.
2. **Bank Nov 10's 10 slots** (nothing queued yet).
3. Merge TF1 → Gate 2 → **ours-only Final A with our own LM**.
4. CPU: exact (unbinned) pair keys in a GLM, as the public notebooks used.

## Open items
- Dashboard: https://claude.ai/artifact/AK3ntv2PnY1a4YkYEEWMfV
