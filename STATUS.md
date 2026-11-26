# STATUS — S6E11 (credit-card fraud, ROC AUC)

**Updated 2026-11-26 19:55Z · Checkpoint 6 written (README), awaiting your decisions · deadline 2026-11-30 23:59 UTC**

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

## What's new (Nov 26)
- **Nov 25 public:**
  - All ten FB55-family files score 0.95287–0.95296, so none is broken.
  - **FB50sr scored 0.95307, our best public.** It's FB28sr plus the GLM-boost/RealMLP members, without DL1.
  - DL1 reads −0.00013 again. It's the same shared test vector, so the same draw, not new evidence.
- **The three small extras (TF4, xiffly_10, xiffly_09) add up when combined:** +0.00007 without DL1, +0.00003 with it (TF4 and DL1 are both LMs and overlap).
- **Both answers to D1 now have a Final B that passes the +0.0001 gate:**
  - **FB70sr** 0.952367 (no DL1);
  - **FB69sr** 0.952476 (DL1).
- **Caveat:** picked across several slates by OOF, the true gain is probably ~0.00003–0.00005 smaller than it reads.

## Tonight (Nov 26 23:15Z, banked, dry run 10/10)
FB65sr · FB66sr · FB70sr · FB69sr · FB71sr · FB74sr · FB72rm · FB73rm · B63sr · B64rm. These are public break-veto checks on every shortlist candidate.

## Check
- Dashboard: https://claude.ai/artifact/AK3ntv2PnY1a4YkYEEWMfV
- VM: `ssh oci-free tail -20 /data/kp_s6e11/logs/nov26_chain.log`
