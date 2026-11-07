# STATUS — S6E11 (credit-card fraud, ROC AUC)

**Updated 2026-11-07 · Phase 3 + GPU track · deadline 2026-11-30 23:59 UTC (23 days)**

| | |
|---|---|
| Best public | **B1st** (logit stack DG4 Z1 X2 K2 M1): OOF 0.94934, public **0.94915**. Rank ~432 / 947 |
| Leaderboard | top 0.95300 · rank 100 0.95237 · copied-stack crowd at 0.95287 → **we're 0.003 short** |
| Base | DG4: OOF 0.94916, public 0.94895 · hedge T5 |
| Diagnosis | The gap is representation, not diversity. Public notebooks TE **every** column per value (+0.0024) and TE **digit keys** (+0.0015); we TE only hours and age |
| CPU now | **TA1**: DG4 + per-value TE on all 18 non-flag columns (Kaggle CPU kernel) |
| GPU now (2/2) | **LT1f0, LT1f1**: text_last GPT-2 from R0, relaunched after a DataParallel bug fix |
| GPU this week (from Nov 7) | ~0 h used + ≤ 8 h running. Last week ended at ~16.5 / 30 h |

## What's new (Nov 7)
- **The LT1 kernels crashed at the first step.** T4 ×2 split the label-id tensor across GPUs. Fixed (it's now a buffer) and relaunched. They died in minutes, but nobody checked until the week rolled over, so about 13 h of last week's GPU went unused. Every GPU launch is now checked 15 minutes in.
- **The pool blends were submitted:** +0.0002 on public, exactly as OOF predicted.
- **Submission audit:** 50 submissions, no repeated run_id, no byte-identical files.

## Next
1. TA1 result. If it passes: digit keys as TE'd categoricals (`fe_digit_keys`), then a GLM member, then rebuild the pool on the new base.
2. GPU: LT1 folds 2–4 → merge → Gate 2; then text_first from R0. Filler: a second TabPFN (Z1 carries 0.36 of the stack weight).
3. Read the other top notebooks (the 96-key digit-trie, the 0.9521 shallow-tree stack, the 0.95285 wide stack) for anything beyond these two ideas.

## Open items
- Dashboard: https://claude.ai/artifact/AK3ntv2PnY1a4YkYEEWMfV
