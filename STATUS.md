# STATUS — S6E11 (credit-card fraud, ROC AUC)

**Updated 2026-11-18 · Phase 6 (CP6 on Nov 20) · deadline 2026-11-30 23:59 UTC (12 days)**

| | |
|---|---|
| Best public | **FB25sr 0.95285** (Final B, refit test files). Ours only: **B28sr 0.95191** (refit) |
| Best OOF, ours only (Final A) | B29rm 0.951698 · B21rm 0.951693 · B28sr 0.951591 |
| Best OOF, Final B | FB23sr 0.952348 |
| Best single model | GB5 0.950776; our LM TF2 0.950255 |
| GPU (week Nov 14–20) | ~27.3 h of 30 used. Next week: TF2 seed 2 (proposed for CP6) |

## What's new (Nov 18)
- **Full-data refit leans positive.** Each test prediction comes from one fit on all rows instead of the 5-fold mean.
  - All 3 blend pairs improved on public: B28sr +0.00011, B29rm +0.00005, FB25sr +0.00002.
  - Solos: GB5r +0.00017, LGI3r +0.00016, but DK6r −0.00043.
  - OOF can't see this change, so it stays provisional until the sign test is done.
- **Stack still beats climb** on public for the same legs.

## Tonight (Nov 18 23:15Z): building on oci-free
Finishes the refit test: B31sr · FB26sr · GL6r · DK7r · GLI1r · DK1r · LGI1r · B30rm · B24sr · B25sr.
**Gate (amended before results):** refit is adopted if ≥ 6 of 8 solo pairs are positive and B31sr ≥ B22sr. DK7r is the key replication of DK6r's drop.
Fallbacks: F4 · GL8 · NL7 · NL15.

## Next
1. Tomorrow: pull, score, refit verdict, OOF→public refit.
2. CP6 (Nov 20): finals shape (A = stack over the B22 legs, refit or not; B = FB25 family), the Q17 question, TF2 seed 2 on next week's GPU.

## Open items
- Dashboard: https://claude.ai/artifact/AK3ntv2PnY1a4YkYEEWMfV
- Check the VM: `ssh oci-free tail -30 /data/kp_s6e11/logs/nov18_chain.log`
