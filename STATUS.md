# STATUS — S6E11 (credit-card fraud, ROC AUC)

**Updated 2026-11-03 · Phase 2 (batch 4 running) · deadline 2026-11-30 23:59 UTC (27 days)**

| | |
|---|---|
| Champion | **C1** (LightGBM, 4 leaves): OOF 0.94738 · public pending tonight |
| Previous | L7 (7 leaves): OOF 0.94660 · public 0.94724 |
| Instrument | OOF seed SD 0.00013 · public paired SD 0.00079 · slope 0.886 · σ 0.00047 |
| Gate 1 | **+0.0005 OOF, proposed**; re-fit after tonight's scores (8 calibration runs + C2 + C1), then freeze |
| Submissions | Scheduler 23:15 UTC: 8 queued calibration runs, then C2, C1 |

## Phase 2 so far
- **Smaller trees keep winning:** 63 → 7 → 4 leaves, each step better. The signal is close to a sum of one-column effects.
- **Age target encoding works** (T1 +0.00049 on L7, at the gate), where age as a raw categorical failed.
- Original dataset not useful: the teacher was null and appending its rows hurt (339 frauds is too few).
- Flag count: null. Frequency columns: +0.0002 (a blend candidate).

## Running now (oci-free, batch 4, strict twins of C1)
T4 age TE, T5 hours TE, N3 / N2 (3 leaves, stumps), F3 frequency, C3 lr 0.02, C1s1/C1s2 seed twins.

## Open items
- Dashboard: https://claude.ai/artifact/AK3ntv2PnY1a4YkYEEWMfV
