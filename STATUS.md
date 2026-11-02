# STATUS — S6E11 (credit-card fraud, ROC AUC)

**Updated 2026-11-02 · Phase 1 → Checkpoint 1 · deadline 2026-11-30 23:59 UTC (28 days)**

| | |
|---|---|
| Champion | **L7** (LightGBM, 7 leaves): OOF 0.94660 · public 0.94724 |
| Public LB top | 0.95161 (day 1) |
| Instrument | OOF seed SD 0.00013 · public paired SD 0.00079 · slope 0.886 · σ 0.00047 |
| Gate 1 | **+0.0005 OOF, proposed** (σ ÷ slope); re-fit after the Nov 3 slots, then freeze |
| Submissions | 10 used Nov 2; 10 banked for Nov 3 (scheduler 23:15 UTC) |

## Phase 1 findings
- No duplicates, drift or label copying from the original.
- Smaller trees win: 7 leaves is +0.0020 over A0. Logistic regression is close behind, so the signal is mostly additive.
- **customer_age is a lookup** the trees can't read (residual 5.4 even under L7). As a raw categorical it overfit (AGEC −0.0005, prediction failed).
- CatBoost +0.0013, XGBoost +0.0009 at defaults.

## Waiting on the user (Checkpoint 1)
- Approve Gate 1 = +0.0005 OOF (re-fit with Nov 3 pairs before freezing).
- Approve Phase 2: age encodings on the L7 base, teacher, fraud features.

## Open items
- Dashboard: https://claude.ai/artifact/AK3ntv2PnY1a4YkYEEWMfV
