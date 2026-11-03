# STATUS — S6E11 (credit-card fraud, ROC AUC)

**Updated 2026-11-03 · Phase 2 (batch 5 running) · deadline 2026-11-30 23:59 UTC (27 days)**

| | |
|---|---|
| Champion | **T5** (4 leaves + smoothed TE of hours_since_last_txn): OOF 0.94818 |
| Previous | C1 (4 leaves) 0.94738 (seed mean 0.94730) · L7 0.94660 / public 0.94724 |
| Instrument | OOF seed SD 0.00013 · public paired SD 0.00079 · slope 0.886 · σ 0.00047 |
| Gate 1 | **+0.0005 OOF, proposed**; re-fit after tonight's scores (8 calibration runs + C2 + C1), then freeze |
| Submissions | Scheduler 23:15 UTC: 8 queued calibration runs, then C2, C1 |

## Phase 2 so far
- **Target-encoding hours_since_last_txn: +0.0008** (T5, champion). Its leftover signal looked weak (1.44× noise) but was z = 13 over 1,850 values. Lesson: rank by z.
- **Age TE replicated twice at +0.0005**, right at the gate.
- Capacity optimum is 3–4 leaves; stumps lose 0.0008, so some interactions matter.
- Null or closed: teacher, original rows, flag count, frequency columns, lower learning rate.

## Running now (oci-free, batch 5, strict twins of T5)
T6 + age TE · T7–T10 TE of merchant_risk / balance / amount / distance · N3b 3 leaves · S1/S2 smoothing 5/100 · T5s1 seed twin.

## Open items
- Dashboard: https://claude.ai/artifact/AK3ntv2PnY1a4YkYEEWMfV
