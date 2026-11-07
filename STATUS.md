# STATUS — S6E11 (credit-card fraud, ROC AUC)

**Updated 2026-11-07 16:30Z · Phase 3 + GPU track · deadline 2026-11-30 23:59 UTC (23 days)**

| | |
|---|---|
| Best public | **B1st** (logit stack DG4 Z1 X2 K2 M1): OOF 0.94934, public **0.94915**. Rank ~432 / 947 |
| Leaderboard | top 0.95300 · rank 100 0.95237 · copied-stack crowd at 0.95287 → **we're 0.003 short** |
| Base | DG4: OOF 0.94916, public 0.94895 · hedge T5 |
| Best OOF | **B3st** = B1st + TA1: OOF **0.94946** (+0.00012). Queued for tonight |
| CPU now | idle (TA1 collected) |
| GPU now (2/2) | **LT1f2, LT1f3** launched 16:18Z, ~1.5 h each. Fold 4 next |
| GPU this week (from Nov 7) | ~3 h used (LT1f0/f1) + ~3 h running, out of ~30 h |

## What's new (Nov 7 pm)
- **TA1** (per-value TE on all 18 columns): **Gate 1 fail** (+0.00003 solo) but **Gate 2 pass** (ADD +0.00017 at 6.7 sd). In the stack it takes the largest weight. It's a new *view*, not a better base.
- **LT1 folds 0–1 trained cleanly** after the DataParallel fix: AUC 0.941 / 0.944 (DG4 0.948 / 0.950 on the same folds), corr 0.92. Weaker, but different, which is what a blend leg needs.
- **Slate fixed:** R0, L0t (OOF 0.5) and L1 are NOSUBMIT. Tonight's 7 slots: **B3st, TA1**, then the M1, K2, X2, Z1 and O1 legs (OOF→LB pairs).

## Next
1. Tonight 23:15Z: B3st and TA1 public reads.
2. `fe_digit_keys` probe (TE'd digit keys), judged by both Gate 1 and Gate 2 (pool now includes TA1). Then a GLM member on the TE features.
3. GPU: LT1f4 when a slot frees → merge → Gate 2. Then text_first from R0, then a second TabPFN.

## Open items
- Dashboard: https://claude.ai/artifact/AK3ntv2PnY1a4YkYEEWMfV
