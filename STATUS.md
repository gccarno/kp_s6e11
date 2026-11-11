# STATUS — S6E11 (credit-card fraud, ROC AUC)

**Updated 2026-11-11 · Phase 5 close (CP5 on Nov 13) · deadline 2026-11-30 23:59 UTC (19 days)**

| | |
|---|---|
| Best public | **FB7sr 0.95273** (Final B v1: stack of 62 public members; ~rank 105). Ours only: B7st 0.95092 |
| Leaderboard | top 0.95328 · rank 100 0.95275 → Final B 0.00002 short of rank 100, 0.0006 short of the top |
| Base | **DK1** (OOF 0.950482) |
| Best OOF, ours only (Final A) | **B10rm** = B7rm legs + TF1 + GL4 + GB6: **0.951032** (B7rm 0.950766) |
| Best OOF, Final B | **FB7sr 0.952283** |
| Best single model | **GB5** 0.950776 (logit-scale GLM + boosting) |
| GPU | idle; quota resets Nov 14. **Z2 first** (your call): TabPFN on raw + TE'd digit keys, fold 0; TF2 the week after |

## What's new (Nov 11)
- **Final B v1 works**: FB7sr 0.95273 public, on the OOF line. Rank→logit inputs matter because one public member (megayak LM) ships its test file as a rank.
- **GLM scale fix confirmed** (+0.0033 OOF) and the ladder is closed at 0.95078. Gate 1 never passed; the ladder's value is as ensemble legs.
- **The logit-GLM family reads ~0.0005 low on public** (4 runs, one shared GLM). Provisional; nothing changed.
- **TF1 (our LM) merged, 0.948293.** Lifts ours-only blends (+0.00027 in B10rm), adds nothing once the public LM is in.

## Tonight (Nov 11), banked
TF1 · B8rm · B8st · B10rm · FB4sr · FB5rm · GB5 · GL6 · GL5 · auto-fill.

## Next
1. GL7 collected (0.950590, null); ladder done. Backfill Nov 11 scores tomorrow (`submit_run.py --fill-missing`).
2. **Nov 14:** launch Z2f0 (pre-registered; gate fold-0 AUC >= 0.9475 vs Z1's 0.946105, then folds 1-4). **CP5 (Nov 13)** write-up before that: Final A with TF1 and the ladder legs. TF2 (code ready) is next week.
3. Phase 6 does not start without your approval.

## Open items
- FB8sr (public 62 + ours) not built: laptop memory; Kaggle CPU kernel if wanted.
- Dashboard: https://claude.ai/artifact/AK3ntv2PnY1a4YkYEEWMfV
