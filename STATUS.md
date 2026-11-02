# STATUS — S6E11 (credit-card fraud, ROC AUC)

**Updated 2026-11-01 · Phase 0 (bootstrap) · deadline 2026-11-30 23:59 UTC (29 days)**

| | |
|---|---|
| Champion | A0 raw LightGBM: OOF 0.94458 · public 0.94548 |
| Public LB top | 0.95161 (day 1) |
| Instrument | seed floor: OOF SD 0.00013 · public SD 0.00036 (6 seeds); gate TBD |
| Submissions | 6 (A0 + 5 seed twins) |

## Done
- Data downloaded (train 699,960 · test 299,984 · original 20,000; 1.67% fraud; no NaNs).
- Harness ported from S6E10; config/dataset adapted; 5% smoke runs OK (plain + teacher + origin rows).
- S6E10 defects fixed: resubmits (CLI shows only 20 submissions → SDK paging + log guard), silent VM drift (`vm_sync.sh`), tag collisions, TFM cost guard, `predict_private.py`. 16 tests pass.
- Generic parts moved to user-level skills: kaggle-playbook, kaggle-cli, kaggle-submission-scheduler, kaggle-contest-bootstrap.

- A0 on laptop, oci-free and a Kaggle kernel: bit-identical. A0 + 5 seed twins submitted.
- Dashboard: https://claude.ai/artifact/AK3ntv2PnY1a4YkYEEWMfV (EDA tab rebuilt for fraud).

## Waiting on the user (Checkpoint 0)
- Approve installing the 23:15 UTC scheduler cron on oci-free (auto-mode blocked the crontab write).
- Approve Phase 1 (EDA, calibration batch, freezing the gate).

## Open items
- Public seed SD 0.00036: public deltas below ~0.001 are unreadable; judge on OOF.
- A0 early-stops at ~150-200 rounds: capacity and learning rate are the obvious first calibration points.
