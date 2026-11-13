# STATUS — S6E11 (credit-card fraud, ROC AUC)

**Updated 2026-11-13 · Phase 5 close (CP5 today) · deadline 2026-11-30 23:59 UTC (17 days)**

| | |
|---|---|
| Best public | **FB7sr 0.95273** (Final B v1: stack of 62 public members; ~rank 105). Ours only: B7st 0.95092 |
| Leaderboard | top 0.95328 · rank 100 0.95275 → Final B 0.00002 short of rank 100, 0.0006 short of the top |
| Base | **DK1** (OOF 0.950482) |
| Best OOF, ours only (Final A) | **B11rm** = B10rm legs + GB5bag: **0.951060** (B10rm 0.951032) |
| Best OOF, Final B | FB10sr 0.952296 ≈ **FB7sr 0.952283** (the refresh is a null; FB7sr stays) |
| Best single model | **GB5** 0.950776 (its 12-seed bag scores the same) |
| GPU | idle; quota resets Nov 14. **Z2 first** (your call): TabPFN on raw + TE'd digit keys, fold 0; TF2 the week after |

## What's new (Nov 13)
- **Nov 12: only 6 of 10 slots were used** (nothing else was banked). GL7/GL3 read low again, so the GLM-family shortfall now has 9 reads.
- **The public pool refresh is a null.** Two new LM seeds took weight from their near-twin (rank correlation 0.989): FB10sr is +0.000013. The amanatar "0.9526 members" are blends with weights tuned on the full OOF, so they're excluded.
- **Seed bagging GB5 adds nothing:** its in-fold 3-seed bag already removed the seed variance. B11rm (+GB5bag) gains +0.000028.

## Tonight (Nov 13 23:15Z), banked — 10/10, dry run clean
FB10sr · FB12sr · FB11cl · FB13sr · GB5s2 · GB5s3 · GB5s4 · B11rm · B12rm · FB14sr.
The three GB5 seeds measure public seed noise. FB14sr (no pure GLMs) and B12rm (no GL4) are GLM-shortfall reads, below public resolution.

## Next
1. **CP5 write-up (today):** Final A = B11rm/B10rm; Final B = FB7sr. Phase 6 does not start without your approval.
2. **Nov 14:** launch Z2f0 (pre-registered; gate fold-0 AUC >= 0.9475 vs Z1's 0.946105). Bank Nov 14's slate earlier in the day.
3. Backfill tonight's scores tomorrow (`sync_runs.py pull`, then `submit_run.py --fill-missing`).

## Open items
- gpt2_s2026's public test file comes from the fold-0 model only; its other folds are "still scoring". Re-fetch if it's updated.
- Dashboard: https://claude.ai/artifact/AK3ntv2PnY1a4YkYEEWMfV
