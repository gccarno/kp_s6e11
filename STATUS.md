# STATUS — S6E11 (credit-card fraud, ROC AUC)

**Updated 2026-11-21 · Phase 6 (CP6 write-up pending) · deadline 2026-11-30 23:59 UTC (10 days)**

| | |
|---|---|
| Best public | **FB29sr 0.95298 / FB28sr 0.95297** (Final B, C 0.1). Ours only: **B35sr 0.95200 / B34sr 0.95199** |
| Best OOF, ours only (Final A) | B29rm 0.951698 · B21rm 0.951693 · B34sr 0.951626 |
| Best OOF, Final B | FB23sr 0.952348 · FB28sr 0.952230 |
| Best single model | GB5 0.950776 OOF. Best public solo: LGI4r 0.95165 |

## What's new (Nov 21)
- **Final B +0.00012:** moving the 75-leg stack from C 0.01 to C 0.1 helped on both OOF and public. At 0.01 the weights were shrunk too hard.
- **The hybrid test failed (0 of 4).** Averaging the fold-mean and refit tests is worse than the fold-mean test alone for the scratch boosters.
- **The refit axis is closed as "mixed refit":**
  - refit tests for models that start from a GLM or LM, and for GLMs;
  - fold-mean tests for from-scratch boosters.
- **Final A's stack C is flat** over 0.03–0.3; we keep C 0.1.

## Tonight (Nov 21 23:15Z): building on oci-free, blends only
- **Pool breadth for Final A:**
  - B39sr stacks a wide pool of all 89 own runs with OOF ≥ 0.945;
  - B40/B41/B45sr are the same pool at C 0.03, 0.3 and 1.0;
  - B44sr is a quality pool of 40 runs with OOF ≥ 0.949.
- **Final B:**
  - C bracket: FB30sr (C 0.3), FB31sr (C 1.0), FB32sr (C 0.03);
  - breadth: FB33/FB34sr are FB28's legs plus the wide own pool.

**Gates:**
- Final A switches pools if the OOF gain is ≥ +0.00005 and public is ≥ 0.95199.
- Final B widens if the OOF gain is ≥ +0.00002 and public is ≥ 0.95297.
- C for each final is the OOF-best value.

## Next
1. **CP6 write-up.** It needs your approval before Phase 7 (finals):
   - finals shape;
   - test style: mixed refit (settled);
   - C;
   - the pool (after tonight);
   - the Q17 question;
   - TF2 seed 2 on this week's GPU, which has reset.
2. Tomorrow: score the pool-breadth runs.

## Open items
- Dashboard: https://claude.ai/artifact/AK3ntv2PnY1a4YkYEEWMfV
- Check the VM: `ssh oci-free tail -30 /data/kp_s6e11/logs/nov21_chain.log`
