# STATUS — S6E11 (credit-card fraud, ROC AUC)

**Updated 2026-11-19 · Phase 6 (CP6 on Nov 20) · deadline 2026-11-30 23:59 UTC (11 days)**

| | |
|---|---|
| Best public | **FB26sr 0.95286** (Final B). Ours only: **B31sr 0.95192** |
| Best OOF, ours only (Final A) | B29rm 0.951698 · B21rm 0.951693 · B31sr 0.951594 |
| Best OOF, Final B | FB23sr 0.952348 |
| Best single model | GB5 0.950776; our LM TF2 0.950255 |
| GPU | ~27.3 h of 30 used this week. Next week: TF2 seed 2 (proposed for CP6) |

## What's new (Nov 19)
- **The refit test failed as registered:** only 4 of 8 single models improved, so refit is not adopted everywhere.
- **The split is clean, though.** These were picked out after seeing the results, so they still need confirming:
  - models that start from a GLM or our LM, and GLMs themselves, gained +0.0001–0.0002;
  - plain long boosters (DK1/DK6/DK7, ~1700 trees) lost 0.0003–0.0005.
  - The sharpest contrast: LGI3 has DK6's exact features plus an LM start, and it gained while DK6 lost.
- **Blends with refit test files still gained:** B31sr +0.00009, FB26sr +0.00001.
- **Stack regularisation:** C 0.1 beat C 0.01 on public (+0.00006); C 0.001 lost (−0.00013).

## Tonight (Nov 19 23:15Z): building on oci-free
Out-of-sample test of the split, with signs predicted in advance:
- **Mixed-refit blends:** B32sr · FB27sr · B34sr.
- **6 already-built refit models:** DK2r (−) · GB6r (+) · GB1r (+) · LGI4r (+) · GL4r (+) · LGI2r (+).
- **Mechanism probe:** DK6r8 (fewer refit trees).

**Gate:** mixed refit goes into the finals if ≥ 5 of the 6 predicted signs hold and B32sr > B31sr.

## Next
1. Tomorrow: pull and score; refit verdict.
2. **CP6 (Nov 20):**
   - finals shape: A = stack over the B22 legs; B = FB26 family;
   - test style (fold-mean or mixed refit) and stack C;
   - the Q17 question;
   - TF2 seed 2 on next week's GPU.

## Open items
- Dashboard: https://claude.ai/artifact/AK3ntv2PnY1a4YkYEEWMfV
- Check the VM: `ssh oci-free tail -30 /data/kp_s6e11/logs/nov19_chain.log`
