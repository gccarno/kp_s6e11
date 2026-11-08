# STATUS — S6E11 (credit-card fraud, ROC AUC)

**Updated 2026-11-08 19:50Z · Phase 3 + GPU track · deadline 2026-11-30 23:59 UTC (23 days)**

| | |
|---|---|
| Best public | **DK1** (DG4 + TE'd digit keys): OOF 0.95048, public **0.95071** (+0.00176 vs DG4). Rank ~452 / 1115 |
| Leaderboard | top 0.95328 · rank 100 0.95275 · rank 250 0.95188 → **we're 0.0020 short of rank 100** |
| Base | **DK1** (adopted Nov 8): OOF 0.95048, public 0.95071 |
| Best OOF | B6st (stack of 10 DK1-base legs) 0.95056 · DK1+Z1 alone 0.95055: **the stack ceiling** |
| CPU / GPU / VM now | all idle (tonight's 10 collected) |
| GPU this week (from Nov 7) | ~8.5 h used, out of ~30 h |

## What's new (Nov 8)
- **DK1 adopted as base** (checkpoint). EDA report rerun.
- **10 runs trained on 3 platforms** (T4: X3 K3 M2 · CPU kernels: DK2 DK3 DK4 DK1s1 · VM: GL1 GL2) and queued for 23:15Z with the stacks B6st and B5st.
- **Rebuilt members are stronger but redundant.** X3 / K3 / M2 each gain 0.0013–0.002 over their DG4 versions, yet every stack lands at 0.95054–0.95056 ≈ DK1 + Z1. Gate 2 passes: X3 and M2 (just), DK2. Fails: K3, GL1, GL2.
- **Closed:** te_smooth (5 / 20 / 80 flat), text_last LLM (LT1 Gate 2 fail), GLM as a member (it sees the same TE'd keys as DK1).
- **Seed noise of the base:** 0.00001.

## Tonight (Nov 8 23:15Z, 10 slots)
B6st · B5st · DK2 · X3 · M2 · K3 · DK1s1 · DK3 · DK4 · GL1

## Next (next phase, needs approval)
The gap to rank 100 is 0.0020, and stacking is capped. More *representation* is the lever:
1. More digit-key types (thousands, last digit) and pair keys (key × category).
2. TabPFN on the TE'd keys (Z1 still takes 0.22 weight with raw columns only). GPU.
3. Read the top notebooks for representations beyond digit keys.

## Open items
- Dashboard: https://claude.ai/artifact/AK3ntv2PnY1a4YkYEEWMfV
