# STATUS — S6E11 (credit-card fraud, ROC AUC)

**Updated 2026-11-03 · Phase 2 → Checkpoint 2 · deadline 2026-11-30 23:59 UTC (27 days)**

| | |
|---|---|
| Best OOF | **N3c** 0.94882: LightGBM 3 leaves, seed_bag 3, TE of hours + age |
| Champion (by strict gate) | T5 0.94818 (4 leaves + hours TE); bagged T5b 0.94823 |
| Start of contest | A0 0.94458 → +0.0042 OOF since |
| Instrument | T5 seed SD 0.00020 · public paired SD 0.00079 · slope 0.886 · σ 0.00047 |
| Gate 1 | +0.0005 OOF proposed; re-fit after tonight's scores |
| Submissions | Tonight 23:15 UTC: 8 calibration runs + T5, C1. Nov 4 queue starts N3c, T6b, T5b |

## Phase 2 in one paragraph
Two columns are lookups the trees can't read: `hours_since_last_txn` (+0.0008 when target-encoded) and `customer_age` (+0.00044, four replications). Trees of 3–4 leaves are best. The original dataset, flag count, frequency columns and four weaker TE candidates were all null.

## Waiting on the user (Checkpoint 2)
1. **Adopt the age TE and 3 leaves despite being under the +0.0005 single-twin gate?** Each replicated 3–4 times (mean +0.00044 and +0.00025). Recommended: yes. Gate 1 guards against single noisy results; repeated twins answer the same question.
2. Approve **Phase 3: diversity**. CatBoost and XGBoost on the N3c representation (Kaggle kernels), an MLP, and later TabPFN on T4s. Then blending (Gate 2).

## Open items
- Dashboard: https://claude.ai/artifact/AK3ntv2PnY1a4YkYEEWMfV
