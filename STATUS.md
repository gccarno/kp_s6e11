# STATUS — S6E11 (credit-card fraud, ROC AUC)

**Updated 2026-11-25 01:10Z · Checkpoint 6 written (README), awaiting your decisions · deadline 2026-11-30 23:59 UTC**

| | |
|---|---|
| Final A (ours only) | **B46sr** 0.951866 / 0.95213 · with DL1: **B58sr 0.952018** / 0.95198 |
| Final B | **FB28sr** 0.952230 / 0.95297 · with DL1: FB42sr 0.952363 / 0.95282 · best OOF: **FB55sr 0.952442** (DL1 + 10 new members; public tonight) |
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

## What's new (Nov 25)
- **20 new public members imported** (xiffly, bizziberri, next2060, megayak RealMLP, alexchilton).
  - They add only +0.00005 to Final B: most of what they know is already in the pool.
  - The GLM-boost/RealMLP half carries all of it. xiffly's ten token-key trees are strong alone but add noise together.
- **FB55sr** (FB42 + the 10 GLM-boost/RealMLP members) is the best Final B OOF, 0.952442. That's +0.00008 over FB42sr, just under the +0.0001 bar.
- Nov 24's public scores re-read the same DL1 draw (−0.00015); it's not new evidence.

## Tonight (Nov 25 23:15Z, banked, dry run 10/10)
1. FB48sr
2. FB47sr
3. FB54sr
4. FB49sr
5. FB50sr
6. FB51sr
7. FB55sr
8. F4
9. GL8
10. NL7

- **Gate (new form, set before the runs existed):** +0.0001 OOF, with public used only as a veto against a broken file (< 0.9525).

## Check
- Dashboard: https://claude.ai/artifact/AK3ntv2PnY1a4YkYEEWMfV
- VM: `ssh oci-free tail -20 /data/kp_s6e11/logs/nov25_chain.log`
