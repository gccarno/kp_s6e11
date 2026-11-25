# STATUS — S6E11 (credit-card fraud, ROC AUC)

**Updated 2026-11-25 15:55Z · Checkpoint 6 written (README), awaiting your decisions · deadline 2026-11-30 23:59 UTC**

| | |
|---|---|
| Final A (ours only) | **B46sr** 0.951866 / 0.95213 · with DL1: **B58sr 0.952018** / 0.95198 |
| Final B | **FB28sr** 0.952230 / 0.95297 · with DL1: FB42sr 0.952363 / 0.95282 · best OOF: **FB62sr 0.952457** (FB55sr + TF4) · lean form **FB59sr 0.952442** (FB42 + 5 new members) |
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
- **20 new public members imported.** They add +0.00005–0.00008 to Final B.
  - All of it comes from five: next2060's GLM-boosts and RealMLP, megayak's RealMLP, and alexchilton's joint-boosted LightGBM.
  - FB59sr (FB42 + those 5) = FB55sr (FB42 + 10) = 0.952442. bizziberri's five and the xiffly ten add nothing as groups.
- Single extra legs (TF4, one xiffly) add +0.00001–0.000015 each, which is noise-sized. FB62sr is the best OOF, +0.000094 over FB42sr: just under the +0.0001 gate.
- C is flat at 0.1–0.3 for both finals; C 0.03 costs Final A 0.00005.
- None of the 20 new members' test files is broken: test and OOF agree with FB28sr to within ±0.006.

## Tonight (Nov 25 23:15Z, banked, dry run 10/10)
FB55sr · FB48sr · FB62sr · FB60sr · FB61sr · FB59sr · FB56sr · FB57sr · FB64rm · FB50sr. These are public break-veto checks (< 0.9525) on every FB55-family file.

**Nov 26 (already queued):** FB47sr · FB54sr · FB51sr · FB49sr · FB58sr · B61sr · B62sr · F4 · GL8 · NL7.

## Check
- Dashboard: https://claude.ai/artifact/AK3ntv2PnY1a4YkYEEWMfV
- VM: `ssh oci-free tail -20 /data/kp_s6e11/logs/nov25b_chain.log`
