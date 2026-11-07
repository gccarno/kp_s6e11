# STATUS — S6E11 (credit-card fraud, ROC AUC)

**Updated 2026-11-07 21:00Z · Phase 3 + GPU track · deadline 2026-11-30 23:59 UTC (23 days)**

| | |
|---|---|
| Best public | **B1st** (logit stack DG4 Z1 X2 K2 M1): OOF 0.94934, public **0.94915**. Rank ~432 / 947 |
| Leaderboard | top 0.95300 · rank 100 0.95237 · copied-stack crowd at 0.95287 → **we're 0.003 short** |
| Base | DG4 (OOF 0.94916, public 0.94895) → **DK1 candidate (OOF 0.95048, +0.0013)**, adopt at checkpoint |
| Best OOF | **B4st** = stack DK1 + pool: OOF **0.95053** (DK1 weight 0.78) |
| CPU now | idle (DK1 collected) |
| GPU now (1/2) | **LT1f4** launched 20:56Z (~1.5 h); then merge 5 folds → LT1 → Gate 2 |
| GPU this week (from Nov 7) | ~6 h used + ~1.5 h running, out of ~30 h |

## What's new (Nov 7 evening)
- **DK1 (TE'd digit keys) is the biggest single step since DG4:** +0.00132 OOF, and every fold is up. Gate 1 and Gate 2 both pass. The int part and the cents get their own fraud rates, which positional digits couldn't isolate.
- **TA1** passed Gate 2 on the old pool, but DK1 covers it (stack weight ≈ 0 now).
- **The old pool is redundant next to DK1.** B4st is only +0.00005 over DK1 solo. The members need retraining on DK1 features to matter.
- **LT1 folds 0–3:** AUC 0.941–0.947, a steady 0.006–0.007 below DG4 on every fold.

## Tonight (23:15Z, 7 slots)
DK1 · B4st · B3st · TA1 · Z1 · X2 · K2. DK1 is the key read: does +0.0013 OOF hold on public?

## Next (needs checkpoint approval)
1. Adopt DK1 as base if public confirms. Rerun `eda_report.py`.
2. Rebuild the pool on DK1 features: XGB, CatBoost, MLP on Kaggle GPU, plus a GLM member (the public notebook's largest stack weight).
3. Extend digit keys: more key types (thousands, last digit), and keys for the integer columns' pairs.
4. GPU: LT1 merge → Gate 2; then text_first from R0.

## Open items
- Dashboard: https://claude.ai/artifact/AK3ntv2PnY1a4YkYEEWMfV
