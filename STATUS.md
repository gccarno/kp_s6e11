# STATUS — S6E11 (credit-card fraud, ROC AUC)

**Updated 2026-11-15 · Phase 6 (CP6 on Nov 20) · deadline 2026-11-30 23:59 UTC (15 days)**

| | |
|---|---|
| Best public | **FB17sr 0.95280** (Final B), now ~rank 350. Ours only: **B15cl 0.95157** (+0.00065 over B11rm) |
| Leaderboard | top 0.95862 · rank 100 **0.95388** (was 0.95275 yesterday) |
| Best OOF, ours only (Final A) | **B15cl** 0.951608 (GB5bag + TF2 + DK6) |
| Best OOF, Final B | FB17sr 0.952311 |
| Best single model | GB5 0.950776; our LM **TF2** 0.950255 (public 0.95072) |
| GPU (week Nov 14–20) | ~22.4 h used. TF3f0 running (~4.9 h) |

## What's new (Nov 15)
- **TF2 worked.** Oversampling frauds 3× lifted our LM by +0.0020 OOF (every fold up). Final A gained +0.0007 on public, the biggest ours-only step since Phase 4. The public LMs no longer add anything to it.
- **6 epochs (TF2b) helps too, but less:** +0.0013 on fold 0 vs +0.0022 for oversampling. TF3f0 tests both together.
- **Why the board jumped:** public notebooks re-blend amanatar's "Q17" file (public 0.95370). A public replay puts its out-of-fold AUC at ~0.9520, *below* our FB17sr, so it looks tuned to the public 20% of test. Not chased; it goes to CP6 as a finals question.
- **The VM ran yesterday's whole chain unattended.**

## Tonight (Nov 15 23:15Z): building on oci-free
New axis **lm-init**: boost from TF2's out-of-fold logit, so the trees learn where the LM is wrong.
Order: FB21sr · FB20sr · B19cl · LGI1 · B20rm · FB19sr · LGI3 · GLI1 · LGI2 · B15sr.
If a fit is late, banked runs fill its slot (B18cl, then the wave-1 runs), so no slot goes unused.

## Next
1. Tomorrow: pull, score, ritual. TF3f0 verdict (gate +0.0004 over TF2a gives folds 1–4 on next week's GPU).
2. CP6 (Nov 20): finals shape (A = B15cl family; B = FB17sr family), and the Q17 question.

## Open items
- Dashboard: https://claude.ai/artifact/AK3ntv2PnY1a4YkYEEWMfV
- Check the VM: `ssh oci-free tail -20 /data/kp_s6e11/logs/nov15_chain.log`
