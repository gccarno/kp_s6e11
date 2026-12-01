# S6E11 write-up: Predicting Credit Card Fraud

Kaggle Playground Series, Season 6 Episode 11. The contest ran Nov 1–30, 2026, scored by ROC AUC, with 3,769 teams.

## Result

| | Score | Rank |
|---|---|---|
| **Private (final)** | **0.94894** | **552 / 3,769** (top 15%) |
| Public | 0.95325 | 778 / 3,769 |
| Private winner | 0.95019 | 1 |
| Our best private among submitted files | 0.94938 (FB13sr / FB15rm, Nov 13–14) | between 50th and 541st |
| Previous contest (S6E10) | — | 458 / 3,735 |

**Our final score came from the auto-pick.** We never selected finals on Kaggle, so it picked our two best *public* files: FB89sr (private 0.94894) and FB76sr (0.94883). The finals discussed on Nov 30 would have scored about the same or better:

| Pair | Private (better of the two) |
|---|---|
| FB91rm + B58sr (the Nov 30 recommendation) | 0.94907 |
| FB91rm + FB89sr (the revised recommendation) | 0.94898 |
| Auto-pick: FB89sr + FB76sr | **0.94894** |
| Best two of everything submitted | 0.94938 |

All of these differences are 0.0001–0.0004. On this board that's a few hundred places: 0.00063 separates 49th (0.94961) from 552nd (0.94894).

## The data and the task
- Binary `is_fraud` with 1.67% positives: 699,960 train rows and 299,984 test rows.
- 13 numerics, 6 flags and 5 categoricals, synthetically generated from a 20k-row public dataset.
- About 2,340 frauds per validation fold. That makes fold AUCs noisy: the OOF seed SD is 0.00013, 3× S6E10's.
- There's no leak from the original data. Values are copied column by column, never as whole rows, and the copied labels carry nothing (AUC ≈ 0.50; `scripts/leak_check_original.py`).

## How we worked
- **A frozen 5-fold CV** with every run archived as an OOF/test pair (`experiments/preds/`), a runs log (`experiments/runs.csv`), and a ledger with a pre-registered hypothesis and gate per run (`experiments/ledger.csv`). 276 submissions in all.
- **An instrument measured before any probe** (README §4):
  - OOF seed floor 0.00013;
  - OOF→public slope 0.885, residual σ 0.00062;
  - shipping gate +0.0007 OOF for a single model, and ADD/SWAP Gate 2 for stack legs.
- **Seven phases with checkpoints:** bootstrap → EDA and instrument → representation → diversity and blending → the target-first LM → nested stacks → finals.
- **Free compute only.** That meant Kaggle CPU and T4 kernels, one 2-core VM (oci-free) running blends plus a nightly submission scheduler, and the laptop for analysis.
- **Two finals by policy:**
  - **Final A** is our own models only.
  - **Final B** stacks our models with public OOF/test pairs from Kaggle datasets that use the same folds.

## Score progression (OOF / public / private)

| Milestone | Run | OOF | Public | Private |
|---|---|---|---|---|
| Baseline LightGBM | A0 | 0.94458 | 0.94548 | 0.94189 |
| Teacher + profiles (first Gate-1 pass) | T5 | 0.94818 | 0.94859 | 0.94476 |
| Digit/key representation base | DK1 | 0.95048 | 0.95071 | 0.94779 |
| GLM-boost on logit-scale target encodings | GB5 | 0.95078 | 0.95048 | 0.94791 |
| Target-first LM, fraud oversampled 3× | TF2 | 0.95026 | 0.95072 | 0.94758 |
| Second LM backbone (distilgpt2) | DL1 | 0.95047 | 0.94983 | 0.94787 |
| Final A: rank mean → nested stack → + DL1 | B11rm → B46sr → B58sr | 0.95106 → 0.95187 → 0.95202 | 0.95089 → 0.95213 → 0.95198 | 0.94807 → 0.94887 → **0.94907** |
| Final B: first public-pool stack | FB7sr | 0.95228 | 0.95273 | 0.94936 |
| Final B: + our legs (C 0.01) | **FB13sr** | 0.95229 | 0.95274 | **0.94938** (best) |
| Final B: no public LMs, refit, C 0.1 | FB28sr | 0.95223 | 0.95297 | 0.94872 |
| Final B: best OOF of the contest | FB91rm | **0.95248** | 0.95310 | 0.94898 |
| Final B: best public | FB89sr | 0.95235 | **0.95325** | 0.94894 |

**Across all 276 runs, OOF tracks private with a correlation of 0.989.** Inside the 82 Final B stacks it falls to 0.09, and public to −0.07. Once the stacks were within ~0.0003 of each other, neither instrument could rank them. Everything after Nov 14 was decided inside the noise, except the two systematic effects below.

## What worked
1. **Fixing a scale error.** Target-encoded rates fed to a GLM as logits instead of probabilities: GLM 0.9469 → 0.9502. This was the largest single fix of the contest. A family that "adds nothing" may be tested on the wrong scale.
2. **Representation.** A teacher model fit on the original data, per-value profiles, and digit/key views (DK1): +0.006 OOF over the baseline.
3. **The target-first language model.** Rows serialised as text, with the label as the first token, and a small GPT-2 fine-tuned on them:
   - Oversampling the frauds 3× took it from 0.9483 to 0.9503.
   - A second, smaller backbone (distilgpt2, DL1) beat a second seed of the same model: +0.00015 to each final against +0.00004.
   - On private, DL1 added +0.0002 to both finals (B58 vs B46, FB69 vs FB70), just as OOF said. The single public draw had said −0.00015.
4. **Nested rank→logit stacking** over a quality-floored pool, instead of hand-picked rank means: Final A +0.0008 OOF and +0.0008 private.
5. **Public members (Final B)** were worth about +0.0003 private over the best ours-only stack: 0.94938 vs 0.94910.

