# STATUS — S6E11 (credit-card fraud, ROC AUC)

**Updated 2026-11-30 01:40Z · final day, you pick the two finals · deadline 2026-11-30 23:59 UTC**

## The finals menu (OOF / public)
Kaggle scores both picks on private and keeps the better one. So the second pick is only worth something if it covers a scenario the first doesn't.

| | Run | OOF | Public | What it bets on |
|---|---|---|---|---|
| **Final B** | **FB91rm** = FB69sr ⊕ FB76sr | **0.952484** (best) | 0.95310 | Best OOF, and gets most of the public gain. **Recommended first pick.** |
| | FB69sr | 0.952476 | 0.95291 | Pure CV-best (DL1) |
| | FB92sr | 0.952481 | 0.95312 | FB69 + 2 libraries; ≈ FB91rm |
| | FB89sr | 0.952350 | **0.95325** | Best public. Bets the 57 members' public gain is real. |
| **Final A** (ours only) | **B58sr** (DL1) | 0.952018 | 0.95198 | Covers "public members break on private". **Plan of record.** |
| | B65rm (half DL1) | 0.951997 | 0.95209 | Same, with DL1 at half weight |
| | B46sr (no DL1) | 0.951866 | 0.95213 | Same, without DL1 |

**Second pick, two coherent choices:**
1. **FB91rm + B58sr (recommended; the playbook rule).** The pair is diverse: if public members' test files turn out bad on private, B58sr is still standing.
2. **FB91rm + FB89sr (aggressive).** Bets that the public-only gain (+0.0002, zero OOF movement) is a real full-data-refit effect. The playbook calls such an effect provisional. If it's board-fitting, both picks lose about the same.

When you've picked: `predict_private.py <A> <B> --write`, then select both on Kaggle.

## What's new (Nov 30)
- **Nov 29's 10 slots went unused.** Auto-fill is off near the deadline and I banked nothing for Nov 29. My miss.
- **The 57 members: OOF down, public up (+0.0002) on every variant.** The gain disappears when they're averaged into 1–4 legs (FB85, FB86, FB87 = their twins' public). So it's not "too many legs". A few individual members' *test* files are better than their OOF. That's either a full-data refit (real) or board tuning (fake); our data can't tell which.
- **FB89sr (C 0.03) has the best public of the contest: 0.95325.** FB91rm has the best OOF: 0.952484.
- **No leak in the original data** (Nov 28 check).

## Check
- Dashboard: https://claude.ai/artifact/AK3ntv2PnY1a4YkYEEWMfV
- All 10 Nov 30 slots are used. Nothing is queued, and no further submissions are possible today.
