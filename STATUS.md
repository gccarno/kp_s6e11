# STATUS — S6E11 (credit-card fraud, ROC AUC)

**Updated 2026-11-17 · Phase 6 (CP6 on Nov 20) · deadline 2026-11-30 23:59 UTC (13 days)**

| | |
|---|---|
| Best public | **FB21sr / FB22sr 0.95282** (Final B). Ours only: **B22sr 0.95183** |
| Best OOF, ours only (Final A) | B21rm 0.951693 (public 0.95175) · B22sr 0.951587 |
| Best OOF, Final B | FB23sr 0.952348 (queued tonight) |
| Best single model | GB5 0.950776; our LM TF2 0.950255 |
| GPU (week Nov 14–20) | ~27.3 h of 30 used. Next week: TF2 seed 2 (proposed for CP6) |

## What's new (Nov 17)
- **Stack beats climb on public, 3 of 3.** For the same legs, the stack wins by +0.00005 to +0.00015 even when its OOF is equal or lower. Each gap is ~1 SD of noise, but the sign is consistent. Likely reason: the climb makes a few hard picks that fit OOF noise; the stack spreads the weight.
- **Final B no longer needs public LMs.** FB22sr (no public LM) ties FB21sr at 0.95282.
- **lm-init is closed.** LGI4 failed Gate 2 like the others.

## Tonight (Nov 17 23:15Z): built and banked, dry run 10/10
FB23sr · FB24sr · B24sr (C 0.1) · B25sr (C 0.001) · B26sr (pruned legs) · B27rm (stack + rank mean) · then F4 · GL8 · NL7 · NL15 as calibration points for the OOF→public refit before CP6.

## Building now (Nov 17, oci-free): new axis `refit`
Every test prediction of ours is the mean of 5 fold models, each trained on 80% of train. `full_refit` fits once on all rows instead (+25% frauds, better encodings for rare keys). OOF can't see it, so the test is 6 paired solos on public plus refit versions of both finals shapes.
- Fits: GL6r · GB5r · DK6r · LGI3r · DK7r · GLI1r (+ 4 legs). Blends: B28sr · B29rm · FB25sr · B30rm.
- When done the chain re-queues. **Tonight:** B28sr · FB25sr · B29rm · GB5r · DK6r · LGI3r · FB23sr · FB24sr · B26sr · B27rm. **Nov 18:** B30rm · GL6r · DK7r · GLI1r · B24sr · B25sr · F4 · GL8 · NL7 · NL15.
- Gate: refit goes into the finals only if ≥ 5 of 6 solo pairs are positive and B28sr ≥ B26sr.
- Check: `ssh oci-free tail -30 /data/kp_s6e11/logs/nov17b_chain.log`

## Next
1. Tomorrow: pull, score, ritual. Refit OOF→public (`oof_lb_fit.py`) with the new pairs.
2. CP6 (Nov 20): finals shape (A = stack over the B22 legs; B = FB21/22 family), the Q17 question, TF2 seed 2 on next week's GPU.
3. **Slots are getting cheap.** After tonight, only B22cl (a duplicate) and LT1 are banked. New runs need new signal, and only the GPU can bring it now.

## Open items
- Dashboard: https://claude.ai/artifact/AK3ntv2PnY1a4YkYEEWMfV
- Check the VM: `ssh oci-free tail -30 /data/kp_s6e11/logs/nov17_chain.log`
