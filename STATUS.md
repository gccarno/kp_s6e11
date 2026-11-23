# STATUS — S6E11 (credit-card fraud, ROC AUC)

**Updated 2026-11-23 01:45Z · Phase 6 (CP6 write-up pending) · deadline 2026-11-30 23:59 UTC (8 days)**

| | |
|---|---|
| Final A (ours only) | **B46sr**: OOF 0.951866, public 0.95213 (own pool, floor 0.950, C 0.1) |
| Final B | **FB28sr**: OOF 0.952230, public 0.95297 (best public FB31sr 0.95298) |
| Best LM | TF24rm (two seeds of TF2, averaged) 0.950458 · TF2 0.950255 · DL1 fold 0 0.949159 |
| Best single model | GB5 0.950776 OOF; best public solo LGI4r 0.95165 |

## What's new (Nov 23)
- **Final A moves to B46sr** (floor 0.950). It passed its gate by a hair (+0.000035 OOF, +0.00001 public), so it's effectively tied with B44sr. Floors above and below are worse, so the pool question is closed.
- **Final B stays FB28sr.** Adding our models to it raises OOF but lost on public three times.
- **TF4 (our LM, second seed): OOF 0.950149.** Averaged with TF2 → **TF24rm 0.950458**. It adds +0.00004–0.00005 OOF to both finals' stacks (B56sr, FB41sr); public is tested tonight.
- **DL1, our LM on distilgpt2:** fold 0 scores 0.949159, the same as GPT-2's, at half the depth. Folds 1–4 finish ~05:30Z; then the stack tells us whether it adds anything different.

## Tonight (Nov 23 23:15Z): building on oci-free
1. B53sr · 2. FB41sr · 3. B56sr: TF24rm in each final
4. B55sr · 5. FB42sr: DL1 in each final
6. B57sr · 7. FB43sr: TF24rm and DL1 together
8. DL1 solo · 9. FB39sr · 10. TF24rm solo
- If DL1 doesn't merge by 22:30Z, TF4, B54sr and the old probes fill the slots.
- **Gates:** each LM change is adopted in a final if its twin gains the OOF bar (A +0.00003, B +0.00002) and doesn't lose on public (A 0.95213, B 0.95297).

## GPU (week Nov 21–27)
- TF4 done (~16.5 h). DTR + DL1 ≈ 9.5 h, finishing ~05:30Z. That's close to the 30 h cap; the next reset is Nov 28.

## Next
1. **CP6 write-up** (needs your approval before the finals phase): Final A = B46 family, Final B = FB28 family, plus the LM legs, the Q17 question, and the finals schedule.
2. Tomorrow: score the LM slate and apply the gates.

## Check
- Dashboard: https://claude.ai/artifact/AK3ntv2PnY1a4YkYEEWMfV
- VM: `ssh oci-free tail -20 /data/kp_s6e11/logs/nov23_chain.log` (and `dlm_chain.log`)
