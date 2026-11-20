# STATUS — S6E11 (credit-card fraud, ROC AUC)

**Updated 2026-11-20 · Phase 6 (CP6 today) · deadline 2026-11-30 23:59 UTC (10 days)**

| | |
|---|---|
| Best public | **FB26sr 0.95286** (Final B); FB27sr 0.95285. Ours only: **B34sr 0.95199** |
| Best OOF, ours only (Final A) | B29rm 0.951698 · B21rm 0.951693 · B34sr 0.951626 |
| Best OOF, Final B | FB23sr 0.952348 |
| Best single model | GB5 0.950776; our LM TF2 0.950255. Best public solo: LGI4r 0.95165 |
| GPU | Week used ~27.3 h. Next week: TF2 seed 2 (proposed for CP6) |

## What's new (Nov 20)
- **The refit rule passed out of sample.** 5 of 6 predicted signs held, and B32sr beat B31sr. **Mixed refit is adopted** for the finals:
  - refit tests for init-anchored boosters and GLMs;
  - fold-mean tests for from-scratch boosters.
  - Across all 14 pairs: scratch boosters lost 4 of 4; init-anchored boosters and GLMs gained 8 of 10.
- **B34sr (C 0.1) = 0.95199**, our best own-model blend.
- **The tree-count explanation is wrong.** DK6r8 refit with fewer trees and did *worse*.
- **New hypothesis: variance.** A fold-mean test is a 15-fit bag (5 folds × 3 seeds, each on different rows). A refit is 3 fits on the same rows. Noisy scratch boosters lose more from giving up that bag than they gain from 25% more data.

## Tonight (Nov 20 23:15Z): building on oci-free, blends only
- **Hybrid tests** (fold-mean and refit tests averaged): DK6h · DK2h · DK1h · DK7h · GB5h.
- **Blends:** B36sr (B34sr with hybrid DK legs) · FB29sr (the same for Final B).
- **Stack C bracket:** B35sr (C 0.03) · B37sr (C 0.3) · FB28sr (FB27sr at C 0.1).

**Gate:** variance is supported if ≥ 3 of 4 DK hybrids score at least their fold-mean twin. Then hybrids go into the finals, provided B36sr ≥ B34sr. Stack C for the finals = the OOF-best value.

## Next
1. **CP6 write-up (today).** It needs your approval before Phase 7 (finals):
   - finals shape: A = stack over the B22/B34 legs; B = FB26/27 family;
   - test style: mixed refit, possibly hybrid;
   - stack C;
   - the Q17 question;
   - TF2 seed 2 on next week's GPU.
2. Tomorrow: score the hybrids; settle the test style and C.

## Open items
- Dashboard: https://claude.ai/artifact/AK3ntv2PnY1a4YkYEEWMfV
- Check the VM: `ssh oci-free tail -30 /data/kp_s6e11/logs/nov20_chain.log`
