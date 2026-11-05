# STATUS — S6E11 (credit-card fraud, ROC AUC)

**Updated 2026-11-05 · Phase 3 (diversity) + GPU track · deadline 2026-11-30 23:59 UTC (25 days)**

| | |
|---|---|
| Champion / base | **DG4**: 3 leaves, hours + age TE, digit features. OOF 3-seed mean 0.94920, public mean 0.94893 |
| Hedge | T5: OOF 0.94818, public 0.94859 (T5 family mean 0.94865) |
| Gate 1 | +0.0007 OOF, frozen · Gate 2 (blend ADD) decides every Phase 3 leg |
| Phase 3 legs so far | Z1 TabPFN-3.5 0.94809 · X2 XGBoost 0.94777 · K2 CatBoost 0.94749 · M1 MLP 0.94683 |
| GPU now (2/2 slots) | **L1** LLM + tabular embeddings (~5.5 h) · **R0** GReaT-style replica, 50 ep (~8.5 h) |
| GPU this week | ~8 h used + ~14 h running ≈ 22 of ~30 h |

## What's new (Nov 5)
- **Checkpoint 2 closed:** the public A/B landed in the "unresolved" band (+0.00028), so DG4 is the base by the pre-registered rule. The digits are what transfers to public.
- **LLM timing (L0t)** on one T4:
  - The embed mode costs 1.1 h per fold.
  - The text modes cost 13–23 h per fold with the writeup's recipe; scoring dominates.
  - The text legs therefore need cuts: one kernel per fold, test scored by a subset of fold models, a last-position-only head for text_last, fewer orders, and a fraction of an epoch.
- **The replica (R0)** is fold-independent, so it runs this week and becomes the starting point for both text legs.

## Next
- Collect L1 and R0. Build the text-leg cuts listed above. Build the Phase 4 blend over DG4, Z1, X2, K2, M1 and L1.
- Week 2 GPU: text_last, then text_first, both from R0.

## Open items
- Dashboard: https://claude.ai/artifact/AK3ntv2PnY1a4YkYEEWMfV
