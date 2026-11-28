# STATUS — S6E11 (credit-card fraud, ROC AUC)

**Updated 2026-11-28 02:00Z · Checkpoint 6 written (README), awaiting your decisions · deadline 2026-11-30 23:59 UTC**

| | |
|---|---|
| Final A (ours only) | **B46sr** 0.951866 / 0.95213 · with DL1: **B58sr 0.952018** / 0.95198 |
| Final B | **FB28sr** 0.952230 / 0.95297 · public best **FB50sr** 0.952298 / 0.95307 · gate-passing: **FB70sr 0.952367** (no DL1) · **FB69sr 0.952476** (DL1; lean FB71sr 0.952475) |
| Best LM | LM3rm 0.950831 · DL1 (distilgpt2) 0.950473 · TF2 0.950255 |

## Checkpoint 6: decisions for you (README "Checkpoint 6")
- **D1. Should DL1 go into both finals?**
  - It adds +0.00013–0.00015 on OOF. Its one public draw reads −0.00015, but public noise on a gap that size is about 0.0002.
  - Taken together, the expected private effect is about +0.00012.
  - **Recommendation: yes.** The hedge would be DL1 in Final A only.
- **D2. Q17: both finals CV-backed** (recommended), rather than spending one on a board-steered public file.
- **D3. Phase 7 plan:**
  - finish the Final B member refresh;
  - DL2 (a second seed of DL1) on the Nov 28 GPU reset;
  - freeze the finals shortlist Nov 27;
  - predicted private scores Nov 29; select Nov 30.

## What's new (Nov 28)
- **Leak check: no leak in the original dataset.**
  - 0 exact copies of original rows in train or test, and 0 train↔test duplicates.
  - Single values are copied column by column, and their original labels predict nothing (AUC ≈ 0.50).
  - So the public board's 0.96–0.97 top isn't explained by the data. It's most likely fitted to the public labels.
- **57 more public members (4 libraries) make Final B worse:** −0.00001 to −0.00005. At ~145 legs the stack overfits. The member refresh is closed; the candidates stay **FB69sr** (DL1) and **FB70sr** (no DL1).
- Nov 26–27 public: nothing broken. The best public is still FB50sr 0.95307 (FB72rm 0.95304).

## Tonight (Nov 28 23:15Z, banked, dry run 10/10)
FB75sr · FB76sr · FB77sr · FB78sr · FB79sr · FB80sr · FB84sr · NL15 · B22cl · LT1. These are veto/calibration points only; none is a candidate.

## Check
- Dashboard: https://claude.ai/artifact/AK3ntv2PnY1a4YkYEEWMfV
- VM: `ssh oci-free tail -20 /data/kp_s6e11/logs/nov28_chain.log`
