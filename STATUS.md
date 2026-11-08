# STATUS — S6E11 (credit-card fraud, ROC AUC)

**Updated 2026-11-08 17:10Z · Phase 3 + GPU track · deadline 2026-11-30 23:59 UTC (23 days)**

| | |
|---|---|
| Best public | **DK1** (DG4 + TE'd digit keys): OOF 0.95048, public **0.95071** (+0.00176 vs DG4). Rank ~452 / 1115 |
| Leaderboard | top 0.95328 · rank 100 0.95275 · rank 250 0.95188 → **we're 0.0020 short of rank 100** |
| Base | DG4 (OOF 0.94916, public 0.94895) → **DK1 candidate (OOF 0.95048, +0.0013)**, adopt at checkpoint |
| Best OOF | **B4st** = stack DK1 + pool: OOF **0.95053** (DK1 weight 0.78) |
| CPU now | idle (DK1 collected) |
| GPU now (0/2) | idle. LT1f4 COMPLETE (not yet collected) → merge 5 folds → LT1 → Gate 2 |
| GPU this week (from Nov 7) | ~6 h used + ~1.5 h running, out of ~30 h |

## What's new (Nov 7 evening)
- **DK1 (TE'd digit keys) is the biggest single step since DG4:** +0.00132 OOF, and every fold is up. Gate 1 and Gate 2 both pass. The int part and the cents get their own fraud rates, which positional digits couldn't isolate.
- **TA1** passed Gate 2 on the old pool, but DK1 covers it (stack weight ≈ 0 now).
- **The old pool is redundant next to DK1.** B4st is only +0.00005 over DK1 solo. The members need retraining on DK1 features to matter.
- **LT1 folds 0–3:** AUC 0.941–0.947, a steady 0.006–0.007 below DG4 on every fold.

## Public reads (Nov 7 23:15Z)
**DK1 0.95071 confirmed** (+0.00176 public vs +0.00132 OOF). B4st 0.95064 (the old pool adds nothing). TA1 0.94947 (public-only +0.0005, provisional). B3st 0.94942.

## Tonight (Nov 8): queue empty, auto-fill would send old L7-family runs

## Next (needs checkpoint approval)
1. Adopt DK1 as base if public confirms. Rerun `eda_report.py`.
2. Rebuild the pool on DK1 features: XGB, CatBoost, MLP on Kaggle GPU, plus a GLM member (the public notebook's largest stack weight).
3. Extend digit keys: more key types (thousands, last digit), and keys for the integer columns' pairs.
4. GPU: LT1 merge → Gate 2; then text_first from R0.

## Open items
- Dashboard: https://claude.ai/artifact/AK3ntv2PnY1a4YkYEEWMfV
