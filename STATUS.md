# STATUS — S6E11 (credit-card fraud, ROC AUC)

**Updated 2026-11-24 00:30Z · Phase 6 (CP6 write-up pending) · deadline 2026-11-30 23:59 UTC (7 days)**

| | |
|---|---|
| Final A (ours only) | **B46sr**: OOF 0.951866, public 0.95213 (own pool, floor 0.950, C 0.1) |
| Final B | **FB28sr**: OOF 0.952230, public 0.95297 (best public FB31sr 0.95298) |
| Best LM | LM3rm (TF2+TF4+DL1 averaged) 0.950831 · DL1 (distilgpt2) 0.950473 · TF2 0.950255 |
| Best OOF with DL1 | Final A family B58sr 0.952018 · Final B family FB43sr## What's new (Nov 24)
- **DL1, our LM on distilgpt2, is the best LM we have: OOF 0.950473**, above GPT-2's TF2, and more *different* from TF2 than a second seed is.
- **On OOF it's the biggest step in a week:** it adds +0.00012 to +0.00015 to both finals.
- **On public, every DL1 blend lost about 0.00013, and DL1 alone lost 0.0009.**
- **Why that doesn't settle it (new measurement):**
  - Public is a 60k-row sample. On a sample that size, the noise on the difference between two blends is about 0.00018, bigger than the effect.
  - The four blends share DL1's test file, so they're one draw, not four. That draw is about 1.4 sd unlucky (p ≈ 0.1).
  - On the full 700k OOF the gain is about 2.5 sd. Private (240k rows) is closer to OOF than public is.
- **As pre-registered, DL1 and TF24rm both fail** ("must not lose on public"). Whether DL1 goes into the finals anyway is **your CP6 decision**.
- The "must not lose on public" rule is too strict for changes this small, but I won't rewrite a gate after seeing the result.

## Tonight (Nov 24 23:15Z, banked, dry-run 10/10)
How the LM legs should enter each final (OOF decides; public is a sanity check):
1. B58sr (B46 + DL1, 0.952018)
2. FB44sr (FB28 with TF1 → DL1, 0.952360)
3. B59sr (three separate LMs)
4. B60sr (one averaged LM leg)
5. FB45sr
6. FB46sr
7. LM3rm (solo)
8. B54sr
9. TF4
10. FB40sr

- **Findings so far:** adding DL1 alone gets the whole gain, and TF4/TF24rm add nothing on top. Averaging the three LMs into one leg is slightly worse than letting the stack weight DL1 separately.

## GPU
- This week's quota is about 3 h from the cap; it resets Nov 28.
- **Option:** a second seed of DL1 (≈9 h) right after the reset would finish about Nov 28 evening, just in time for the finals.

 ≈ 9.5 h, finishing ~05:30Z. That's close to the 30 h cap; the next reset is Nov 28.

## Next
1. **CP6 write-up** (needs your approval before the finals phase): Final A = B46 family, Final B = FB28 family, plus the LM legs, the Q17 question, and the finals schedule.
2. Tomorrow: score the LM slate and apply the gates.

## Check
- Dashboard: https://claude.ai/artifact/AK3ntv2PnY1a4YkYEEWMfV
- VM: `ssh oci-free tail -20 /data/kp_s6e11/logs/nov23_chain.log` (and `dlm_chain.log`)