## What the private leaderboard taught us
**1. Two public-led decisions each cost ~0.0003 private.** Together they explain most of the gap between our best file (0.94938) and the final pick.

- **Dropping the public LM members (Nov 17).** OOF said this cost 0.00015. Public called it a tie, and we preferred the smaller exposure to unaudited test files. Private shows the same loss three times:

  | With public LMs | Without | Private Δ |
  |---|---|---|
  | FB17sr 0.94934 | FB19sr 0.94900 | −0.00034 |
  | FB21sr 0.94934 | FB22sr 0.94903 | −0.00031 |
  | FB23sr 0.94934 | FB24sr 0.94904 | −0.00030 |

- **Raising the stack's C from 0.01 to 0.1 (Nov 20).** The evidence for C 0.1 was +0.000035 OOF, below noise, plus +0.0001 public. On private, stronger shrinkage won in **every** twin pair:

  | Pool | C 0.1 | C 0.03 / 0.01 | Private Δ |
  |---|---|---|---|
  | FB28 legs | 0.94872 | 0.94889 (0.03); FB27 at 0.01: 0.94904 | +0.00017 / +0.00032 |
  | FB55 legs | 0.94900 | 0.94912 | +0.00012 |
  | FB75 legs | 0.94901 | 0.94911 / 0.94923 (0.01) | +0.00010 / +0.00022 |
  | FB76 legs | 0.94883 | 0.94894 | +0.00011 |
  | B58 (Final A) | 0.94907 | 0.94910 | +0.00003 |
  | B44 pool | 0.94886 | 0.94891 | +0.00005 |
  | wide pool | 0.94882 | 0.94891 | +0.00009 |

  Why: C was picked by comparing many variants on the *same* OOF. When the differences are that small, the winner is the variant that best fits that OOF's noise. That's selection bias, and it grows with the number of legs (Final B had 90–145). **Rule: when OOF can't separate two settings, take the simpler, more regularised one.**

**2. Public-only gains were null on private, exactly as our own rule said** ("a public-only effect with no OOF movement is provisional").
- The mixed-refit test files: public +0.00002 to +0.0001; private FB24/FB25/FB26/FB27 = 0.94904 / 0.94903 / 0.94904 / 0.94904.
- The 57 new members (Nov 28): public +0.0002 on both branches; private FB69 → FB75 −0.00001, and FB70 → FB76 +0.00001.

We broke the rule in point 1 and kept it here. Both outcomes confirm it.

**3. The public leaderboard top was fitted to the public labels.**
- Public #1 scored 0.98888. The private winner scored 0.95019, and many of the private top 50 climbed 500–900 places.
- We predicted this (README, Nov 25 and Nov 28): no data leak, and public "board models" built from hundreds of scored files. That's why our finals stayed CV-backed.

**4. The private slice is harder than the rest.** Private − OOF has a median of −0.0030 over 276 runs. Public − OOF is about 0, and S6E10's private − OOF was +0.00046. The offset is the same for everyone, so it doesn't change ranks. But a predicted private score built from the public offset would have been 0.003 too high.

## What went wrong in the process
- **Finals not selected.** The auto-pick took the top two public files, the very selection rule our analysis argued against. Here it cost little (0.94894 vs 0.94907 for the plan of record), but it was luck. **Next time: select finals on Kaggle the moment they're decided, a day early.**
- **`predict_private.py` was never run.** The predicted-private commitment (README §5.6) didn't happen, because it waited on the finals decision.
- **14 submission slots unused:** 4 on Nov 12 and all 10 on Nov 29. Near the deadline auto-fill is off, so an unbanked night sends nothing.
- **Decisions held open too long.** The Checkpoint 6 decisions (D1–D3) stayed open from Nov 25 to the end. The DL1 second seed (DL2) never ran, and the final picks were made under time pressure.

## Lessons to carry forward (playbook candidates)
1. **Where OOF can't separate two choices, take the simpler, more regularised one, never the public winner.** Both of our ~0.0003 losses were public-steered moves made inside OOF noise.
2. **The +0.0001 OOF "gate" is below resolution for stacks of 100+ legs** chosen by repeated comparison on one OOF. Freeze the stack recipe (pool rule, C) early and stop tuning it on OOF.
3. **Variety beats seeds,** for both LMs and stack legs.
4. **Check the scale of an input before closing a model family.**
5. **Operational:**
   - select finals a day early;
   - bank the queue for every remaining night;
   - write the predicted-private score at shortlist time, not at selection time.

## Repository map
| Path | What |
|---|---|
| `README.md` | the contract: data facts, frozen CV, the instrument (§4), standing decisions (§5), and the dated phase log (§8) with every pre-registration and result |
| `STATUS.md` | the one-screen status (final state) |
| `src/` | pipeline: `config.py`, `dataset.py` (the only contest-specific code), `encoders.py`, `learners.py`, `pipeline.py` |
| `scripts/` | run, submit and collect tooling (`run_local.py`, `collect_run.py`, `submit_run.py`, `submit_scheduler.py`), ensembling (`blend.py`, `public_lib.py`), analysis (`oof_lb_fit.py`, `split_resolution.py`, `leak_check_original.py`), VM chains (`vm_*.sh`) and the dashboard |
| `experiments/runs.csv` | every run: config, OOF, public and private scores |
| `experiments/ledger.csv` | per-run phase, axis, twin, verdict and one-liner |
| `experiments/private_scores.csv` | all 276 submissions with public and private scores |
| `reports/dashboard.html` | the experiment board |

Competition data and model predictions aren't included. The data comes from the Kaggle competition page and from `uditjain13/credit-card-fraud-detection-2026`.
