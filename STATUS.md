# STATUS — S6E11 (credit-card fraud, ROC AUC)

**Updated 2026-11-16 · Phase 6 (CP6 on Nov 20) · deadline 2026-11-30 23:59 UTC (14 days)**

| | |
|---|---|
| Best public | **FB17sr 0.95280** (Final B). Ours only: **B19cl 0.95176** (+0.00019 over B15cl, about 1 noise SD) |
| Best OOF, ours only (Final A) | B20rm 0.951623 · B19cl 0.951618 · B15cl 0.951608 (all the same within noise) |
| Best OOF, Final B | FB17sr 0.952311 |
| Best single model | GB5 0.950776. LM-boosted LGI1 0.951234 (public 0.95132). Our LM **TF2** 0.950255 |
| GPU (week Nov 14–20) | ~27.3 h of 30 used, so nothing more fits. Next week: TF2 seed 2 (proposed) |

## What's new (Nov 16)
- **lm-init fails Gate 2.** Boosting GB5/DK6/GL6 from TF2's logit lifts each by +0.0003–0.0006 solo, but adds nothing to a blend that already has TF2. The trees just re-learn the GB5 + TF2 blend. LGI3 came closest (1.8 sd).
- **TF3f0 fails (0.946608).** Oversampling plus 6 epochs overfits: each fraud is seen 18 times. TF2 stays our LM.
- **Public-only gains (provisional):** B19cl +0.00019 and B15sr +0.00015 over B15cl, with OOF flat. That's ~1 SD of public noise, so it isn't a rule yet.
- **FB19sr (Final B with our LM instead of the 4 public LMs) = 0.95278**, only −0.00002 off FB17sr. Final B barely needs public LMs now.
- **Bug:** FB20sr/FB21sr never built (Windows line endings in a leg file). Fixed and re-run tonight.

## Tonight (Nov 16 23:15Z): built and banked, dry run 10/10
Mostly finals-shape evidence for CP6: stack vs climb over the same legs, and their average.
Order: FB21sr (OOF 0.952343, best OOF) · FB20sr · FB22sr · B21sr · B23rm · B22sr · B21rm (0.951693, best ours-only OOF) · LGI4 · B11st · PR3.
LGI4 fails Gate 2 (1.5 sd), so the lm-init axis is closed. B22cl was dropped: it picked exactly B19cl's models, so it would have been a duplicate submission.

## Next
1. Tomorrow: pull, score, ritual. Close the lm-init axis after LGI4.
2. CP6 (Nov 20): finals shape (A = B15/B19 family, climb or stack; B = FB17sr family), the Q17 question, and next week's GPU (TF2 seed 2).

## Open items
- Dashboard: https://claude.ai/artifact/AK3ntv2PnY1a4YkYEEWMfV
- Check the VM: `ssh oci-free tail -30 /data/kp_s6e11/logs/nov16_chain.log`
