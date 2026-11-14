# STATUS — S6E11 (credit-card fraud, ROC AUC)

**Updated 2026-11-14 · Phase 6 (CP6 on Nov 20) · deadline 2026-11-30 23:59 UTC (16 days)**

| | |
|---|---|
| Best public | **FB13sr 0.95274** ≈ FB7sr 0.95273 (Final B; ~rank 100). Ours only: B7st 0.95092 |
| Leaderboard | top 0.95328 · rank 100 0.95275 |
| Base | **DK1** (OOF 0.950482) |
| Best OOF, ours only (Final A) | **B11cl** 0.951096 (B11rm 0.951060) |
| Best OOF, Final B | FB15rm 0.952298 ≈ FB13sr 0.952291 ≈ FB7sr 0.952283 (plateau) |
| Best single model | **GB5** 0.950776 |
| GPU (week Nov 14–20) | running: Z2f0 (3.3 h), TF2a (3.4 h). TF2b (4.9 h) next: Kaggle allows two GPU sessions at a time |

## What's new (Nov 14)
- **CP5 written; Phase 6 open** (README "Checkpoint 5").
- **LM-gap analysis:** a 50/50 rank of GB5 + the public LM gives 0.951624, above every ours-only blend. The LM wins on GB5's *false positives*, driven by age, hours, amount, velocity and risk score. String/token features are not involved.
- **Feature wave 1 all fail:** more leaves (7, 15) and binned numeric-pair rates (3, 6 pairs; also on the GLM) are flat or worse. Capacity and interactions are closed. The LM itself (TF2) is what remains.
- **Blends now run on oci-free** (11 GB RAM; preds synced).

## Tonight (Nov 14 23:15Z), banked — 10/10, dry run clean
FB16rm · FB15rm · B11cl · B14cl · B11st · PR3 · F4 · GL8 · NL7 · NL15.

## Next
1. Relaunch TF2b when Z2f0 finishes. Z2f0's gate is fold 0 ≥ 0.9475. The TF2 rule: TF2a wins if within 0.0003 of TF2b, and the winner runs folds 1–4.
2. Bank Nov 15's slate earlier in the day. Draft feature wave 2 (ideas, not pre-registered): out-of-fold LM-style row likelihoods from cheap generative models (naive Bayes per column, given the label).
3. CP6 (Nov 20): week-4 GPU choice, Final A shape.

## Open items
- gpt2_s2026's public test file comes from the fold-0 model only. Re-fetch if it's updated.
- Dashboard: https://claude.ai/artifact/AK3ntv2PnY1a4YkYEEWMfV
