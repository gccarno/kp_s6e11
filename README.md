# kp_s6e11

Kaggle Playground Series S6E11, **Predicting credit card fraud**:
https://www.kaggle.com/competitions/playground-series-s6e11

This README is **the contract**: data facts, the frozen split, the instrument numbers, the
standing decisions, and the phase log. Where it disagrees with FINDINGS.md, this file wins.
The method is the user-level `kaggle-playbook` skill (S6E7–S6E10). Read its §10–§13 first.
The harness was ported from `../kaggle_playground_s6e10` (see the `kaggle-contest-bootstrap` skill).

---

## 1. Competition and data facts

| | |
|---|---|
| Target | `is_fraud` (float 0.0/1.0 in train.csv, int in the original); submit a **probability** |
| Metric | ROC AUC |
| Rows | train 699,960 · test 299,984 · original 20,000 |
| Positive rate | train 0.016700 (11,689 frauds) · original 0.016950 (339 frauds) |
| Features | 13 numerics, 6 boolean flags (read as 0/1), 5 categoricals (`merchant_category` 12, `card_type` 5, `auth_method` 5, `channel` 5, `device_type` 8 levels) |
| Missing | none in train, test or original |
| Source | Synthetic, generated from `uditjain13/credit-card-fraud-detection-2026` (CC0; external data allowed) |
| Limits | **10 submissions/day** (reset 00:00 UTC, no rollover) · 2 final selections |
| Deadline | **2026-11-30 23:59 UTC** |
| Public/private split | Not stated. Assume 20/80, the Playground default. |
| Day-1 public LB top | 0.95161 (2026-11-02 01:30 UTC) |

**Phase 1 facts** — TBD (`scripts/eda_phase1.py`): duplicates, drift, cardinality, relation to the original, lookup diagnostic.

**Implication of the rare positive class:** with only ~2,340 frauds per validation fold, fold AUCs are noisier than in S6E10 (44% positive). Expect a larger seed-noise floor and paired SD; the instrument in §4 must be re-measured, not copied.

## 2. Frozen CV (never change)

`StratifiedKFold(n_splits=5, shuffle=True, random_state=42)` over train.csv in file order (`src/config.py`). Every OOF file is aligned to this split. `compare_oof.py` refuses to compare files whose fold assignments differ.

## 3. Leakage rules

- Anything that reads the target is fitted **inside the fold, on training-fold rows only**. Target-encoded training rows get their values from an inner K-fold.
- Unsupervised transforms (frequency counts, category vocabularies, quantisation, profiles) may see train + test together.
- Original-dataset rows only ever go into **training** folds. The teacher is fit on the original only.

## 4. The instrument (the three numbers)

| Number | Value | Source |
|---|---|---|
| Seed-noise floor | **OOF SD 0.000133** over 6 A0 seeds (range 0.00036); public SD 0.00036 (range 0.00094). S6E10: 0.000039 | batch 1 |
| Paired dAUC SD, seed-twin pair (A0 vs A0s1) | public **0.000787** · private **0.000370** · full OOF 0.000220 | `split_resolution.py`, 400 boots |
| OOF→public fit, 30 pairs | slope **0.885**, residual σ **0.000616**, Spearman 0.92 (10 pairs on Nov 2: 0.886 / 0.000473) | `oof_lb_fit.py`, 2026-11-04 |
| **SHIPPING GATE** (σ ÷ slope) | **+0.0007 OOF — FROZEN 2026-11-04** (0.000696 over 30 pairs; proposed +0.0005 at Checkpoint 1) | `oof_lb_fit.py` |

How to read these:
- **A public delta below about 0.0008 is unreadable**, and a single public score is good to about ±0.0034. Judge on OOF.
- The private split resolves about 2× better than public (0.00037), but that is still 2.5× S6E10's, so expect real shake-up room among near-equal models.
- The gate is about 5× the OOF seed SD. Probes smaller than +0.0007 can still be real; they go to Gate 2 (blend ADD/SWAP), never to a solo ship.

## 5. Standing decisions (2026-11-01)

1. **Code reaches Kaggle as a private dataset** (`gcarno/s6e11-code`, via `scripts/push_code.py`). The repo stays private until the close.
2. **Artifact policy (carried from S6E10):** public notebooks are read for ideas from day 1; public OOF/test pairs enter **Final B only**, fold-aligned and with a manifest, from Phase 5 (about Nov 21). Final A is ours-only.
3. **Phase checkpoints.** Each phase ends with a write-up and needs the user's approval before the next phase.
4. **AUC is invariant to monotone transforms**: calibration, temperature, clipping are not knobs.
5. **Compute is free-tier only**: Kaggle kernels (CPU, ~30 T4-hours/week), oci-free (2 ARM cores, 12 GB), laptop for analysis. oci-burst is gone; large blends run as Kaggle CPU kernels over `pack_pool.py` memmaps.
6. **Predicted private score committed by Nov 29** (`scripts/predict_private.py --write`).

## 6. Data model notes

TBD (Phase 1/2).

## 7. Plan

Plan of record: `C:\Users\gccar\.claude\plans\i-am-starting-another-sprightly-galaxy.md`.

| Phase | Dates | Checkpoint |
|---|---|---|
| 0 Bootstrap | Nov 1–3 | harness ported, A0 laptop = VM = kernel, first submission, dashboard |
| 1 EDA, floor, calibration | Nov 3–6 | EDA findings, frozen instrument |
| 2 Lookup hunt + representation | Nov 6–12 | adopted representation (profiles, teacher, fraud features) |
| 3–4 Diversity + blending | Nov 12–21 | ours-only blend = Final A candidate |
| 5 Public libraries + finals | Nov 21–30 | predicted private by Nov 29; finals Nov 30 |

## 8. Phase log

### Phase 0 — bootstrap (2026-11-01)

- Data downloaded to `data/` (gitignored); original to `data/original/`.
- Harness ported from S6E10; `src/config.py` and `src/dataset.py` rewritten for S6E11. Every previously hard-coded constant (slug prefix, row counts, VM path, autofill cutoff, dates) now comes from `config.py`.
- **S6E10 defects fixed in code:**
  - **Resubmits** (127 of 268 S6E10 submissions): root cause found — the CLI's submissions listing returns only the newest 20 rows by default, so older submissions vanished from `submitted_ids()`. `kaggle_io.submissions_table()` now pages the SDK (verified: 268/268 S6E10 rows); the scheduler also refuses any run_id in its own `submit_log.csv`. Tests: `tests/test_kaggle_io.py`, `tests/test_submit_scheduler.py`.
  - **VM drift**: `scripts/vm_sync.sh` replaces `git pull; ...` and exits non-zero on a failed pull or dirty tracked files.
  - **Tag collisions**: `runlog.check_tag_free` refuses a used run_tag before any compute.
  - **TFM cost**: `collect_run.py` requires `--projected-hours` for tabpfn/tabicl and refuses > 11 h.
  - **Predicted private**: `scripts/predict_private.py`.
- Generic parts moved to user-level skills: `kaggle-playbook` (method + new §13 S6E10 lessons), `kaggle-cli`, `kaggle-submission-scheduler`, `kaggle-contest-bootstrap`.
- **Parity:** A0 on laptop (x86), oci-free (ARM) and a Kaggle CPU kernel: identical fold AUCs; OOF max |Δ| 2e-16 (laptop vs VM) and 0.0 (kernel vs VM).
- **A0** (`77082a82`, raw LightGBM, 24 columns): OOF **0.94458**, public **0.94548**. Early-stops at 150–200 rounds with 63 leaves; fold SD 0.0034 (about 10× S6E10's, from the 1.67% positive rate).
- **Batch 1, seed twins A0s1–A0s5** (submitted, calibration only): over 6 seeds, OOF mean 0.944557, **SD 0.00013** (range 0.00036); public mean 0.94592, **SD 0.00036** (range 0.00094); public − OOF ≈ +0.0014.
  - *Reading:* the seed-noise floor is about 3× S6E10's and the public seed SD about 2.4×. A single submission's public score is good to roughly ±0.0007, so **public deltas below ~0.001 are unreadable**. Gate 1 will be well above S6E10's +0.00014 and has to be set from these numbers plus `oof_lb_fit.py` (Phase 1).
- **Scheduler cron installed** on oci-free by the user (2026-11-02): `15 23 * * *`, gated on `vm_sync.sh`.

### Phase 1 — EDA, floor and calibration (2026-11-02)

**EDA facts** (`scripts/eda_phase1.py`, `scripts/residual_lookup.py` on A0):
- No duplicate feature rows; no test row repeats a train row; **no drift** (adversarial AUC 0.4987).
- No competition row copies an original row. `account_balance_usd` values match a unique original row for 74% of train, but those rows agree on the label only at the chance rate (0.966 vs 0.967), so there is no label copy.
- **`customer_age` is lookup-like**: raw dispersion ratio 29.6 (every other numeric 1.1–1.7), and A0's residual chi2/df is **6.5**. The per-age fraud rate is jagged rather than smooth: age 30 has 0 frauds in 1,370 rows, age 32 0.03%, age 36 3.1%, age 70 6.7%.
- The six flags, `cvv_retry_count` and `prior_disputes` also show leftover signal at A0 (chi2/df 2.5–6.5, with few groups each). A plausible cause is that A0's early-stopped 63-leaf trees under-use them; the capacity points below test this.
- High-cardinality numerics (amount, balance, distance, velocity, risk score) and their pairs with categoricals sit at chi2/df ≈ 1.0–1.2: no route-style key there.

**Calibration batch, pre-registered** (`scripts/phase1_calib.sh`; strict twins of A0, banked for the scheduler):
- **AGEC**: `num_as_cat:["customer_age"]`. This is the lookup probe. Hypothesis: age is a key; mechanism: a categorical split reads each age's rate. Expect a clear OOF gain. No frozen gate exists yet, so a gain counts as real if it is above 3× the seed SD (0.0004).
- Capacity and learning-rate points: L15, L7, L255, LR02, MC200.
- Degraded points (spread for the OOF→LB fit): D1 (no age), D2 (no flags), D3 (no categoricals).
- Family points: X1 (XGBoost), G1 (logistic regression); K1 (CatBoost) on a Kaggle kernel.
- After the batch: `oof_lb_fit.py` (≥ 10 pairs), `split_resolution.py` (A0 vs A0s1), then freeze Gate 1 = max(σ/slope, seed floor) at Checkpoint 1.

**Calibration results (2026-11-02)** — OOF Δ vs A0 0.94458:

| Run | OOF | Δ | Public |
|---|---|---|---|
| L7 (num_leaves 7) | 0.946601 | **+0.0020** | 0.94724 |
| L15 | 0.945992 | +0.0014 | banked |
| LR02 (lr 0.02) | 0.945860 | +0.0013 | banked |
| K1 CatBoost (kernel) | 0.945847 | +0.0013 | banked |
| X1 XGBoost | 0.945483 | +0.0009 | banked |
| MC200 | 0.945102 | +0.0005 | banked |
| **AGEC** (age as categorical) | 0.944115 | **−0.0005** | banked |
| L255 | 0.942629 | −0.0020 | banked |
| G1 logistic | 0.941706 | −0.0029 | 0.94221 |
| D1 no age | 0.939084 | −0.0055 | banked |
| D3 no categoricals | 0.931033 | −0.0135 | 0.93364 |
| D2 no flags | 0.912623 | −0.0320 | 0.91753 |

- **Capacity is the first lever.** Smaller trees win monotonically (255 → 63 → 15 → 7 leaves: 0.9426 → 0.9446 → 0.9460 → 0.9466). Logistic regression is only 0.003 behind GBDT, so the signal is largely additive with few deep interactions. Under L7 the flag residuals fall from 3–6 to ~1.0–1.3, so **the flags' leftover signal at A0 was overfitting, not missing information.**
- **AGEC failed its pre-registered expectation.** Mechanism: in 63-leaf trees, LightGBM's categorical split partitions the 64 ages by in-fold gradient statistics, and with ~180 frauds per age that partition fits noise. **Age is still a lookup**: residual chi2/df on age is 5.4 even under L7 (14.2 under logistic regression), and dropping age costs 0.0055 (D1). The next test is a smoothed in-fold target encoding of age on the L7 base (Phase 2).
- Families: CatBoost +0.0013 and XGBoost +0.0009 at their defaults; both are diversity candidates for Phase 3–4.

### 2026-11-02 — Phase 2 start (user approved). Batch 3 pre-registered (`scripts/batch3_phase2a.sh`)
All are strict twins of the champion **L7** (OOF 0.946601). Gate 1 (proposed) is **+0.0005 OOF**, i.e. a run must reach ≥ 0.94710 to replace L7. Runs below the gate still go to Gate 2 (blend ADD/SWAP) at Phase 3–4. All are banked for the scheduler.

| Tag | Change | Hypothesis / mechanism | Expect |
|---|---|---|---|
| T1 | `te_cols:[customer_age]` | Age is a lookup (L7 residual chi2/df 5.4). A smoothed in-fold per-age rate is one monotone column, not a noisy 64-way split (the failure mode of AGEC). | gain |
| T2 | `teacher` | The original's decision function denoises the label. Only 339 original frauds. | small |
| O1 | `use_origin_extra` | 20k extra rows (vs 560k) | null |
| F1 | `fe_flag_count` | Fraud rises with the number of flags; one additive column saves a 7-leaf tree several splits. | small |
| F2 | `freq_cols` on 4 high-card numerics | Generator artefacts in value frequency. Residuals say none (chi2/df ≈ 1). | null |
| C1 | `num_leaves 4` | The capacity trend continues below 7. | ? |
| C2 | L7 + `learning_rate 0.02` | LR02's +0.0013 at A0 stacks on L7. | small gain |

**Batch 3 results (2026-11-03)** — OOF Δ vs L7 0.946601:

| Run | OOF | Δ | Verdict |
|---|---|---|---|
| C1 num_leaves 4 | 0.947378 | **+0.00078** | **PASSES Gate 1 → champion** |
| T1 age TE | 0.947089 | +0.00049 | at the gate (miss by 0.00001); real (3.7× seed SD) |
| C2 lr 0.02 | 0.946893 | +0.00029 | below gate |
| F2 freq | 0.946818 | +0.00022 | below gate; Gate 2 candidate |
| F1 flag count | 0.946677 | +0.00008 | null |
| T2 teacher | 0.946566 | −0.00004 | null (339 original frauds is too few) |
| O1 origin rows | 0.946179 | −0.00042 | harmful |

- The capacity trend continues: 63 → 7 → 4 leaves each help. Under C1 the age residual is still 4.3 and `hours_since_last_txn` is 1.44; everything else is ≈ 1.0.
- The smoothed TE worked where the categorical (AGEC) failed: the same information, but one shrunken column instead of a noisy 64-way partition.
- The original dataset is not useful this month (teacher null, rows harmful). This differs from S6E10, which had a bigger original and label flips as the noise model.

### 2026-11-03 — Batch 4 pre-registered (`scripts/batch4_c1base.sh`)
All are strict twins of **C1** (0.947378). Gate 1 (proposed): ≥ 0.947878.
- T4: age TE on C1 (expect about +0.0005).
- T5: hours TE (small).
- N3, N2: 3 leaves and stumps. N2 also measures how much the interactions are worth.
- F3: frequency on C1.
- C3: lr 0.02.
- C1s1/C1s2: seed twins.

**Batch 4 results (2026-11-03)** — vs C1 0.947378. The C1 seeds are 0.947378 / 0.947202 / 0.947316 (mean 0.947299, SD 0.00009), so C1 was a slightly high draw.

| Run | OOF | Δ vs C1 | Verdict |
|---|---|---|---|
| **T5** TE hours_since_last_txn | **0.948183** | **+0.00081** | **PASSES → champion** (+0.00088 vs the C1 seed mean) |
| T4 TE customer_age | 0.947837 | +0.00046 | at the gate again; replicates T1 (+0.00049) |
| N3 num_leaves 3 | 0.947661 | +0.00028 | below gate; the capacity trend is flattening |
| F3 freq | 0.947406 | +0.00003 | null (F2's +0.0002 on L7 does not replicate) |
| C3 lr 0.02 | 0.947289 | −0.00009 | null |
| N2 stumps | 0.946592 | −0.00079 | interactions are worth ~0.0008; 3–4 leaves is the optimum |

- **The pre-registration miss teaches something.** I expected T5 to be "small" because hours' residual chi2/df was only 1.44. But over 1,850 groups the null SD of chi2/df is √(2/1850) = 0.033, so 1.44 is z = 13, overwhelming evidence. `residual_lookup.py` now prints z. Under T5 the hours residual vanishes; age is z = 19.6; merchant_risk_score 3.6, balance 3.8, amount 3.0, distance 2.6.
- **Age TE has replicated twice at +0.0005**, right at the gate. Gate 1 is still proposed. It will be re-fit tonight; if the re-fit lands at or below 0.00046, age passes on its own, and either way T6 tests it on T5.

### 2026-11-03 — Batch 5 pre-registered (`scripts/batch5_t5base.sh`)
All are strict twins of **T5** (0.948183); the gate is ≥ 0.948683.
- T6: + age TE.
- T7–T10: + TE of merchant_risk_score / balance / amount / distance. These are ranked by residual z; T10 is expected null.
- N3b: 3 leaves.
- S1/S2: te_smooth 5 / 100.
- T5s1: seed twin.

**Batch 5 results (2026-11-03)** — vs T5 0.948183. T5's seed twin T5s1 scored 0.947792 (−0.00039), so T5 is probably a high draw. The TE inner folds are seeded by cv_seed + fold, so this is model noise, not encoding noise.

| Run | OOF | Δ vs T5 | Verdict |
|---|---|---|---|
| T6 + age TE | 0.948594 | +0.00041 | near the gate, **3rd replication** (+0.00049, +0.00046, +0.00041) |
| N3b 3 leaves | 0.948440 | +0.00026 | below gate (replicates N3 +0.00028) |
| T8 balance TE | 0.948266 | +0.00008 | null |
| T7 merchant_risk TE | 0.948154 | −0.00003 | null |
| S2 smooth 100 | 0.948115 | −0.00007 | null |
| S1 smooth 5 | 0.948102 | −0.00008 | null |
| T10 distance TE | 0.948069 | −0.00011 | null |
| T9 amount TE | 0.947980 | −0.00020 | null / slightly harmful |

- **Residual z of about 3 doesn't pay.** Four columns at z 2.6–3.8 gave nothing when target-encoded, while hours (z = 13) gave +0.0008 and age (z = 20) about +0.0004. Model misspecification inflates chi2/df a little everywhere, so a working threshold is z ≳ 10. The lookup axis is now down to age.
- Smoothing is flat between 5 and 100.

### 2026-11-03 — Batch 6 pre-registered (`scripts/batch6_bagged.sh`)
Effects are now ~0.0003–0.0005, comparable to the single-seed noise at T5. So the deciding twins are **seed-bagged** (seed_bag 3, which averages 3 model seeds per fold).
- T5b: T5 bagged (the base).
- T6b: + age TE, the decision.
- N3c: T6b with 3 leaves.
- T5s2: a third T5 seed, to measure the noise.

**Batch 6 results (2026-11-03, seed-bagged ×3)**
- T5b 0.948232. The T5 single seeds are 0.948183 / 0.947792 / 0.947953 (mean 0.947976, SD 0.00020). Bagging gives +0.00026 over the seed mean.
- **T6b (+ age TE) 0.948614, +0.00038 vs T5b.** That is the 4th replication: +0.00049, +0.00046, +0.00041, +0.00038 (mean +0.00044). It is never above the proposed +0.0005 gate in a single twin, but four independent twins with a mechanism (age z = 20) put it far beyond noise.
- **N3c (3 leaves) 0.948823, +0.00021 vs T6b.** That is the 3rd replication: +0.00028, +0.00026, +0.00021. Best OOF to date.
- Queued for Nov 4 (after tonight's 10): N3c, T6b, T5b.

### Checkpoint 2 (2026-11-03): representation
Proposed adopted representation: **LightGBM, 3–4 leaves, seed_bag 3, plus smoothed in-fold TE of `hours_since_last_txn` and `customer_age`** (N3c, OOF 0.948823; +0.0042 over A0). The open decision is whether a replicated sub-gate effect can be adopted (see STATUS).

### 2026-11-03: Checkpoint 2 held open (Phase 2 closure)
The user asked whether we were getting ahead of ourselves. Partly yes: Checkpoint 2 was called before three exit tests were met. Those tests are a frozen Gate 1, a public score for the representation, and the residual loop closed on the new best model. Checkpoint 2 stays open until about Nov 5–6 (plan file, "Phase 2 closure").

**Residual test on N3c (`d3c52c27`).**
- Per-value keys are clean. The largest is merchant_risk_score at z 4.2. Hours (−3.2) and age (−2.3) are absorbed. No pair (column × category, age × everything, FLAGS tuple) reaches z 2.
- **Digit keys are not clean.** Digits come from round(v×100), and the test is conditioned on N3c's OOF residuals.

| key | groups | chi2/df | z |
|---|---|---|---|
| account_balance_usd thousands digit | 10 | 7.96 | **15.6** |
| amount_usd tens-of-cents digit | 10 | 7.37 | **14.2** |
| amount_usd cents (00–99) | 100 | 2.50 | **10.6** |
| distance_from_home_km tens-of-hundredths | 10 | 4.82 | 8.5 |
| merchant_risk_score units digit | 10 | 4.29 | 7.4 |
| amount_usd units digit | 10 | 3.48 | 5.5 |

These are the only keys above z 10. The per-value test can't see them because a digit pools thousands of distinct values. This was the Phase 2 plan item "amount rounding/digit features", which had never been run.

**Batch 7 pre-registered (`scripts/batch7_digits.sh`).** These are strict twins of N3c.
- New key `fe_digit_decimals` (default 0, so the old path is unchanged). It computes digits in exact integer arithmetic, so powers can be negative (cents).
- All four runs use powers −2..3.

| run | digits of | expectation |
|---|---|---|
| DG1 | amount_usd | |
| DG2 | account_balance_usd | |
| DG3 | distance_from_home_km | smaller |
| DG4 | all of the above + merchant_risk_score | ≥ best single |

Gate: +0.0005 OOF over N3c 0.948823, or the frozen Gate 1 once fitted.

### 2026-11-04: Gate 1 frozen; first public read of the representation; batch 7 results
**Gate 1 frozen at +0.0007 OOF.** That is σ/slope over 30 OOF→public pairs: slope 0.885, residual σ 0.000616, Spearman 0.92. It is stricter than the proposed +0.0005. Under it, only C1 (+0.00078) and T5 (+0.00081) passed as single twins. Age TE, 3 leaves and digits all sit below it. They can still be adopted on replication, which is the open Checkpoint 2 question, or enter through Gate 2.

**Public scores for the Phase 2 representation.**

| run | OOF | public | public − OOF |
|---|---|---|---|
| T5 | 0.948183 | 0.94859 | +0.00041 |
| T5b | 0.948232 | 0.94856 | +0.00033 |
| T6b | 0.948614 | 0.94877 | +0.00016 |
| N3c | 0.948823 | 0.94862 | −0.00020 |

The typical public − OOF offset is +0.00092. N3c therefore sits about 0.0011 below the line, about 1.8σ.

Across all 12 public scores in the T5 family (OOF 0.9478–0.9488), public is flat at 0.9485–0.9489. The public split's paired SD (0.00079) is larger than the whole OOF spread within the family, so public can neither confirm nor refute the age TE / 3-leaf gains.

Reading:
- The big step transferred. A0 → T5 is +0.0036 OOF and +0.0031 public, as the slope predicts.
- The last ~0.0006 of OOF (age TE, 3 leaves) is unconfirmed on public. Treat it as OOF-only evidence: four replications for age TE, three for 3 leaves.

**Batch 7 (digits; strict twins of N3c 0.948823).** One correction first: the balance key at z 15.6 is the **tens-of-dollars** digit, not thousands as written above.

| run | OOF | Δ | verdict |
|---|---|---|---|
| DG1 amount digits | 0.948996 | +0.00017 | below gate |
| DG2 balance digits | 0.948993 | +0.00017 | below gate |
| DG3 distance digits | 0.948846 | +0.00002 | null |
| **DG4 all four** | **0.949164** | **+0.00034** | below gate; best OOF |

Under DG4 the digit residuals collapse: amount tens-of-cents 14.2 → 3.0, balance tens-of-dollars 15.6 → 2.9, distance 8.5 → 2.2, merchant_risk units 7.4 → −0.1. So the lookup is absorbed. It was worth about +0.0003 AUC: strong statistically, small in AUC, which fits a large effect on few rows.

Queued on the VM for tonight: DG4, then DG1.

### 2026-11-04: Batch 8 pre-registered (public A/B of the two candidate bases; `scripts/batch8_public_ab.sh`, oci-free)
The user asked: why not run both candidate bases briefly and let the public leaderboard pick? Checkpoint 2 is choosing between **DG4** (best OOF 0.949164, built on sub-gate gains) and **T5** (the last base that passed the gate on its own).
- DG4s1, DG4s2: seed twins of DG4. With tonight's DG4 that gives three public scores, to set against the four T5-family seeds already scored (T5 0.94859, T5s1 0.94877, T5s2 0.94868, T5b 0.94856; mean 0.94865).
- T5D: T5b + all digits, a strict twin of T5b. It separates "digits" from "age TE + 3 leaves".

**What public can and can't show.**
- Expected DG4 − T5 gap: 0.885 × 0.0010 ≈ **+0.0009 public**.
- The public split's paired SD is 0.00079. Averaging seeds removes model noise but **not** split noise: the same 20% of rows score every submission.
- So a gap near +0.0009 is about 1.1 SD. That is suggestive, not decisive.

**Decision rule, set before the scores arrive:**
- DG4 seed-mean ≥ T5 seed-mean + 0.0004 → DG4 is the base.
- DG4 more than 0.0004 *below* → T5 is the base, and the age/leaves/digit gains are treated as OOF overfit.
- Anything in between → unresolved. The base follows OOF (DG4), and T5 stays as the Final A hedge.

### 2026-11-04: Plan amended with a GPU track and tabular LLMs; Step 0 shows the data is GPT-2/GReaT generated
**Source.** The S6E10 1st-place writeup (Chris Deotte, "TFMs and LLMs with tabular data") argues Playground data is made by **GReaT**:
- GPT-2 is fine-tuned on the original data as `"column is value"` text, in a random column order.
- It samples rows label first.
- His best single model is a GPT-2 that reads the row as text with the target first and scores with Bayes' rule: 0.96242 OOF, vs tuned XGBoost 0.96149 and TabPFN-3.5 0.96115.

**Plan change (user):**
- Three tabular-LLM legs are added after TabPFN-3.5, in this order: LLM + tabular embeddings, LLM + text target last, LLM + text target first.
- GPU work moves to its own track, starting now, so no weekly Kaggle GPU quota is wasted. The track is independent of the Checkpoint 2 base decision, because these models read raw columns or raw text.
- Calendar and recipe: plan file, section "Tabular LLMs".

**Step 0 (`scripts/great_fingerprint.py`, CPU, analysis only). Result: positive.**
- **Tokenizer fingerprint on `account_balance_usd`:**
  - In the original, 12.4% of balances are 3 GPT-2 tokens (`_455|.|52`: a 3-digit number is one token).
  - In train, 0.02% are, even though train has *more* balances below 1000 (35% vs 24%).
  - Train writes them as two tokens (`_6|09|.|86`), the "prefix + 2-digit" pattern of the 4-digit balances (`_11|10|.|88`). A sampler working in GPT-2 tokens does this; a numeric generator wouldn't.
  - It is the same kind of fingerprint the writeup reports for S6E10 distances.
- **Label signal beyond magnitude in the first token** (z of fraud rate by first GPT-2 token, vs value quantiles with the same number of bins):
  - balance 18.8 vs 12.1;
  - distance 3.4 vs 1.5;
  - amount 141 vs 93.

  This fits Phase 2's digit residuals (z 14–16), which DG4 absorbed for +0.00034 OOF: they are the trees seeing the generator's token structure indirectly.
- **Other signs:**
  - Train writes the target as `0.0`/`1.0` (the original uses `0`/`1`): it was parsed back from generated text.
  - Low-temperature duplicates (`609.86` twice in a random sample of 8).
- **Label rate:** 0.01670 in train vs 0.01695 in the original. Inconclusive without the replica model.

**Consequence.** The target-first ("Storyteller") leg is expected to be the strongest single model here, as in S6E10. The order in the GPU queue still follows the user's plan. Week 1 holds TabPFN-3.5 plus the timing smokes for all three LLM kernels; the first GPU kernel launches only after the user approves.

### 2026-11-05: GPU track, leg 1: TabPFN-3.5 (Z0s smoke, Z1 pre-registered)
- **Z0s smoke (`a68bc0ca`):** 5% of rows, 2 folds, T4. OOF 0.9364 in 3 min. The install, checkpoint, `tfm_lean` patch and code path all work on S6E11 columns. Never submitted.
- **Z1, pre-registered:** `learner: tabpfn` on the raw columns, with the full fold context of about 560k rows and `n_estimators=1`. It is the same recipe as S6E10's Z1.
  - **Projected time:** about 9 T4-hours (S6E10 took about 8 h at the same context size).
  - **HYPOTHESIS:** in-context learning is a different inductive bias from the GBDTs, so it gives a new view for the blend. In S6E10, TabPFN was 0.0010 below our GBDT solo but passed Gate 2 by a wide margin.
  - **Prediction:** solo 0.947–0.949, i.e. at or below DG4 (0.94916).
  - **GATE:** ADD contribution to the Phase 4 ours-only blend at constant pool size. The solo score is reported, not gated.

### 2026-11-05: Batch 8 OOF results (public A/B pending)

| Run | OOF | Comparison |
|---|---|---|
| DG4s1 | 0.949199 | DG4 0.949164 |
| DG4s2 | 0.949221 | DG4 0.949164 |
| T5D | 0.948625 | T5b 0.948232 |

- **DG4 seeds:** the 3-seed spread is 0.00006, consistent with seed SD 0.0002 after bagging. The DG4 mean is 0.949195.
- **T5D:** +0.00039 over T5b, **below gate** (+0.0007).
  - Digits now replicate on a second base: +0.00034 on N3c and +0.00039 on T5b. The size is stable at about +0.0004 and never reaches the gate on its own.
  - Step 0 gives them a mechanism: GPT-2 token structure.
- **Next:** the decision rule (above) is applied after the Nov 5 23:15 UTC submissions score.
  - The VM queue is DG4, DG1, DG4s1, DG4s2, T5D, then auto-fill.
  - The b8q auto-enqueue step stalled, so I killed it and queued the runs by hand.

### 2026-11-05: Public A/B result; Z1 result; Checkpoint 2 closed; Phase 3 starts (user approved)
**Public A/B** (submitted manually at 11:10 UTC so the answer came the same day; the scheduler's dedupe guard skips them tonight):

| Run | Public |
|---|---|
| DG4 | 0.94895 |
| DG4s1 | 0.94884 |
| DG4s2 | 0.94901 |
| **DG4 mean** | **0.94893** |
| T5 family mean | 0.94865 |
| T5D (T5b + digits) | 0.94894 |
| DG1 | 0.94847 |

- **The rule says unresolved:** DG4 − T5 = **+0.00028**, between −0.0004 and +0.0004. Per the pre-registered rule, the base follows OOF, so **DG4 is the base**, and T5 stays as the Final A hedge.
- **What's behind it, a split worth recording:**
  - **The digits transfer to public:** T5D − T5b = +0.00038 and DG4 − N3c = +0.00031, matching their OOF gains (+0.0004 and +0.0003).
  - **Age TE and 3 leaves still don't show on public:** DG4 ≈ T5D (0.94893 vs 0.94894), and N3c ≈ T5 family.
  - So the public-confirmed part of DG4 is T5 + digits. Age TE and 3 leaves stay in the base on OOF evidence alone (replicated ×4 and ×3).

**Z1, TabPFN-3.5 (`e35db2a5`):**
- OOF **0.948088**, inside the predicted 0.947–0.949. Runtime 7.5 T4-hours.
- Logit correlation with DG4 is 0.974.
- A quick 2-way logit blend with DG4 gives 0.949420 at w = 0.3, **+0.00026**. The weight was chosen in-sample, so this is indicative only; the formal Gate 2 comes in the Phase 4 blend.

**Checkpoint 2 closed.**
- Representation is **DG4**: 3 leaves, hours + age TE, seed_bag 3, and the digit features of amount, balance, distance and merchant risk.
- Gate 1 is frozen at +0.0007.

**Phase 3, batch 9 (pre-registered): family legs on DG4, on Kaggle T4.** They run on GPU so this week's quota isn't wasted.
- **K2 `learner: cat`** (CatBoost, `task_type: GPU`, default params). At baseline K1 was +0.0013 over A0.
- **X2 `learner: xgb`** (`device: cuda`, default params). At baseline X1 was +0.0009.
- **M1 `learner: mlp`** (PLR + embeddings, defaults).
- Each is a strict twin of DG4: the GPU params are inert for LightGBM and are in the base.
- **HYPOTHESIS:** other families err in different places from LightGBM on the same features.
- **GATE:** ADD contribution to the ours-only blend at constant pool size (Gate 2). The solo score is reported only.

### 2026-11-05: Batch 9 collected; LLM learner built; L0t timing kernel pre-registered

| Run | Model | OOF | T4 time |
|---|---|---|---|
| X2 | XGBoost | 0.947773 | 3 min |
| K2 | CatBoost | 0.947492 | 10 min |
| M1 | MLP | 0.946825 | 8 min |

- All three are below DG4's 0.949164 on their own, which is expected at default capacity; each was tuned for nothing. Gate 2 decides them at the Phase 4 blend.
- **GPU used this week:** about 8 T4-hours (Z1 7.5 h, plus the batch 9 runs and the smoke test).

**`src/llm_tab.py`** (`learner: "llm"`, params in `llm_params`):
- **Modes:**
  - `embed`: each field is one vector (column embedding plus a value lookup or PLR), fed to GPT-2 via `inputs_embeds`.
  - `text_last`: next-token " 1" vs " 0".
  - `text_first`: Bayes over 2 labels, log-sum-exp over `n_orders` field orders, with an optional GReaT-style replica pre-train on the 20k original rows.
- **Rows** become `" col is value"` fields, pre-tokenised once per distinct value, shuffled every step, and joined with ",". Values are written as the csv writes them (`dataset.INT_COLS`; flags as True/False).
- **Compute:** fp16 autocast; DataParallel over T4×2, with the per-row loss reduced inside forward so the gather stays small; fused cross-entropy, so only one fp32 copy of the (B, L, 50257) logits exists.
- **Harness wiring:** `make_probe_kernel.NET` turns internet on for the Hugging Face weights. `llm` joins `collect_run.TFM_LEARNERS`, so every launch needs `--projected-hours`.
- **Tested** on CPU with `sshleifer/tiny-gpt2`: all three modes train, score and return finite predictions, and the timing mode prints its projections. A text_first row is about 225 GPT-2 tokens. pytest: 16 passed.

**L0t (pre-registered, timing only, never submitted):** `learner: llm, time_only: true` on fold 0 of the full data, GPT-2 small, batch 32, 8 orders, T4.
- For each mode it measures training rows/s over 200 steps and scoring sequences/s over 1,024 rows, then prints the per-fold hours at 1 epoch, plus the replica cost for 60 epochs on 20k rows.
- **Decision it feeds:** the reduced recipe (epochs, orders, test-scoring strategy) for each leg. No leg launches without a projection under 11 h per kernel.

### 2026-11-05: L0t timing result; L1 (LLM + tabular embeddings) pre-registered
**L0t (`9573c345`, 11 min, T4 ×1: the Kaggle "T4" accelerator is one GPU, so DataParallel did not engage):**

| Mode | Train rows/s | Score seq/s | Peak memory | Hours per fold (1 ep, 8 orders) |
|---|---|---|---|---|
| embed | 346 | 1,615 | 2.3 GB | **1.06** (train 0.45 + score 0.61) |
| text_last | 36 | 106 | 10.8 GB | 13.5 (train 4.3 + score 9.3) |
| text_first | 35 | 105 (16 passes per row) | 10.8 GB | 23.2 (train 4.5 + score 18.7), plus replica 9.6 h at 60 ep |

- A text row is 225 GPT-2 tokens. Our long snake_case column names cost about a third of them.
- On a T4 the text modes are about 17× slower than the writeup's A100 (600 rows/s).
- **Consequence:** the text legs can't use the writeup's recipe on free compute. Scoring dominates the cost: 2 labels × orders × (val + test) on each fold. The cuts are planned in the next entry and need code: a last-position-only head for text_last, test scored by a subset of fold models, one kernel per fold, fewer orders, and a fraction of an epoch.

**L1, pre-registered:** `learner: llm, mode: embed`, 1 epoch, batch 128, lr 1e-4, 4 orders, all 5 folds in one kernel.
- **Projected time:** about 5.5 T4-hours (≤ 1.06 h per fold at batch 32; the larger batch should only be faster).
- **HYPOTHESIS:** a pretrained transformer reading the row as a set of field vectors is a new inductive bias (attention across fields) for the blend.
- **PREDICT:** solo 0.940–0.948 (S6E10's Q-FT was public-notebook grade, below GBDTs).
- **GATE:** Gate 2 ADD at constant pool size.

### 2026-11-05: R0 (GReaT-style replica) pre-registered: GPU week-1 budget
- **Why now:** the replica learns from the 20k original rows only, which are the generator's own training data. So it is fold-independent, has no leakage, runs once, and becomes the starting point for both text legs.
  - In the S6E10 writeup a 60-epoch replica beat an 8-epoch one by +1.2e-3 AUC after fine-tuning.
  - Running it this week uses quota that would otherwise be lost. The leg order is unchanged; this is preparation for leg 3.
- **R0 config:** `learner: llm, replica_only: true, replica_epochs: 50`, GPT-2 small, batch 32, lr 5e-5.
  - Rows are written as `" col is value"` fields in a random order, with the label as one more field at a random position, as GReaT trains. The loss is on every token.
  - It saves weights every 10 epochs and at the end to the kernel output `replica/`, so a timeout still leaves a checkpoint. It returns the prior for every fold and is never submitted.
- **Projection:** 1.0M rows at about 35 rows/s (L0t) ≈ 7.9 h, so 8.5 h with load and save.
- **GPU this week:** about 8 h used, plus L1 5.5 h and R0 8.5 h, ≈ 22 of about 30 h.

### 2026-11-06: L1 and R0 collected; text_last cuts built; LT1 folds 0–1 pre-registered
**L1 (`683f7e77`, LLM + tabular embeddings, 1.8 h): OOF 0.917295. Fails Gate 2.**
- Fold AUCs range 0.911–0.925. That's 0.03 below DG4 and below the predicted band of 0.940–0.948.
- **Gate 2** vs pool DG4 Z1 X2 K2 M1 (rank mean 0.949155): ADD −0.00150 (sd 0.00012), SWAP −0.00194. In the nested logit stack its weight is −0.014, and the stack moves by +0.00001.
- **Verdict:** GATE2-FAIL. No more GPU goes to the embed mode.
  - **Why it's weak:** one epoch is about 4.4k steps for a transformer whose field vectors start untrained (only GPT-2's body is pretrained, and it was pretrained on text, not on these vectors). The training loss was still noisy (0.04–0.14).
  - The writeup's Q-FT was not a top model either. The text modes are where the generator hypothesis bites.

**R0 (`319385f9`, 5.4 h): the replica is done.**
- 50 epochs on the 20k original rows at 51 rows/s. This kernel got **T4 ×2** (log: `device cuda x2`), unlike L0t's ×1, so Kaggle's "T4" can come as one or two GPUs.
- Per-token loss: 3.57 → 0.610 at epoch 5 → 0.598 at epoch 45. It was nearly flat after about 5 epochs.
- The weights are in the kernel output `replica/` (`gcarno/s6e11-r0`) and are mounted into later kernels as a kernel source.

**Code (default path bit-identical, checked on a 5% sample at HEAD vs the working tree):**
- **`only_folds`:** runs a subset of folds. Skipped folds stay NaN in the OOF, and the test prediction averages only the fold models that ran.
  - `scripts/merge_folds.py` joins the parts into one archived run. It refuses overlapping or missing folds.
  - It was tested by splitting X2 into 3 parts and re-joining: OOF 0.947773 exactly, test difference 2e-16.
- **text_last last-position head:** trains and scores on the prompt ending `"... is_fraud is"`, running the LM head on the last token only. This is the same quantity as before, log p(label | prompt), but the (B, 225, 50257) logits are never formed.
- **`llm_params.init_from`:** a kernel slug. `make_probe_kernel` adds it to `kernel_sources`, and `llm_tab` loads `replica/` from it, failing loudly if it's missing.
- **`llm_params.test_orders`:** the number of orders used to score test (0 means `n_orders`).

**LT1, pre-registered (GPU leg 3: LLM + text, target last).**
- **Config:** `mode: text_last`, `init_from: s6e11-r0`, 0.5 epoch, batch 32, lr 5e-5, val 2 orders, test 1 order per fold (so the 5-fold test mean covers 5 orders).
- **Kernels:** one per fold. Folds 0 and 1 run now (`LT1f0`, `LT1f1`); folds 2–4 run in week 2. `merge_folds.py` then gives `LT1`.
- **Projection per fold:** 3.7 h if last-position-only gives no speedup (train 280k at 36 rows/s, 2.2 h; score 580k sequences at 106/s, 1.5 h), and about 2.5 h if it gives about 1.5×.
- **GPU this week:** about 16.5 h used plus 2 × ≤ 4 h, ≈ 24.5 of about 30 h.
- **HYPOTHESIS:** if GReaT generated the rows, a GPT-2 that has already modelled the original data (R0) learns P(label | fields) through the same token structure the generator used. That includes the digit residuals the GBDTs only reach through DG4's hand-made digit features.
- **MECHANISM:** the 3-token vs 2-token balance split and first-token label z (Step 0) are visible to a token model directly.
- **PREDICT:** fold AUC 0.940–0.948 (S6E10: target-last ~0.961 vs tuned XGB 0.9615, roughly at par). Per-fold AUC is compared with DG4's AUC on the same fold.
- **GATE:** Gate 2 ADD at constant pool size, on the merged 5-fold LT1 only. Fold 0–1 AUCs are an early read, not a decision.

### 2026-11-07: LT1f0/f1 crashed (DataParallel bug); fixed and relaunched
- **What happened:** both kernels got T4 ×2 and died at the first training step with a CUDA "scatter gather index out of bounds" assert.
- **Cause:** `SeqLogProb.forward` took the 2-element label-token tensor as an argument. `DataParallel` splits every tensor argument along dim 0, so each GPU got 1 label id, and `gather(y = 1)` went out of bounds.
  - L0t had ×1, so it was never exercised.
  - R0 ran ×2 but never read the label logits.
  - text_first scoring on ×2 would have been silently fine, because it uses only the sequence log-prob.
- **Fix:** the label ids are a non-persistent module buffer, which replication copies whole. Both text modes pass the CPU smoke test.
- **Cost:** a few minutes of GPU. The kernels died at startup, so about 13 h of last week's quota went unused because the failure wasn't checked until the week had rolled over.
- **Lesson:** check the status of every GPU launch about 15 minutes after launching it. Starting up and the first step are where code-path bugs show.
- **Relaunched:** LT1f0 and LT1f1 with the same pre-registered config.
- **Submissions audit (user question):** 50 submissions, 0 run_ids submitted twice, 0 byte-identical submission files.

### 2026-11-07: Review: public rank 432/947; blends B1st/B1rm/B2rm; TE-all probe (TA1) pre-registered
- **Pool blends, first public reads:**

  | Blend | OOF | Public | vs DG4 public (0.94895) |
  |---|---|---|---|
  | B1st (nested logit stack: DG4 Z1 X2 K2 M1) | 0.949337 | **0.94915** | +0.00020 |
  | B1rm (rank mean, same 5) | 0.949155 | 0.94914 | +0.00019 |
  | B2rm (DG4 + Z1) | 0.949315 | 0.94908 | +0.00013 |

  OOF gains of about +0.0002 transfer one for one. B1st is the current Final A candidate.
- **Leaderboard:** top 0.95300; rank 100 at 0.95237; a crowd at exactly 0.95287 (a copied public stack). **We're rank 432 at 0.94915, 0.003 below rank 100.** Blending moves us +0.0002, so the gap is representation, not diversity.
- **What we missed (public notebook aphoristicartist "Digit Keys + Stack", Part 2, same CV split):**
  - Per-value out-of-fold TE on **every** column: +0.0024 over raw GBDTs (0.94875).
  - TE'd **digit keys** (`int(x)`, `int(x/10)`, cents, one-decimal) on the six decimal columns: +0.0015 more (0.95029 single LightGBM, 4 leaves).
  - A logistic-regression member carries the largest stack weight (0.30). Stack 0.95064 OOF, public 0.95096. Others stack these to 0.9521–0.9529.
  - Our residual scan judged per-value keys clean (max z 4.2 on N3c), so we TE'd only hours and age, and our digit features go to the trees as numbers, never as TE'd keys.
  - **The lesson:** a scan that says "clean" can still leave AUC on the table when the effect is spread thinly over many values. The playbook rule "a lookup shows as z ≳ 10" was too strict here.
- **TA1, pre-registered:** strict twin of DG4 with `te_cols` = all 13 non-flag numeric columns + 5 categoricals (flags are their own TE).
  - **HYPOTHESIS:** the generator gives single values their own fraud rate in more columns than hours and age.
  - **PREDICT:** OOF +0.001 to +0.002 over DG4 (the notebook's +0.0024 was measured over raw GBDTs; DG4 already holds hours, age and digits).
  - **GATE:** Gate 1 (+0.0007).
- **Next if TA1 passes:** digit keys as TE'd categoricals (needs a `fe_digit_keys` key in `base_features`), then a GLM member on the TE features.

### 2026-11-07 (pm): TA1 fails Gate 1 but passes Gate 2; B3st queued; LT1 folds 0–1 healthy, 2–3 launched
- **Slate fix:** R0, L0t (OOF 0.5) and L1 (Gate 2 fail) were first in tonight's auto-fill. They're now NOSUBMIT.
- **TA1 (per-value TE on all 18 non-flag columns):** OOF 0.949189 vs DG4 0.949164, so +0.00003. **Gate 1 FAIL** (pre-registered +0.0007; predicted +0.001–0.002).
  - Rank corr with DG4 is 0.994, yet a 50/50 DG4+TA1 rank blend gives 0.949385, above B1st (0.949337).
  - **Gate 2 vs pool DG4 Z1 X2 K2 M1: ADD +0.000174 (sd 0.000026), SWAP +0.000241 → PASS.** In the logit stack, TA1 takes the largest weight (0.41).
  - **Reading:** the TE'd columns don't make a stronger single tree model (DG4 already has hours, age and digits). They give the same model a differently-smoothed view whose errors are partly independent. The notebook's +0.0024 was over raw GBDTs, and most of it was already in DG4.
  - **What it means for the plan:** this isn't a new base, so the base stays DG4. TA1 joins the pool as a leg. The digit-key TE probe (`fe_digit_keys`) is still next, measured both ways (Gate 1 vs DG4, Gate 2 vs the pool with TA1).
- **B3st:** nested logit stack DG4 Z1 X2 K2 M1 TA1, OOF 0.949459 (+0.00012 vs B1st, paired sd 0.00008). Queued for tonight with TA1 solo (an OOF→LB pair).
- **LT1 folds 0–1 (after the fix):** trained cleanly, 1.5 h each on T4 (projected 2.5–3.7 h). Fold AUC 0.94138 / 0.94375 vs DG4 0.94770 / 0.95038 on the same folds, rank corr 0.92 / 0.93. Inside the predicted 0.940–0.948. Kernel logs downloaded empty, so the read is from the OOF files.
- **LT1 folds 2–3 launched** 16:18Z (T4, projected 1.6 h). Fold 4 follows when a GPU slot frees up, then `merge_folds.py` → LT1 → Gate 2.

### 2026-11-07 (pm): DK1 (TE'd digit keys) pre-registered
- **New key `fe_digit_keys`** (default `[]`; with it off, a smoke run's OOF is md5-identical to HEAD): for each listed column it builds `int(x)`, `int(x/10)`, cents and one-decimal as exact ×100 integer keys. They're TE'd per fold (the same encoder and smoothing as `te_cols`) and then the raw keys are dropped, so the learner sees only `te_dk_*`.
- **DK1:** strict twin of DG4 with `fe_digit_keys` = the six decimal columns (amount_usd, hours_since_last_txn, distance_from_home_km, account_balance_usd, velocity_score, merchant_risk_score). That's 24 TE columns.
  - **HYPOTHESIS:** the generator gives specific integer parts, tens and cents their own fraud rate. DG4 hands those digits to the trees as magnitudes (0–9 per position), and a tree needs many splits to isolate one value. A TE gives each value its own rate directly.
  - **MECHANISM:** the same "lookup is invisible as a magnitude" argument as `te_cols`, applied at digit-key level. In the public notebook this gave +0.0015 over TE-all.
  - **PREDICT:** OOF +0.0003 to +0.001 over DG4 (smaller than the notebook's, because DG4 already has positional digits). Rank corr with DG4 below TA1's 0.994.
  - **GATE:** Gate 1 (+0.0007 vs DG4) decides the base. Gate 2 vs pool DG4 Z1 X2 K2 M1 TA1 decides the leg. Both are reported.

### 2026-11-07 (evening): DK1 passes both gates; B4st queued; LT1 folds 2–3 in, fold 4 launched
- **DK1:** OOF **0.950482** vs DG4 0.949164, so **+0.00132**, above the predicted +0.0003–0.001. **Gate 1 PASS.**
  - **Every fold improves:** +0.00164, +0.00067, +0.00150, +0.00212, +0.00064.
  - **Rank corr:** 0.983 with DG4 and 0.986 with TA1, the most distinct of any lgb run so far.
  - **Gate 2 vs pool DG4 Z1 X2 K2 M1 TA1:** ADD +0.000439 (sd 0.000029), SWAP +0.000540 → PASS.
  - **Reading:** the per-value TE in TA1 was mostly redundant. The digit *keys* are what DG4 lacked, the int part and the cents especially, because positional digits as magnitudes can't isolate one value cheaply. TA1's stack weight falls to about 0 once DK1 is in, so DK1 covers it.
  - **Base:** DK1 is the base candidate, pending the checkpoint (adoption plus `eda_report.py` rerun). Its first public read is tonight.
- **B4st:** nested logit stack DK1 DG4 Z1 X2 K2 M1 TA1, OOF 0.950532 (+0.00005 over DK1 alone, 0.4 sd). Weights: DK1 0.78, Z1 0.23, the rest ≈ 0. The old pool members (all on the DG4 base) are now largely redundant. They'll need retraining on DK1 features to matter.
- **Tonight's queue (VM):** DK1, B4st, B3st, TA1, Z1, X2, K2.
- **LT1f2 / f3:** AUC 0.94710 / 0.94338 vs DG4 0.95410 / 0.94930 on the same folds, a steady −0.006 to −0.007 gap across four folds. **LT1f4** launched 20:56Z.

### 2026-11-08: public confirms DK1
- **Nov 7 23:15Z, 7 slots:**

  | Run | OOF | Public | vs DG4 public (0.94895) |
  |---|---|---|---|
  | **DK1** | 0.950482 | **0.95071** | **+0.00176** (OOF +0.00132) |
  | B4st (stack DK1 + old pool) | 0.950532 | 0.95064 | +0.00169 |
  | TA1 | 0.949189 | 0.94947 | +0.00052 (OOF +0.00003) |
  | B3st | 0.949459 | 0.94942 | +0.00047 |
  | Z1 / X2 / K2 | 0.94809 / 0.94777 / 0.94749 | 0.94805 / 0.94801 / 0.94806 | — |

- **DK1 is confirmed.** Public +0.00176 against OOF +0.00132. That's 2.2× the public split's paired SD (0.00079), and 3.5 residual sigmas in the refit (60 runs: slope 0.873, σ 0.00050, Spearman 0.955). This is the largest public step so far, and it is now our best public.
- **B4st < DK1 on public** (−0.00007, within noise). It agrees with OOF (+0.00005, 0.4 sd): the DG4-based pool adds nothing to DK1. **Rebuilding the pool on DK1 features is the next lever.**
- **TA1 public +0.0005 with no OOF movement** is a public-only effect. By the standing rule it's provisional, its size is halved, and it doesn't become a rule. It's moot anyway, since TA1 has ≈0 weight next to DK1.
- **Leaderboard (Nov 8, 1115 teams):** top 0.95328, rank 100 0.95275, rank 250 0.95188. **DK1 at 0.95071 is rank ~452.** The field moved up about 0.0004 overnight, so the gap to rank 100 is 0.0020.

### 2026-11-08: Checkpoint: DK1 adopted as base. Tonight's 10 slots pre-registered
- **Decision (user):** DK1 replaces DG4 as the base. Every new probe is a strict twin of DK1.
- **Gates:** Gate 1 stays +0.0007 OOF vs DK1. The Nov 8 refit suggests 0.00057, but the gate isn't lowered mid-phase. Gate 2 means ADD > 2 sd and SWAP > 0 vs pool {DK1, Z1} (the only legs B4st weighted).
- **Pre-registered runs** (one key changed vs DK1 each):

  | Run | Compute | Change | HYPOTHESIS → PREDICT |
  |---|---|---|---|
  | X3 | Kaggle T4 | learner xgb | Pool members were redundant because they shared DG4's missing view. On DK1 features they should be strong again. Predict OOF ≈ 0.9493 (X2 0.9478 + ~DK1's gain); Gate 2 ADD > 0 |
  | K3 | Kaggle T4 | learner cat | As X3. Predict ≈ 0.9490; CatBoost's ordered boosting differs most from lgb, so it has the best Gate 2 chance |
  | M2 | Kaggle T4 | learner mlp | As X3. Predict ≈ 0.948; the most different errors |
  | DK2 | Kaggle CPU | te_cols = all 18 | Does TA1's per-value view add on top of digit keys? Predict +0.0000–0.0003 (DK1 took TA1's stack weight) → likely Gate 1 fail |
  | DK3 | Kaggle CPU | te_smooth 5 | Digit keys are sparse (balance int ≈ 43k values, ~16 rows each), so smoothing 20 may over-shrink. Predict ±0.0003 |
  | DK4 | Kaggle CPU | te_smooth 80 | The other side of the bracket. Predict −0.0003–+0.0001 |
  | DK1s1 | Kaggle CPU | model_seed 5001 | Seed noise of the new base (DG4's 3-seed spread was 0.00006). Also a bag leg |
  | GL1 | oci-free | learner glm | The public notebook's GLM had the largest stack weight (0.30). With TE'd keys a linear model reads rates directly. Predict OOF 0.940–0.947; Gate 2 ADD > 0 |
  | GL2 | oci-free | GL1 + te_cols all 18 (twin GL1) | A GLM can't split raw magnitudes, so per-value TE should help it far more than lgb. Predict GL2 > GL1 by > +0.002 |
  | B5st | laptop | stack | Nested logit stack of DK1 + whatever passes Gate 2 among the above + Z1 + LT1 (merged). Predict OOF ≥ 0.9507 |
- **Rename:** G1/G2 → GL1/GL2 (tag G1 is the Phase 1 A0 GLM: OOF 0.94171, public 0.94221, so a GLM is already near GBDT level on raw features).
- **LT1 (merged 5 folds):** OOF 0.941123 (folds 0.9414 / 0.9438 / 0.9471 / 0.9434 / 0.9369, inside the predicted 0.940–0.948 except fold 4). **Gate 2 FAIL** vs {DK1, Z1}: ADD −0.00127 (sd 0.00014), SWAP −0.00208. In the logit stack its weight is −0.04, worth +0.000004. A GPT-2 reading the rows as text is about 0.009 behind DK1, and what it knows is already in DK1. **text_last is closed.** Next on the GPU track is text_first or a second TabPFN, not more LLM epochs.

### 2026-11-08 (evening): tonight's 10 collected. Rebuilt members are stronger but redundant; the stack ceiling is 0.95056
| Run | Compute | OOF | vs predict | Gate | Note |
|---|---|---|---|---|---|
| X3 xgb | T4 | 0.949103 | ≈ (0.9493) | G2 PASS (ADD 2.3 sd) | +0.0013 over X2: the DK1 view lifts every learner |
| K3 cat | T4 | 0.948878 | ≈ (0.9490) | G2 fail (1.8 sd) | |
| M2 mlp | T4 | 0.948883 | ≈ (0.948) | G2 PASS (2.8 sd) | stack weight 0.16, the only new member with real weight |
| DK2 TE all | CPU | 0.950420 | ✓ (+0.0000–0.0003) | G1 fail (−0.00006), G2 PASS | |
| DK3 smooth 5 | CPU | 0.950440 | ✓ | G1 fail | |
| DK4 smooth 80 | CPU | 0.950435 | ✓ | G1 fail | te_smooth flat around 20, **closed** |
| DK1s1 seed | CPU | 0.950472 | ✓ | calibration | seed noise ~0.00001 |
| GL1 glm | VM | 0.946847 | ✓ (0.940–0.947) | G2 fail | |
| GL2 glm + TE all | VM | 0.946887 | ✗ (pred. +0.002, got +0.00004) | G2 fail | |
| B5st stack DK1 Z1 X3 M2 | laptop | 0.950538 | ✗ (pred. ≥ 0.9507) | — | = DK1+Z1 (0.950546) |
| B6st stack, all 10 DK1-base legs | laptop | 0.950562 | — | — | control |

- **The main lesson:** on DK1 features the GBDTs and the MLP each gain about 0.0013–0.002 solo, but **none adds above the noise to DK1+Z1**. Every stack lands at 0.95054–0.95056. The DK1 view is now shared by every member, so their errors move together. Diversity has to come from a different *representation*, not a different learner on the same one. That's the same diagnosis as Nov 7, one level up.
- **The GLM prediction was wrong, and why matters.** The public notebook's GLM carried 0.30 of the weight because its *GBDTs lacked the TE'd keys*. Our GLM gets the same TE'd keys as DK1, so it holds no information DK1 lacks. GL2 > GL1 by only +0.00004: the TE'd keys already linearise the columns that matter.
- **Tonight's queue (VM, 10):** B6st, B5st, DK2, X3, M2, K3, DK1s1, DK3, DK4, GL1. That's 10 new OOF→LB pairs on the new base, plus a public read on whether the stack ceiling holds (B4st < DK1 on public last night).
- **Next representation ideas:** more key types (thousands, last digit, cents of the integer columns' products); pair keys (cents × merchant_category); TE'd keys for TabPFN (Z1 still takes 0.22 weight using only raw columns).

## Phase 5 (from 2026-11-08): representation + the target-first LM
**Why:** every learner on DK1 features lands on the same 0.95055 stack ceiling. By playbook rule 5, diversity has to come from new *inputs* or *families*. We read 8 top public notebooks (wide stack 0.95298, shallow-tree stack 0.9524, megayak's per-value + digit TE, the digit trie, the deep EDA). Text only; nothing executed.

**What the public notebooks have that we don't:**
1. **A target-first GPT-2** (the S6E10 1st-place recipe), scoring OOF 0.9500–0.9504 solo and taking **0.35 of the blend weight** in megayak's notebook. It's the only family that reads the whole row the way the generator wrote it.
   - megayak's mechanism (their §0): the generator drew the label *first*, then wrote every field given the label at temperature ≈0.7. They fit flags and auth_method at T 0.65–0.75. So every value *and every token* carries the label.
   - Our LT1 was text_last, 0.5 epoch, 225-token rows. That's not this recipe.
   - **Compact rows:** one learned token per column, and the softmax restricted to the ~1.4k tokens in use. That's ~3× faster training and ~4× faster scoring, with no AUC loss (fold 0: 0.94851 compact vs 0.94758 plain).
2. **Joint keys** where the label isn't additive (deviance scan + G-test): merchant_category × merchant_risk_score (by far the strongest), foreign × IP mismatch (the effects cancel: 25.9% observed vs 62.6% additive), category × amount.
3. **Boosting from the GLM** (`init_score` = the fold GLM's logit): their best single model (0.95104 vs 0.9504 for plain 4-leaf lgb).
4. **Value counts** next to each encoding: the GLM gains 0.95047 → 0.95083.
5. **Digit-trie keys** (length + leading digits), and GPT-2 token keys (+0.0001).
6. **2-leaf trees** (Optuna's best in the shallow-tree notebook).
7. **Public same-split OOF libraries**, for Final B only (the 0.9529 crowd is pooled public files).

**Plan:**
- **Track A (Kaggle CPU, now): five strict twins of DK1.** Each is Gate 1 (+0.0007) for the base and Gate 2 vs {DK1, Z1} for the leg.

  | Run | Change | Mechanism → PREDICT |
  |---|---|---|
  | DK5 | `te_count_feature` | Rate reliability: a rate from 3 rows should count less → +0.0001–0.0004 |
  | DK6 | `fe_digit_key_extra` lead1, lead2 | The generator writes the leading digits first, so they're label-conditioned tokens → +0.0000–0.0003 |
  | DK7 | `te_pair_cols` (3 pairs, existing binned pair-TE) | Non-additive pairs that per-field TE can't see → +0.0002–0.0008 |
  | DK8 | `num_leaves` 2 | Near-additive signal, so less capacity means less noise → −0.0002–+0.0003 |
  | GB1 | `lgb_init_glm` | The trees spend no splits re-learning the additive part → +0.0003–0.0008; the most likely Gate 2 pass |

- **Track B (Kaggle T4): a target-first compact LM** (`llm_params.compact`).
  - **Steps:** code → CPU smoke → TF0t timing on fold 0 → 5 fold kernels.
  - **Budget:** projected ~2.5 T4-h per fold (from L0t: 23 h at 225 tokens per row, ÷ ~5 for ~45-token rows, 4 orders). That's ~13 h of this week's remaining ~21 h.
  - **PREDICT:** fold AUC 0.948–0.951; Gate 2 ADD > +0.0005 (megayak: 0.35 weight).
- **Track C (laptop):** fetch and audit the public same-split OOF datasets with `public_lib.py` (fold alignment, leak and near-copy checks), for Final B.
- **Code added (default off, bit-identical):** `fe_digit_key_extra`, `lgb_init_glm`. The GLM learner is refactored into `_glm_fit`; a smoke run of GLM and DK1 is md5-identical to HEAD.

### 2026-11-08 (night): the public LM measures the lever; compact LM built; GB1 in
- **Public target-first LM on our stack** (megayak/s6e11-target-first-lm, folds = StratifiedKFold(5, shuffle, 42) = ours, 5 folds finished, Final B only):
  - OOF 0.950428 (per fold 0.9485 / 0.9507 / 0.9561 / 0.9506 / 0.9464). Rank corr with DK1 **0.962**, the lowest of any strong member.
  - **Gate 2 vs {DK1, Z1}: ADD +0.00100 (12 sd), SWAP +0.00127.** Logit stack DK1 Z1 LM: **0.951428**, LM weight 0.60. Rank 50/50 DK1+LM: 0.951516.
  - That's **+0.001 over the stack ceiling** from a single new *family*, which is the input diversity the rebuilt GBDTs lacked. It justifies building our own: Final A must be ours only.
  - **Import fix:** the file holds log-odds (−15.6 to 9.7), and the logit stack had clipped 99.7% of them to 0/1 (weight 0.009). `public_lib import` now maps any out-of-[0,1] member through a sigmoid (monotone, ranks unchanged). The broken import was removed and redone under the same run_id. `LEAK_AUC` = 0.953.
- **GB1 (GLM-offset lgb):** OOF 0.950344 (−0.00014 vs DK1). **Gate 1 FAIL** (predicted +0.0003–0.0008); **Gate 2 PASS** (ADD +0.000377, 6.7 sd; SWAP +0.00045).
- **Compact LM built** (`llm_params.compact`, default off):
  - **Format:** each column is one new learned token (initialised to the mean of its name's GPT-2 embeddings), followed by the value's GPT-2 tokens as written. The label prefix is `[label-col, " 0"/" 1"]`.
  - **Loss:** only on value tokens and EOS. Column tokens are inputs only (megayak: their order is our shuffle).
  - **Softmax:** restricted to the tokens that can ever be targets, via tied-embedding rows and a remap buffer (DataParallel-safe).
  - **CPU smoke:** rows are 68 tokens vs 225 plain. 1,373 target tokens on full data, which matches megayak's "1,372 used tokens plus END" exactly. Train, score and replica paths run, loss falls, and replica weights save.
- **GPU now (pre-registered):**
  - **TF0t:** timing on fold 0 (300 steps, 2,048 rows × 10 orders), ~0.3 h. It prices one fold at 8 epochs, 10 val orders and 4 test orders, as the public recipe uses.
  - **TFR:** compact replica on the 20k original rows, 30 epochs (megayak: 60), label at a random position, loss on all value tokens. Saves every 5 epochs. Projected ≤ 1.5 h.
  - Then **TF1 f0–f4** start from TFR. Epochs per fold are set from TF0t so that 5 folds fit in this week's plus next week's quota.
  - **PREDICT:** fold AUC 0.948–0.951. Gate 2 vs {DK1, Z1}: ADD > +0.0005.
- **Track A so far** (all strict twins of DK1; Gate 2 vs {DK1, Z1}):

  | Run | OOF | Δ vs DK1 | Gate 1 | Gate 2 ADD (sd) | vs PREDICT |
  |---|---|---|---|---|---|
  | GB1 GLM-offset | 0.950344 | −0.00014 | fail | +0.000377 (6.7) PASS | ✗ (pred. +0.0003–0.0008) |
  | DK5 key counts | 0.950201 | −0.00028 | fail | +0.000255 (5.2) PASS | ✗ (pred. +0.0001–0.0004) |
  | DK6 lead keys | 0.950548 | +0.00007 | fail | +0.000334 (7.6) PASS | ✓ (+0.0000–0.0003) |
  | DK7 pair keys | 0.950483 | +0.000001 | fail | +0.000312 (6.8) PASS | ✗ (pred. +0.0002–0.0008) |

  - **None moves the base.** All four pass Gate 2: each is a slightly different view of the same keys. Their combined value is a stacking question, measured against the LM below.
  - **The public ideas that worked inside a GLM-centred stack** (GLM-offset, counts, pairs) **don't transfer to a 3-leaf lgb that already has the keys.** Our base already holds the additive part.
- **TF0t / TF0t2 timing (T4 ×2):**
  - **Batch 32:** 139 rows/s train, 977 seq/s score, peak 3.0 GB.
  - **Batch 128:** 305 rows/s train, 1,106 seq/s score, peak 5.8 GB.
  - So the public recipe's 8 epochs would cost ~10.5 h per fold. We use **3 epochs**.
- **TF1, pre-registered:** 5 fold kernels (`TF1f0`–`f4`), compact text_first from **TFR** (`init_from: s6e11-tfr`), 3 epochs, batch 128, lr 1e-4 (√4 scaling of 5e-5), 10 val orders and 4 test orders.
  - **Projected:** ~2.8 h per fold, 14 h in total. **GPU this week:** ~11 h used plus 14 h ≈ 25 of ~30 h.
  - **PREDICT:** fold AUC 0.946–0.950 (3 epochs vs the public 8 epochs and 0.9504). Merged-LT Gate 2 ADD vs {DK1, Z1} > +0.0005.
  - **GATE:** Gate 2 on the merged 5 folds. Folds 0–1 are an early read only.
- **DK8 (2 leaves):** OOF 0.950164 (−0.00032), Gate 1 fail, Gate 2 PASS (ADD +0.000224).
- **The ours-only ceiling moves for the first time.** Rank mean DK1 DK6 GB1 DK7 DK2 Z1 (**B7rm**) = **0.950766**, against the 0.950546 ceiling (+0.00022). Its stack twin B7st = 0.950714 (GB1 0.42, Z1 0.16, DK7 0.16, DK6 0.15). Single Phase 5 views don't pass Gate 1, but together they add. Final A candidate.
- **Final B (public LM):** FB3rm (DK1 + LM 50/50 rank) 0.951516 · FB1st (B7st legs + LM stack) 0.951471 · FB2st (DK1 Z1 LM) 0.951428.
- **Nov 9 23:15Z queue (VM, behind tonight's 10):** B7rm, B7st, FB3rm, FB1st, FB2st, DK6, GB1, DK7, DK5, DK8.

### 2026-11-09: Nov 8's 10 scored; TFR done; TF1 f0, f1 launched
- **Public (Nov 8 scheduler, 10 of 10 sent):** M2 **0.95087** · DK2 0.95085 · B5st 0.95080 · B6st 0.95077 · DK1s1 0.95067 · DK3 0.95060 · DK4 0.95055 · K3 0.94999 · X3 0.94984 · GL1 0.94651 (DK1 0.95071). OOF→LB refit: slope 0.880, σ 0.00053 (gate 0.00061 OOF).
- **Read each one against its own public noise.** The SD of dAUC vs DK1 on a public-sized (60k) subset of OOF rows grows as rank correlation drops: DK2 (corr 0.999) 0.00017, X3 (0.983) 0.00056, K3 (0.966) 0.00065, M2 (0.967) 0.00073, GL1 (0.939) 0.00091. Residual vs its own OOF gap: **M2 +2.4 SD**, K3 +1.4, DK2 +1.2, X3 +0.9, GL1 −0.6.
- **M2 (MLP) is our best public score but a public-only effect.** It is 0.0016 below DK1 on 600k OOF rows and +0.00016 above on 60k public rows. One 2.4 SD draw among ten looks is what chance gives; the MLP's tilt and the TE-all tilt (TA1, DK2) share a sign, which is worth noting but not acting on. **Rule kept:** M2 stays at its OOF stack weight (0.16 in B5st); no public up-weighting. B5st/B6st land where OOF said (+0.00006–9).
- **Seed and smoothing behave:** DK1s1 −0.00004 (seed noise), DK3/DK4 −0.0001/−0.0002 (te_smooth stays closed).
- **TFR (compact replica) done:** 37,500 steps = 30 ep in 2.15 h on T4 (78 rows/s, batch smaller than TF1's). Loss 1.83 at 10 ep → 1.79 at 30, flattening. Weights saved to the kernel's `replica/`. The local poller was reaped for laptop memory just after COMPLETE; collected with `--adopt`.
- **TF1f0, TF1f1 launched** (`--launch-only`, so no laptop poller; collect with `--adopt`). Code dataset re-pushed at 7598ecf (src unchanged since 9288eeb).

### 2026-11-10: Nov 9's 10 scored; TF1 folds 0–1 in; Nov 10 slate pre-registered
- **Public (Nov 9, 10 of 10):** FB1st **0.95186** · FB3rm 0.95179 · FB2st 0.95178 · B7st **0.95092** · B7rm 0.95088 · DK5 0.95084 · DK7 0.95073 · GB1 0.95070 · DK6 0.95069 · DK8 0.95025 (DK1 0.95071).
- **Every blend landed where OOF said.** B7st +0.00021 on public vs +0.00023 OOF; the FB blends +0.00107–0.00115 vs +0.00095–0.00103. The public LM's gain is real on the leaderboard, and B7st is the best ours-only public. Refit: slope 0.884, σ 0.00051. DK5 (+0.00038 residual; OOF −0.00028, public +0.00013) joins TA1/DK2 as a public-only TE-family tilt; not acted on.
- **TF1 folds 0–1:** 0.947032 and 0.949558, inside the pre-registered 0.946–0.950. Per fold that's ~0.0013 below the public LM (8 epochs vs our 3) and ~0.0022 below DK1. 3.1–3.3 h each, 286 rows/s. Loss 1.66 after epoch 1, 1.63 at epoch 3. Fold kernels don't save weights.
- **Early blend read, folds 0–1 only (not the gate):** rank corr TF1~public LM 0.97, TF1~DK1 0.95. DK1+TF1 rank mean at weight 0.3 = 0.95066, +0.00046 over DK1 alone; DK1+public LM 0.95100 (+0.0008). **Our LM delivers about 55% of the public LM's gain.**
- **GPU:** TF1 f2, f3 launched 01:30Z; f4 goes when one finishes. Week (from Nov 7) ≈ 11 h + TFR 2.2 + TF1 16 h ≈ 29 of 30 h, so the quota is fully used. If f4 hits the cap, it runs at the reset.
- **DK9 pre-registered and launched (Kaggle CPU):** DK7 + DK6's lead keys (strict twin vs DK7). PREDICT OOF 0.95050–0.95060. GATE Gate 2 vs {DK1, Z1}.
- **Nov 10 slate, pre-registered** (built once TF1 merges, ~09Z):
  1. **B8rm**: B7rm legs + TF1, rank mean (ours only; Final A candidate). PREDICT OOF +0.0002–0.0004 over B7rm.
  2. **B8st**: the same legs, nested stack.
  3. **B8wr**: DK1 0.7 / TF1 0.3 weighted rank (the simplest ours-only shape).
  4. **TF1**: solo, the first LB read of our own LM (OOF ~0.948).
  5. **FB4st**: FB1st legs + TF1. Does our LM add anything once the public LM is in?
  6. **FB5rm**: DK1 + public LM + TF1, rank mean.
  7. **DK9**: solo.
  8. **B9rm**: B8 legs + DK9 (if DK9 passes Gate 2; else B8 legs + M2).
  9. **FB6st**: FB4 legs + DK9 + M2.
  10. **B8stM**: B8st legs + M2 at its OOF weight.
  - **Fallback** if TF1 isn't merged by 22:00Z: the TF1-free rows (DK9, B9rm without TF1, FB6st without TF1) plus DK1 seed twins.

### 2026-11-10 (b): plan of record replaced; TF1 f2/f3 + DK9 in; public pool audited; the GLM gap; GB ladder pre-registered
- **Plan of record from today:** `~/.claude/plans/review-the-current-modeling-delightful-robin.md` (review + calendar to Nov 30, approved Nov 10). Checkpoints CP5 Nov 13, CP6 Nov 20, CP7 Nov 27. §7's calendar is superseded by it.
- **TF1 folds 2–3:** 0.953529 and 0.947915 (f0 0.947032, f1 0.949558). f4 launched ~12:00Z (run_id 0b3ccb04), due ~15:20Z. Four-fold early read (not the gate): TF1 gets ~36% of the public LM's blend gain and adds nothing once the public LM is in.
- **DK9 (DK7 + lead keys):** OOF **0.950589** (+0.00011 vs DK7; PREDICT 0.95050–0.95060 ✓). Gate 1 fail. Gate 2 vs the pre-registered {DK1, Z1}: ADD +0.000362, SWAP +0.000350 → PASS, so B9rm takes DK9.
- **Gate 2 re-based (plan finding 2).** Against the B7rm legs (DK1 DK6 GB1 DK7 DK2 Z1) DK9 adds +0.000014, and M2, DK5 and DK8 fail too. {DK1, Z1} passed everything; from now on **Gate 2's pool is the current Final A legs** (+ TF1 once merged).
- **Public pool audited (Final B track).** `public_lib.py` now reads five more layouts (`<n>_oof.npy`, CSV pairs, `.npz`, bare `oof.npy`, JSON name manifests) and checks ids. Eleven datasets, 212 members: **164 kept**, 44 near-copies (rank corr > 0.999), 2 without a test file, 2 stacks of other members. No fold or leak flag. Strongest kept member: goodpjw's `gb_bag5` (GLM-boosted LightGBM) **0.951506**.
  - Greedy rank mean, public only: `gb_bag5` 0.951506 → + megayak LM 0.951846 → + sadamtorres `v6_gb_lgb` 0.952033 → + masayakawamata GPT-2 0.952041 → + `gb_s1` 0.952097 → + `v4_lgb_tuned` 0.952104. With our 7 legs offered, **none of ours is picked**.
  - Nested logit stacks (C=1): FB1st reference 0.951471 · public ≥0.950 (50 members) 0.952210 · ≥0.949 (62) 0.952236 · ≥0.947 (114) 0.952290 · all 164 + our 7 = 0.952299 (≥0.949 + ours 0.952216 vs 0.952236 without). **Ours adds nothing to the public pool**, as in S6E10. Two LMs carry ~0.6 of the weight, the GLM-boosted trees most of the rest.
- **This revises the plan's finding 1 ("the GBDT/feature side is at the wall").** A public *single CPU model* is at 0.9515: +0.0010 over DK1 and +0.0007 over our whole ours-only blend. megayak's notebook (v14, read as text) builds the same family: GLM 0.95047 (0.95083 with value counts) → 4-leaf LightGBM boosted from it 0.95137.
  - **Our versions of the same two models are far behind:** GL2 (GLM + TE on all 18 columns + digit keys) 0.946887, GB1 (lgb from that GLM's logit) 0.950344. The GLM gap is 0.0036.
  - **Suspected cause: scale.** megayak's GLM takes `logit(encoding)`; ours takes the rate itself. If each field is written given the label, the row's log-odds are the prior's plus a *sum over fields of log-likelihood ratios*, and each term is logit(rate of that value) − logit(prior). So a logistic regression on logit-rates is the exactly right model with coefficients near 1, while on the probability scale it has to approximate a log with a line. Trees don't care about monotone transforms (which is why DK1 is fine), but a tree boosted from a mis-scaled GLM has to spend splits undoing it. **GL2's write-up on Nov 8 ("the GLM holds no information DK1 lacks") explained a null with a story that was never tested**; this is the test.
  - Other differences (megayak's own measurements): train+test **value counts** per key (GLM +0.00036, booster +0.00026; our DK5 counted *inside the fold*, where a training row's count comes from 16/25 of the rows and a validation row's from 4/5, and lost 0.00028); joint keys in the GLM; 4 leaves, lr 0.02, colsample 0.5, min_child_samples 100, patience 300; test predictions from a refit on all rows.
- **Code (default off; 5% smoke md5 identical, 18 tests pass):** `glm_logit_te` (TE columns enter the GLM as logits; also the `lgb_init_glm` GLM), `fe_key_freq` (log1p train+test count of every TE key). 20% smoke, direction only: GLM 0.94378 → 0.94552 with logits.
- **GB ladder, pre-registered (Kaggle CPU; every rung a strict twin of the one before, launched together):**

  | Run | Twin | One change | PREDICT (OOF) |
  |---|---|---|---|
  | GL3 | GL2 | `glm_logit_te` | 0.9490–0.9505 (≥ +0.002 confirms the scale mechanism) |
  | GL4 | GL3 | `fe_key_freq` | +0.0001–0.0004 |
  | GB2 | GB1 | `glm_logit_te` | 0.9505–0.9510 |
  | GB3 | GB2 | `te_cols` all 18 | +0.0000–0.0004 |
  | GB4 | GB3 | `fe_key_freq` | +0.0001–0.0003 |
  | GB5 | GB4 | `early_stopping_rounds` 300 | ±0.0001 |
  | GB6 | GB5 | megayak's `lgb_params` (4 leaves, lr 0.02, colsample 0.5, min_child 100, λ 1, 20k cap) | +0.0000–0.0003 |

  - **Endpoint PREDICT:** 0.9508–0.9513 (megayak's 0.95137 also has joint, token and lead keys).
  - **GATE:** Gate 1 = +0.0007 over DK1 (≥ 0.951182) to become the new base; Gate 2 against the re-based pool (B7rm legs) for a leg. If the ladder passes Gate 1, wave 2 adds lead keys and pair keys (DK9's two keys) on the endpoint.
  - **Final A status:** ours-only. It is our own code on our own features; the idea comes from public notebooks, as digit keys and target-first did.
- **Slate amendment (before any ladder result):** if a ladder run clears Gate 1 by 22:00Z, its solo and **B10rm** (B8rm with GB1 swapped for it) replace rows 3 (B8wr) and 10 (B8stM).

### 2026-11-10 (c): the scale hypothesis confirmed (GLM +0.0033); ladder at 0.95075; Final B v1 and GL5–GL7 pre-registered; slate amended
- **GB ladder, results against the pre-registered predictions** (Kaggle CPU; GB5 still running):

  | Run | One change | OOF | Δ vs twin | PREDICT | Gate 2 vs B7rm legs (ADD / SWAP) |
  |---|---|---|---|---|---|
  | GL3 | TE rates enter the GLM as logits | **0.950215** | **+0.003328** vs GL2 | 0.9490–0.9505 ✓ | +0.000062 (3.1 sd) / +0.000075 PASS |
  | GL4 | + train+test key counts | **0.950424** | +0.000209 | +0.0001–0.0004 ✓ | +0.000104 (5.0 sd) / +0.000125 PASS |
  | GB2 | GB1 with the logit-scale GLM | **0.950720** | +0.000376 vs GB1 | 0.9505–0.9510 ✓ | +0.000074 (4.9 sd) / +0.000092 PASS |
  | GB3 | + TE on all 18 columns | 0.950647 | −0.000073 | +0.0000–0.0004 ✗ (0.5 seed-SD low) | not run |
  | GB4 | + key counts | 0.950700 | +0.000053 | +0.0001–0.0003 ✗ (just under) | +0.000117 (6.2 sd) / +0.000142 PASS |
  | GB6 | + patience 300 + megayak tree params | **0.950745** | (GB5 pending) | endpoint 0.9508–0.9513 ✗ (0.00006 under) | +0.000114 (6.0 sd) / +0.000139 PASS |

- **What it means.**
  - **The scale mechanism is confirmed, at 25 seed-SD.** One line (rates → logits) takes a logistic regression from 0.9469 to 0.9502; with key counts it is at 0.950424, **0.00006 below DK1**, in 6 minutes of CPU. The Nov 8 reading of GL2's null ("the GLM holds no information DK1 lacks") was wrong: the information was there, on a scale a linear model can't use. Lesson for FINDINGS: a null needs its own mechanism check before it closes an axis.
  - **The data really is close to additive in the logit.** Trees on top of the GLM add only +0.0003 (GL4 0.950424 → GB6 0.950745), and stop after 22–585 rounds at lr 0.05 once the GLM holds all 18 columns and the counts.
  - **Gate 1 is not passed** (needs 0.951182): GB6 is +0.00026 over DK1, the best single model so far, not a new base. megayak's 0.95137 is still 0.0006 above. Reading its notebook cell by cell, what it has that GB6 lacks is **key coverage, each worth ~0.0001 by its own measurements**: GPT-2 token keys (first / second / last token, token count), a one-decimal key, 8 joint keys in the GLM, token rates pooled across fields, and it starts its boosters from the GLM *without* counts (its note: from the counts GLM the booster loses 0.00007, which is our GB3 → GB4 flat step).
  - **The re-based Gate 2 discriminates again:** DK9 +0.000014 fail, GL2 −0.000032 fail, the four new rungs pass at 3–6 sd. Ours-only rank means, before TF1: B7rm 0.950766 → DK1 DK6 GB2 DK7 DK2 Z1 GL4 GB4 **0.950943**.
- **GL5–GL7 pre-registered (GLM key coverage; ~6 min each, strict twins):** the GLM is now the fast instrument for keys, since it can't find them itself and a run costs 6 minutes instead of 25.

  | Run | Twin | One change | PREDICT (OOF) |
  |---|---|---|---|
  | GL5 | GL4 | `fe_digit_key_extra` lead1, lead2 | +0.0000–0.0003 over 0.950424 |
  | GL6 | GL5 | `te_pair_cols`: category × risk, foreign × IP, category × amount (DK7's three) | +0.0001–0.0004 |
  | GL7 | GL6 | `glm_params` C 0.1 | ±0.0001 (null expected: 560k rows) |

  - **GATE:** Gate 2 vs the re-based pool; the best GL rung becomes the GLM under a GB rung (GB7 = GB6 + lead keys, GB8 = GB7 + pair keys, already in the ladder) only if it gains ≥ +0.0002 over GL4. Token keys and the one-decimal key need code, so they wait for CP5.
- **Final B: megayak's LM test file is not on its OOF scale.** Of the 62 imported public members (≥ 0.949 OOF, `public_lib.py import --min-auc 0.949`; 61 new) plus 8 of ours, exactly one differs between OOF and test: `megayak_lm` test is a **rank** (median 0.500, uniform), its OOF a probability (median 0.0015). A stack on logit(p) fits its weight on one scale and applies it on another.
  - Simulated on OOF rows (the member pushed through the test file's quantile function, weights from the true scale): FB1st's legs +0.00002 (so Nov 9's FB1st was unharmed, by luck of its weights), the 62-member stack **−0.00015**.
  - **Fix: `blend.py stack --rank-logit`** feeds every leg as logit(rank within OOF) / logit(rank within test), so only a leg's order has to mean the same on both sides. Same OOF (62 public: 0.952252 logit(p) vs 0.952282 rank→logit). The default path is unchanged (FB1st reproduces: 0.951471, same weights). **Every stack with a public member uses it from now on.**
- **Final B stack v1, pre-registered:** **FB7sr** = nested L2 logit stack on rank→logit of the 62 public members, C 0.01, newton-cholesky to convergence (goodpjw's recipe). Scratch probe: OOF 0.95228–0.95229 for C 0.01–1 (rank mean of all 62: 0.951261; of the top 6: 0.951492). PREDICT public 0.9521–0.9531 (FB1st 0.95186 + 0.88 × 0.0008, ± σ 0.0005). GATE: OOF > FB1st 0.951471 by 2 paired sd.
  - **Our legs on top: nothing** (+B7rm legs −0.00003, +GL3 −0.00000, +all 8 −0.00004). As in S6E10, Final B is the public pool; ours matters for Final A.
- **Nov 10 slate, amended before any score (reasons in brackets):**
  1. B8rm · 2. B8st · 4. TF1 solo · 6. FB5rm: as pre-registered.
  3. **FB7sr** replaces B8wr [Final B v1 is worth a day; a hand-weighted two-leg blend is not].
  5. **FB4sr**: FB1st legs + TF1, built with `--rank-logit` [the scale finding].
  7. **GB6** solo replaces DK9 solo [best single model; first LB read of the logit-GLM boost. DK9 fails the re-based Gate 2].
  8. **B10rm** replaces B9rm: B7rm legs + TF1 + GL4 + GB6 (the best GLM and the best boost of the ladder, both Gate 2 PASS) [membership by rule, not by OOF search].
  9. **FB8sr** replaces FB6st: FB7sr's 62 + B10rm's legs, rank→logit stack [does ours add on the LB what it doesn't add in OOF?].
  10. **FB9cl** replaces B8stM: nested Caruana climb (`blend.py climb`) on the 62 public members [a second Final B shape: integer-weight rank mean vs the stack].
  - **Fallback** if TF1 isn't merged by 22:00Z: rows 3, 7, 10 as above; rows 8 and 9 without TF1; GL4, GB2, GB4 solo; DK9 solo; B7rm legs + GL4 + GB6.

### 2026-11-11: Nov 10's ten scored; TF1 merged; ladder closed at 0.95078; Nov 11 slate banked; TF2 pre-registered
- **Nov 10 submissions (public vs the OOF line fitted without them; slope 0.884, σ 0.0005):**

  | Run | OOF | Public | Residual |
  |---|---|---|---|
  | FB7sr (62 public, rank→logit stack) | 0.952283 | **0.95273** | +0.00052 (+1.0 σ) |
  | FB9cl (Caruana climb, same 62) | 0.952019 | 0.95227 | +0.00030 (+0.6 σ) |
  | DK9 | 0.950589 | 0.95062 | −0.00009 |
  | GB6 / GB2 / GB4 | 0.950745 / 0.950720 / 0.950700 | 0.95047 / 0.95037 / 0.95023 | −0.00038 / −0.00046 / −0.00058 |
  | GL4 | 0.950424 | 0.94984 | −0.00073 (−1.5 σ) |
  | GL2 / M1 / O1 | 0.946887 / 0.946825 / 0.946179 | 0.94676 / 0.94786 / 0.94688 | −0.00068 / +0.00048 / +0.00007 |

  - **Final B v1 works on the leaderboard**: FB7sr 0.95273 is +0.00087 over FB1st, as OOF predicted (+0.00081), and about rank 105 (rank 100 is 0.95275). The rank→logit stack beats the Caruana climb by 0.00046 public, as it did in OOF.
  - **The logit-GLM family reads low on public**: GL4, GB2, GB4, GB6 all land 0.0004–0.0007 under the line (−0.8 to −1.5 σ). They share one GLM, so this is one draw seen four times, not four independent ones. **Public-only, no OOF mechanism: provisional.** Rule applied: trust the sign, halve the size, change nothing. They keep their B10rm seats because the Gate 2 evidence is OOF-side.
- **TF1 merged: OOF 0.948293** (folds 0.947032 0.949558 0.953529 0.947915 0.943842). Gate 2:
  - vs {DK1, Z1}: ADD +0.000197 (2.4 sd) / SWAP +0.000384. **Misses the pre-registered ADD > +0.0005.**
  - vs the B7rm legs: ADD +0.000149 (4.3 sd) / SWAP +0.000153 PASS.
  - **Our LM adds nothing once the public LM is in**: FB4sr (FB1st legs + TF1, rank→logit) 0.951477 vs FB1st 0.951471.
  - It does lift ours-only: B8rm 0.950915 (+0.00015 over B7rm), **B10rm 0.951032** (+0.00027; + GL4 + GB6), B8st 0.950864, FB5rm 0.951224.
- **Ladder closed.** GB5 (patience 300) 0.950776, GL5 (lead keys) 0.950473 (+0.00005), GL6 (+3 pair keys) 0.950571 (+0.00010 over GL5, +0.00015 over GL4). All pass Gate 2 vs the B7rm legs (GB5 +0.000123, GL5 +0.000118, GL6 +0.000137; 5.6–6.8 sd). **GL6 is under the +0.0002 needed, so GB7/GB8 are not run.** GB6's tree parameters are a null (−0.00003 vs GB5). With TF1 in the pool: GL4 +0.000071, GB6 +0.000085, GB5 +0.000093 ADD (all pass). Best single model: GB5. GL7 (C 0.1) is running; null expected.
- **Not built: FB8sr** (62 public + ours). The laptop ran out of memory on the batch; FB4sr already shows our legs add nothing to a public-LM stack, so it goes to a Kaggle CPU kernel only if a slot is free.
- **Nov 11 slate (banked, 23:15Z cron):** TF1 · B8rm · B8st · B10rm · FB4sr · FB5rm · GB5 · GL6 · GL5 · (auto-fill).
- **TF2 pre-registered (launch only after CP5 approval; code in `e57cf33`, default off):** strict twins of TF1f0 (0.947032; public LM 0.94851), fold 0, T4.
  - **TF2a:** `pos_oversample` 3, 3 epochs, `save_weights` (~3.4 h). PREDICT ≥ 0.9480.
  - **TF2b:** 6 epochs, `save_weights` (~4.9 h). PREDICT 0.9478–0.9485.
  - **Rule:** TF2a wins if within 0.0003 of TF2b (cheaper); the winner runs folds 1–4. Neither beats TF1f0 by +0.0005 → stop and re-plan.
  - **Reassessment for CP5:** TF1 adds +0.00015 to Final A and 0 to Final B. Closing the whole gap to the public LM is worth at most ~+0.0004 on Final A. The alternative GPU use is Z2 (TabPFN on the TE'd key columns); the user decides at CP5.

### 2026-11-11 (b): GPU week Nov 14 = Z2 first (user decision); TF2 next week
The user chose Z2 for the Nov 14 week and TF2 for the one after. TF2's code and arms (README 2026-11-11) stay as registered.

- **Z2 = TabPFN-3.5 on raw + target-encoded digit keys.** Z1 reads 24 raw columns as magnitudes, the representation the ladder showed is the wrong one for this data: the signal is in per-value rates (the GLM gained +0.0033 once rates were on the right scale; the digit keys gained +0.0013 for trees). TabPFN has no way to learn a rate table over 560k rows' worth of exact decimals inside its context, so we hand it the rates.
- **Z2f0, pre-registered.** `learner: tabpfn`, Z1's config plus `fe_digit_keys` for the six decimal columns (24 TE'd key columns, per-fold with the inner-fold encoder, raw keys dropped), `only_folds: [0]`. 48 features against Z1's 24; no positional digit columns, no hours/age TE, no seed bag, so it is a single-key probe against Z1's fold 0 (the only_folds restriction does not change the model).
  - **Twin reading:** Z1 fold 0 = **0.946105** (DK1 fold 0 = 0.94935; public LM 0.94851).
  - **HYPOTHESIS:** TabPFN with rates in its columns closes most of its 0.0032 fold-0 gap to DK1.
  - **MECHANISM:** same as the GLM and the trees: a key's fraud rate is a one-column summary of what 560k rows say about that exact value; in-context learning cannot reconstruct it from the raw magnitude.
  - **PREDICT fold 0:** 0.9480–0.9500 (+0.002–0.004 over Z1). A null (< +0.0005) means TabPFN already recovers the keys itself and Z2 is closed.
  - **COST:** Z1 took 7.5 h for 5 folds (1.5 h/fold) at 24 columns; at 48 columns I project 2.3–3.3 h/fold, **3.3 h used as the budget** (`--projected-hours 3.3`). Folds 1–4 are ~9–13 h more, so ≤ 17 h total of the 30 h week, leaving room for the extra arm below.
  - **GATE:** fold-0 AUC ≥ 0.9475 (Z1 + 0.0014) to run folds 1–4. Final Gate 2 on the merged 5 folds against the pool with TF1 and the ladder legs (B10rm legs): ADD > 2 sd and SWAP > 0.
  - **Next arms (only if the gate passes; one change each, fold 0):** Z2b adds `te_cols` hours/age (DK1's other lever); Z2c adds GLM-style logit rates for all 18 columns (`te_cols` all 18). Budgeted after folds 1–4 of the winner.
- Launch on Nov 14 after the quota reset; `push_code.py` is current (`4587b94`, which includes the TF2 code; the tabpfn path is unchanged).

### 2026-11-12: Nov 11's ten scored; Nov 12 slate
- **Nov 11 submissions (line refit over 100 runs: slope 0.879, σ 0.000505):**

| Run | OOF | Public | vs line |
|---|---|---|---|
| TF1 | 0.948293 | 0.94785 | on the line |
| B8rm | 0.950915 | 0.95090 | -0.00015 |
| B8st | 0.950864 | 0.95083 | -0.00003 |
| B10rm | 0.951032 | 0.95090 | -0.00013 |
| FB4sr | 0.951477 | 0.95185 | +0.00037 offset |
| FB5rm | 0.951224 | 0.95118 | -0.00004 |
| GB5 | 0.950776 | 0.95048 | -0.00030 |
| GL5 | 0.950473 | 0.94969 | -0.00078 |
| GL6 | 0.950571 | 0.94963 | -0.00094 |
| T2 | | 0.94699 | auto-fill |

- **Final A on public:** B8rm and B10rm tie at 0.95090 (B7rm 0.95088). OOF said +0.00015 and +0.00027; public sees +0.00002. That is inside σ 0.0005, so nothing is overturned, but TF1 and the GLM legs are not buying anything visible.
- **The logit-GLM family now has 7 solo reads, all below the line** (-0.00028 to -0.00094; GL5 and GL6, the ones with the most key columns, are lowest). Each read is noisy but the family's offset is consistently ~0.0007 under the line mean, which sampling noise alone makes unlikely. The legs share one GLM, so it is one effect seen many times. No OOF mechanism yet: still provisional, sign trusted, size halved, memberships unchanged. GB3, GL7 and GL3 are banked for tonight to add three more family reads.
- **Tomorrow's open question (not a probe):** is the shortfall a feature of the model or of the split? A laptop check compares the GLM's test-prediction distribution against its OOF distribution relative to DK1's (analysis only).

### 2026-11-13: Nov 12 scored (6 of 10 slots); Nov 13 slate pre-registered
- **Nov 12:** the cron found only 6 banked runs and left **4 slots unused** (nothing else was banked). GB3 0.95047, GL7 0.94968, GL3 0.94956 (the three GLM-family reads are again below the line: GL7 -0.00091, GL3 -0.00066), plus the old T1/L7s1/L7s2 singles.
- **Public pool refresh.** Six public datasets updated Nov 11–12, including two new target-first LM seeds (`goodpjw2008/s6e11-target-first-gpt2-seed-2026`, `goodpjw2008/s6e11-compact-lm-seed7`), `alexchilton/s6e11-oof-predictions` (refreshed), `dariushafshar/s6e11-golem-oof-library`, `amanatar/s6e11-sovereign-oof-test-and-orthogonal-vault` and `daoviet/s6e11-gp-dvae-orthogonal-apex`. They go through `public_lib.py audit` with the Nov 10 rules (LEAK, META, near-copies, fold-file check) and `import --min-auc 0.949`. Final B only.
- **Nov 13 slate (pre-registered; queue order = priority):**
  1. **FB10sr**: FB7sr recipe (nested L2 stack on rank->logit, C 0.01) on the refreshed audited pool. Twin FB7sr (one change: pool). HYPOTHESIS new members, especially LM seeds, add diversity. PREDICT OOF 0.95245–0.95290 (+0.0002–0.0006). GATE OOF > FB7sr by 2 paired sd to become Final B v2.
  2. **FB12sr**: FB7sr's 62 + only the new LM-seed members. Twin FB7sr. Isolates the LM seed lever. PREDICT +0.0001–0.0004.
  3. **FB11cl**: nested Caruana climb on the refreshed pool. Twin FB9cl. PREDICT below FB10sr.
  4. **FB13sr**: refreshed pool + B10rm legs. Twin FB10sr. PREDICT null (FB4sr showed ours add nothing once the public LM is in). A Kaggle CPU kernel if the laptop runs out of memory.
  5–7. **GB5s2 / GB5s3 / GB5s4**: GB5 at model_seed 2001 / 3001 / 4001 (GB5's in-fold bag already covers 42/142/242; no overlap). Strict twins of GB5. HYPOTHESIS null: OOF within ±0.0003 of 0.950776. The three solo public reads measure public seed noise on a fixed model directly.
  8. **B11rm**: B10rm legs with GB5 → its 4-run rank bag (GB5, s2–s4). Twin B10rm. Small expected gain (GB5 is already a 3-seed bag), Final A candidate.
  9. **B12rm**: B11rm − GL4. A public read of the GLM shortfall in blend context. It sits under public resolution (paired sd 0.0008), so it is a read, not a decision.
  10. **FB14sr**: FB10sr − the public GLM-family members. The same read on the Final B side.
- **Fallback:** if the audit admits no new members, FB10–FB14 collapse and the slots go to GB5s5/GB5s6 and DK1 seed twins.
- **Results (all 10 built and banked; queue = slate order; dry run sends 10, 0 unfilled):**
  - **Audit:** 176 of 228 kept. Admitted at >= 0.949: only the two LM seeds, `P_goodpjw200_gpt2_s2026` (0.950140; **its test file is from the fold-0 model only**) and `P_goodpjw200_lm7` (0.949448). `public_lib.py` learned their `<n>_oof_5fold.npy` layout.
  - **The amanatar "members" are blends:** OOF 0.9512–0.9526, above FB7sr itself. The README calls them a 12-stream logistic meta-stack, an LLM log-odds fusion and a hand-weighted de-dilution tuned on the full OOF. The weights are not nested, so the OOF is optimistic, and the inputs are already pool members. Added to `META_NAMES` by name (the name regex missed them).
  - **FB10sr 0.952296** (+0.000013 vs FB7sr): **null.** The new GPT-2 seed takes weight from masaya's (rank correlation 0.989); the stack already had the LM signal. FB7sr stays Final B.
  - FB12sr 0.952262 (+4 weaker diverse members: -0.000034). FB11cl 0.952001 (null vs FB9cl). FB13sr 0.952291 (ours add nothing, as predicted). **FB14sr 0.952185** (-0.000111 without the 11 pure GLMs; the stack uses them as negative-weight contrasts).
  - **GB5 seed twins:** s2 0.950752, s3 0.950753, s4 0.950739 (all within 0.00004 of GB5). **GB5bag (12 seeds) = 0.950776, identical to GB5**: GB5's in-fold 3-seed bag had already taken the seed variance out.
  - **Correction:** B10rm has no GB5 leg, so B11rm *adds* GB5bag as one leg (no replacement). **B11rm 0.951060**, the best ours-only OOF (Gate 2 ADD +0.000028, 2.8 sd). B12rm (-GL4) 0.951049.
  - **What tonight's public reads can say:** the three GB5 seed reads measure public seed noise directly. FB14sr vs FB10sr and B12rm vs B11rm are GLM-shortfall reads, below public resolution.

### 2026-11-14: Nov 13's ten scored
| Run | OOF | Public | Read |
|---|---|---|---|
| FB13sr | 0.952291 | **0.95274** | best public; ties FB7sr (0.95273) |
| FB12sr | 0.952262 | 0.95273 | tie |
| FB10sr | 0.952296 | 0.95271 | tie: the LM-seed refresh is a null on public too |
| FB14sr | 0.952185 | 0.95260 | -0.00011 vs FB10sr, **exactly the OOF drop** |
| FB11cl | 0.952001 | 0.95234 | +0.00007 vs FB9cl |
| B11rm | 0.951060 | 0.95089 | = B10rm |
| B12rm | 0.951049 | 0.95095 | +0.00006 without GL4 (under resolution) |
| GB5s2/s3/s4 | 0.95075 | 0.95040 / 0.95046 / 0.95040 | GB5 0.95048 |

- **Public seed noise on a fixed model is ~0.00004** (4 reads of GB5, range 0.00008). The OOF->public residual (σ 0.0005) is therefore row-composition noise between *different* models, not fitting noise. More seed reads buy nothing.
- **The GLM shortfall does not reach Final B:** removing the public GLMs cost on public what OOF said. Their negative-weight contrast role holds. No pruning.
- Line refit (116 runs): slope 0.880, σ 0.000503.

## Checkpoint 5 (2026-11-14): Phase 5 closed

**What Phase 5 set out to do:** break the 0.95055 stack ceiling that every learner on DK1's features hit, by adding new inputs and families (the target-first LM, joint keys, GLM-boosting, public libraries for Final B).

**What was done, and what it bought (OOF / public):**
| Lever | Result | Verdict |
|---|---|---|
| Logit-scale GLM (TE rates as logits) | GLM 0.946887 → 0.950215 (+0.0033) | the phase's biggest single fix: a *scale* error, not a family limit |
| GLM-boost ladder (GB1–GB6, GL3–GL7) | best single GB5 0.950776 (+0.0003 vs DK1) | Gate 1 never passed; every rung passes Gate 2 as a leg |
| Our target-first LM (TF1, compact, 3 epochs) | 0.948293 solo; +0.00015–0.00027 to ours-only blends | real but ~0.002 weaker than the public LM; adds 0 once that is in |
| Key views (DK5–DK9) | none pass Gate 1; together +0.00028 in the rank mean | the representation axis is spent |
| Public same-split pool (Final B) | FB7sr 0.952283 / **0.95273**; refresh (Nov 13) null | Final B has plateaued at ~0.95273 across four builds |
| Seed bagging | 12 seeds of GB5 = 3 seeds | closed |

**The finals as of today:**
- **Final A (ours only): B11rm** 0.951060 / 0.95089 (B10rm 0.951032 / 0.95090 is equivalent). ~0.0018 below Final B on public.
- **Final B (public pool): FB7sr** 0.952283 / 0.95273, with FB13sr (0.95274) as the equivalent backup. ~rank 100–105.

**What was learned:**
1. **Check the scale before closing a family.** GL2's "GLM adds nothing" was a probability-vs-logit artefact worth +0.0033. Every closed family result should name the representation it was tested in.
2. **The LM is the only lever with a measured size beyond the ceiling** (+0.001 from the public LM), and the gap between ours and theirs (~0.002 solo) is where Final A's headroom is.
3. **Public blends with high OOF can be meta-models.** Name rules miss them; read the dataset README before importing (amanatar, Nov 13).
4. **Public resolution is ~0.0008 between different models and ~0.00004 between seeds.** Slots spent on sub-resolution blend variants are information-free; tonight's slots are better spent on probes with OOF-level effects.
5. **Unused resources are the real loss:** 4 slots unused Nov 12, ~13 GPU-h planned to go unused this week, and blends throttled by laptop RAM while the VM sits at 11 GB free.

**Phase 6 (approved Nov 14), Nov 14–20, three tracks:**
1. **GPU (Kaggle T4, ~25 of 30 h):** Z2f0 (TabPFN on TE'd keys) and TF2a/TF2b (LM fold-0 arms) launched together today, not sequentially. Winners complete folds 1–4.
2. **Features (Kaggle CPU, ~5 kernels at a time):** the open glm-boost item, **GPT-2 BPE token keys** (the generator writes values token by token; our digit keys are a hand-made proxy), plus an LM-vs-GB5 disagreement analysis to find the representation the LM uses that we lack. Each finding becomes a strict-twin probe of GB5/DK1.
3. **Blends move to oci-free** (11 GB RAM): `experiments/preds` synced; stacks built there in tmux.
- **CP6, Nov 20:** week-4 GPU choice, Final A shape.

### 2026-11-14: Phase 6 starts. GPU arms launched together; LM-gap analysis; feature wave 1 pre-registered
- **GPU (T4), launched together:** Z2f0 (3.3 h), TF2a (3.4 h), TF2b (4.9 h), as pre-registered (README 2026-11-11 and 2026-11-11 (b)). Total ~11.6 h of this week's 30; the fold 1–4 completions of the winners take the rest.
- **LM-gap analysis (laptop, analysis only; `megayak` LM vs GB5 OOF):**
  - Rank 50/50 of GB5 and the public LM: **0.951624** (+0.00085 over GB5, above every ours-only blend).
  - The LM's per-row advantage was modelled from row features with a held-out split. **On frauds it is barely predictable (corr 0.18):** mostly a different error pattern. **On GB5's top-5% non-frauds (its false positives) it is structured (corr 0.42)**, driven by customer_age, hours_since_last_txn, amount_usd, velocity_score and merchant_risk_score.
  - String-form features (length, decimals, trailing ".0", value counts) do not appear among the drivers. **GPT-2 token keys are deprioritised** (public estimate +0.0001; train.csv is pandas-written, so the generator's exact strings are gone anyway).
  - **Reading:** the LM demotes GB5's false positives using interactions among numeric magnitudes. GB5 is a GLM plus 3-leaf trees, nearly additive by design. The capacity axis was closed *before* GLM-boosting: plain lgb lost past 3–4 leaves because trees had to re-learn the additive part, which the GLM init now carries.
- **Wave 1 (Kaggle CPU; strict twins, one key each). Gate 1: +0.0007 over the twin. Gate 2: vs the B11rm legs, ADD > 2 sd and SWAP > 0.**

| Run | Twin | Change | PREDICT |
|---|---|---|---|
| F1 | GB5 | `lgb_params.num_leaves` 3 → 7 | +0.0000–0.0004 |
| F2 | GB5 | `num_leaves` 15 | -0.0003–+0.0004 (more variance) |
| F3 | GB5 | `te_pair_cols`: age × hours, age × amount, hours × amount | +0.0001–0.0005 |
| F4 | GB5 | `te_pair_cols`: F3 + age × velocity, age × risk, velocity × risk | +0.0001–0.0006 |
| GL8 | GL6 | `te_pair_cols`: GL6's 3 + F3's 3 | +0.0001–0.0005 (the GLM can only get interactions through keys) |

  - **MECHANISM (all):** give the near-additive model the numeric interactions that the LM uses to demote false positives.
  - **Null result means:** the LM's structure is not pairwise-binnable, and the remaining lever is the LM itself (TF2).

### 2026-11-14 (b): wave 1 collected, all fail; tonight's 10 banked; blends now on oci-free
- **GPU:** Z2f0 and TF2a running. **TF2b's push was rejected: Kaggle allows two concurrent GPU sessions.** It relaunches when Z2f0 finishes.
- **Wave 1 (Gate 2 vs B11rm legs):**

| Run | OOF | vs twin | Gate 2 ADD |
|---|---|---|---|
| NL7 (7 leaves) | 0.950620 | -0.000156 | +0.000010 fail |
| NL15 (15 leaves) | 0.950544 | -0.000232 | +0.000005 fail |
| PR3 (3 numeric pairs) | 0.950702 | -0.000074 | +0.000013 fail |
| F4 (6 numeric pairs) | 0.950652 | -0.000124 | +0.000014 fail |
| GL8 (GL6 + 3 pairs) | 0.950590 | +0.000019 | +0.000026 (= GL6) null |

  - **Capacity is closed again,** monotone 3 > 7 > 15 leaves even with the GLM init.
  - **Interactions are closed for binned pairs.** The LM-gap analysis located *where* the LM wins (GB5's false positives, driven by age, hours, amount, velocity and risk), but binned pairwise rates don't carry it. What remains is the LM itself (TF2) and Final B.
  - (F1–F3 were already taken; those runs are NL7, NL15 and PR3.)
- **Blends on oci-free:** 91 preds dirs (2.6 GB) synced, including the public `p…` members that `sync_runs.py` deliberately skips. B11rm reproduces exactly on the VM.
  - **B11cl 0.951096** (best ours-only, +0.000036); B11st 0.950918; B14cl 0.951102 (= B11cl).
  - **FB16rm 0.951547** (B11cl + 2 public LMs: a 3-leg Final B alternative); FB15rm 0.952298 (FB7sr + FB13sr 50/50).
- **Tonight (banked, dry run 10/0):** FB16rm · FB15rm · B11cl · B14cl · B11st · PR3 · F4 · GL8 · NL7 · NL15.

### 2026-11-14 (c): TF2a passes (+0.0022), Z2f0 fails; TF2 folds 1–4 launched; ten TF2 runs pre-registered
- **TF2a fold 0 = 0.949226** (TF1f0 + `pos_oversample` 3). Twin 0.947032, so **+0.0022** against a +0.0005 bar and a PREDICT of ≥ 0.9480. The public LM's fold 0 is 0.94851. Runtime 3.23 T4-h.
- **Z2f0 fold 0 = 0.946556** (TabPFN + 24 TE'd digit keys). Twin 0.946105 (+0.00045), gate 0.9475: **FAIL**. Z2 stops; `tfm` stays at Z1.
- **Rule deviation (user-approved Nov 14):** the rule was "TF2a wins if within 0.0003 of TF2b; the winner runs folds 1–4". TF2b never launched (two-session GPU limit). TF2a's folds 1–4 run now without waiting; TF2b fold 0 runs afterwards as a probe for a possible TF3 (oversample + 6 epochs).
- **Folds:** TF2af1…TF2af4 = TF2a's cfg with `only_folds: [k]`, two T4 kernels at a time (~3.2 h each), merged with `merge_folds.py` into **TF2**. Sanity bar per fold: above TF1's same fold (0.949558, 0.953529, 0.947915, 0.943842).
- **MECHANISM:** fraud is 1.67% of rows, so in 3 epochs the LM sees each fraud row's token pattern only 3 times; oversampling 3× gives the positive class 9 passes at +3% compute.
- **Ten runs, pre-registered (built once TF2 merges, ~19:30Z):**

| # | Tag | What | Twin / one change | PREDICT (OOF) |
|---|---|---|---|---|
| 1 | TF2 | merged 5-fold LM, solo | TF1: `pos_oversample` 3 | 0.9500–0.9508 |
| 2 | B15rm | B11rm legs, TF1 replaced by TF2 | B11rm: swap | 0.9513–0.9517 |
| 3 | B17rm | B11rm legs + TF2 (TF1 kept) | B11rm: add | ≈ B15rm |
| 4 | B15cl | nested climb over B15rm legs | B11cl: TF1 → TF2 | 0.9514–0.9519 |
| 5 | B15sr | nested rank→logit stack (C 0.01), same legs | B15cl: shape | within 0.0001 of B15cl |
| 6 | B16rm | GB5bag + TF2, 50/50 rank mean | the 0.951624 analysis with our LM | 0.9512–0.9516 |
| 7 | B18cl | climb over B15rm legs + wave-1 legs | B14cl: TF1 → TF2 | ≈ B15cl |
| 8 | FB17sr | FB13sr members + TF2 | FB13sr: + TF2 | +0.0000–0.0002 over 0.952291 |
| 9 | FB18rm | B15cl + megayak LM + masaya GPT-2 | FB16rm: B11cl → B15cl | 0.9517–0.9521 |
| 10 | FB19sr | FB13sr, public LM members replaced by TF2 | FB13sr: LM source | below FB13sr; the gap = what the public LMs still add |

  - **GATE (TF2):** Gate 2 vs the B11rm legs, ADD > 2 paired sd and SWAP > 0.
  - **Tonight if TF2 merges by 21:00Z:** FB17sr · B15cl · TF2 · B16rm · B15rm · FB18rm · FB16rm · FB15rm · B11cl · B17rm; the other ten roll to Nov 15. **Fallback:** tonight's queue stays as banked and all ten new runs go on Nov 15.

### 2026-11-15: TF2 merged and scored (Final A +0.0007 public); the board jumped on a public-tuned file; Nov 15 slate pre-registered
- **The chain ran unattended on oci-free** (`scripts/vm_tf2_chain.sh`). Every fold beat TF1's same fold. The queue was re-ordered at 22:40Z, and the 23:15Z cron sent 10 with 0 unfilled.
- **TF2 (our LM, frauds oversampled 3×): OOF 0.950255, public 0.95072.** That is +0.00196 OOF over TF1, inside its PREDICT. Gate 2 vs the B11rm legs: ADD +0.000214 (10.7 sd), SWAP +0.000241.
  - Public reads +0.00047 *above* its OOF (TF1 sat on the line). One run, so this is provisional.
- **TF2b (6 epochs, fold 0): 0.948293**, +0.00126 vs TF1f0, against +0.0022 for oversampling. Both levers are real; oversampling is the bigger one.

| Run | OOF | Public | Note |
|---|---|---|---|
| FB17sr | 0.952311 | **0.95280** | best public (+0.00006 over FB13sr) |
| B15cl | 0.951608 | **0.95157** | best ours-only: +0.00065 over B11rm. Picks GB5bag, TF2, DK6 |
| B16rm | 0.951562 | 0.95150 | GB5bag + TF2 50/50 |
| FB18rm | 0.951529 | 0.95149 | public LMs add nothing to B15cl |
| B15rm | 0.951247 | 0.95116 | |
| B17rm | 0.951274 | 0.95113 | TF1 redundant next to TF2 |
| TF2 | 0.950255 | 0.95072 | |
| FB16rm / FB15rm / B11cl | | 0.95144 / 0.95274 / 0.95085 | |

- **The board moved:** rank 100 went from 0.95275 to **0.95388**, so FB17sr is ~rank 350. Top is 0.95862.
  - **Source:** public notebooks re-blending amanatar's "Rank #1 Q17" file (public 0.95370) with goodpjw2008's and Areeb Ali's stacks.
  - goodpjw2008's own replay of that file on out-of-fold rows gives **0.9520**. That is *below* FB17sr's OOF (0.952311), yet it sits ~+0.0017 above the OOF→public line (3σ+).
  - **Reading:** the file is tuned to the public 20% of test, or carries something with no OOF. Under §5 a public-only effect with no OOF movement is provisional. **Not chased; it goes to CP6 as a finals question.**
- **Nov 15 slate (pre-registered).** New axis `lm-init`: start the boosting (or the GLM) from TF2's out-of-fold logit, so trees fit only what the LM misses.
  - **MECHANISM:** the LM-gap analysis showed the LM wins on GB5's false positives in a structured way (age, hours, amount, velocity, risk). A rank blend can only average the two models; a model boosted from the LM can learn *where* to trust it.
  - **LEAK CHECK:** each validation row's init comes from a TF2 model that never saw it. Training rows' inits come from models that saw other folds: the same second-order effect as every nested stack here. The test init is TF2's 5-model test mean.
  - New key `init_run` (default off): the run_id whose OOF/test proba enters as logit, matched by id. lgb uses it as `init_score`; glm uses it as a feature.

| # | Tag | What | Twin / one change | PREDICT (OOF) |
|---|---|---|---|---|
| 1 | LGI1 | GB5 + `init_run` TF2 | GB5: init | 0.9512–0.9520 |
| 2 | LGI2 | LGI1 + `num_leaves` 7 | LGI1: leaves | ±0.0001 of LGI1 (capacity closed at 3 without init; residual of an LM may need more) |
| 3 | LGI3 | DK6 + `init_run` TF2 | DK6: init | 0.9510–0.9518 |
| 4 | GLI1 | GL6 + `init_run` TF2 (as a feature) | GL6: init | 0.9510–0.9516 |
| 5 | B19cl | nested climb: B15rm legs + LGI1–3 + GLI1 | B15cl: + lm-init legs | +0.0000–0.0004 over 0.951608 |
| 6 | B20rm | rank mean GB5bag + TF2 + DK6 + LGI1 | B15cl's picks: + LGI1 | ≈ B19cl |
| 7 | FB20sr | FB17sr recipe on the refreshed public pool (alexchilton 15 models, goodpjw2008 GPT-2 s2026, both re-uploaded Nov 14–15) | FB17sr: pool | +0.0000–0.0002 |
| 8 | FB21sr | FB20sr + LGI1–3 + GLI1 | FB20sr: + lm-init legs | +0.0000–0.0002 |
| 9 | FB19sr | (built Nov 14) FB13sr minus public LMs + TF2 | FB13sr: LM source | public ≈ 0.9527 |
| 10 | B15sr | (built Nov 14) stack shape over B15rm legs | B15cl: shape | public ≈ B15cl |

  - **GATE (lm-init):** Gate 1 solo +0.0007 over its twin; Gate 2 vs B15cl's legs (GB5bag TF2 DK6): ADD > 2 sd and SWAP > 0.
  - **Fallback:** if the lm-init runs aren't done by 22:00Z, tonight sends FB20sr, FB19sr, B15sr, B18cl and the wave-1 calibration runs (all banked).
- **GPU (week Nov 14–20, ~22.4 h used): TF3f0** = TF2a + `epochs` 6 (fold 0, ~4.9 h). Do the two TF2 levers stack? PREDICT 0.9496–0.9502 (TF2a 0.949226). If ≥ +0.0004 over TF2a, TF3 folds 1–4 take next week's quota.
- **Amendment (before any build, 12:40Z): the pool refresh found no new members.** Re-auditing alexchilton's re-upload and goodpjw2008's GPT-2 seed gave 176 kept of 228 with identical OOF hashes. What did change: the GPT-2 seed now ships a **5-fold test file** (our member used the fold-0 model's test file, the open item since Nov 13). It is imported as `P_goodpjw200_gpt2_s2026_5f` (pe2cbcc2).
  - **FB20sr** is therefore FB17sr with that member's test file swapped: OOF identical by construction, public is the only read. PREDICT public +0.00000 to +0.00005.
  - lm-init fits run on oci-free (`scripts/vm_nov15_chain.sh`, started 12:28Z); TF3f0 launched from the VM at ~12:25Z.

### 2026-11-16: Nov 15 scored; lm-init fails Gate 2; TF3f0 fails; Nov 16 slate pre-registered
- **The VM chain ran unattended**, and the 23:15Z cron sent 10 with 0 unfilled. **Bug:** FB20sr and FB21sr never built. `fb20_legs.txt` was written on Windows with CRLF, so the last leg read as `TF2\r`. The Nov 16 chain strips CR.
- **TF3f0 (oversample 3 + 6 epochs, fold 0): 0.946608. FAIL**: −0.0026 vs TF2a and below TF1f0 (0.947032). The two levers do *not* stack; together they overfit. Each fraud row is seen 18 times (3 copies × 6 epochs) against 6 for TF2b and 9 for TF2a. TF2 stays our LM, and the `llm` axis turns to seeds for next week's GPU.

| Run | OOF | Public | Twin (OOF / public) | Gate 2 vs GB5bag TF2 DK6: ADD (sd) |
|---|---|---|---|---|
| LGI1 (GB5 + init) | 0.951234 | 0.95132 | GB5 0.950776 / 0.95048 | −0.000005 (0.000023) fail |
| LGI2 (LGI1, 7 leaves) | 0.951105 | 0.95116 | LGI1 | −0.000028 fail |
| LGI3 (DK6 + init) | 0.950842 | 0.95143 | DK6 0.950548 / 0.95069 | +0.000065 (0.000036) fail (1.8 sd) |
| GLI1 (GL6 + init) | 0.951117 | 0.95086 | GL6 0.950571 / 0.94963 | −0.000011 fail |
| **B19cl** | 0.951618 | **0.95176** | B15cl 0.951608 / 0.95157 | picks LGI3 ×2, LGI1, DK6, GB5bag |
| **B15sr** | 0.951537 | **0.95172** | B15cl | |
| B20rm | 0.951623 | 0.95157 | | |
| B18cl | 0.951589 | 0.95157 | | |
| FB19sr | 0.952176 | 0.95278 | FB13sr | our LM in place of the 4 public LMs: −0.00002 public vs FB17sr |
| B14cl | 0.951102 | 0.95077 | | |

- **lm-init reading.** Each lm-init model gains +0.0003–0.0006 OOF over its twin, but none adds anything to a pool that already holds TF2 and GB5. A model boosted from TF2 is mostly "GB5 and TF2 blended inside the trees". The *where to trust the LM* structure we hoped for is not there beyond what a rank mean gets. **Axis verdict: FAIL on Gate 2.** LGI3 is closest (1.8 sd); LGI4 (DK7 + init) is the last lm-init fit.
- **Public-only, provisional:** B19cl +0.00019 and B15sr +0.00015 over B15cl, with OOF flat or down. Between blends this correlated, the paired public SD is ~0.0001–0.0002, so each is ~1 SD. Not a rule. Tonight tests both shapes over the same legs, and their average.
- **Nov 16 slate** (`scripts/vm_nov16_chain.sh`, oci-free). Mostly finals-shape evidence for CP6 (Nov 20): no CPU axis with a new mechanism is waiting.

| # | Tag | What | Twin / one change | PREDICT (OOF) |
|---|---|---|---|---|
| 1 | FB21sr | FB20sr + LGI1–3 + GLI1 | FB20sr: + lm-init legs | as pre-registered Nov 15 |
| 2 | FB20sr | FB17sr with the GPT-2 seed's 5-fold test file | FB17sr: pool | public +0.00000–0.00005 |
| 3 | FB22sr | FB19sr + lm-init legs (Final B with no public LM) | FB19sr: + lm-init | +0.0000–0.0001 over 0.952176 |
| 4 | B21sr | nested rank-logit stack over the B19cl legs | B15sr: + lm-init legs | 0.95154–0.95165 |
| 5 | B23rm | rank mean of B15sr and B19cl | B19cl: + B15sr | 0.95158–0.95166 |
| 6 | B22sr | B21sr + LGI4 | B21sr: + LGI4 | ±0.0001 of B21sr |
| 7 | B22cl | B19cl + LGI4 | B19cl: + LGI4 | ±0.0001 of B19cl |
| 8 | B21rm | rank mean GB5bag + TF2 + DK6 + LGI3 | B20rm: LGI1 → LGI3 | ±0.0001 of B20rm |
| 9 | LGI4 | DK7 + `init_run` TF2 | DK7: init | 0.9508–0.9512 |
| 10 | B11st | (banked Nov 13) calibration of the stack shape | | |

  - Fallbacks if a build fails: PR3, F4, GL8, NL7, NL15 (banked).
  - **GATE:** LGI4 needs Gate 2 (ADD > 2 sd, SWAP > 0) to count as a leg; B22cl/B22sr are read as noise otherwise.
- **GPU:** ~27.3 h used of 30 this week. Nothing fits in the rest. Next week (from Nov 21), proposed for CP6: **TF2 seed 2** (5 folds, ~16 h) to bag our LM.
- **Built (12:16Z), all inside their PREDICTs.** LGI4 OOF 0.950805; Gate 2 ADD +0.000057 (1.5 sd): fail, and the **lm-init axis is closed**. FB21sr 0.952343 (best OOF), FB20sr 0.952311, FB22sr 0.952193, B21rm **0.951693** (best ours-only OOF), B21sr 0.951580, B22sr 0.951587, B23rm 0.951609.
  - B22cl made exactly B19cl's picks, so its submission is a duplicate; it was removed from the queue and PR3 takes slot 10. Dry run: 10 to send, 0 unfilled.

### 2026-11-17: Nov 16 scored; stack beats climb on public every time; Nov 17 slate pre-registered
| Run | OOF | Public | Note |
|---|---|---|---|
| **FB21sr** | 0.952343 | **0.95282** | best public (tie), +0.00002 over FB17sr |
| **FB22sr** | 0.952193 | **0.95282** | Final B with **no public LM**: ties FB21sr |
| FB20sr | 0.952311 | 0.95276 | FB17sr with the GPT-2 seed's 5-fold test file: −0.00004 (identical OOF, so pure test-file noise) |
| **B22sr** | 0.951587 | **0.95183** | best ours-only (+0.00007 over B19cl) |
| B21sr | 0.951580 | 0.95181 | |
| B23rm | 0.951609 | 0.95176 | the average of the two shapes = the climb |
| B21rm | 0.951693 | 0.95175 | best ours-only OOF, not best public |
| LGI4 | 0.950805 | 0.95141 | DK7 0.95073 |
| B11st / PR3 | | 0.95076 / 0.95037 | calibration |

- **Blend shape, Final A.** Over the same legs, the stack has beaten the climb on public three times out of three: B15sr +0.00015 over B15cl, B21sr +0.00005 and B22sr +0.00007 over B19cl. Meanwhile its OOF is equal or lower. Each gap is about 1 paired SD; the consistent sign is the information. **Reading:** the climb's few hard picks (here LGI3 ×2) fit OOF noise; the stack spreads weight. Provisional, for CP6.
- **Final B no longer needs public LMs:** FB22sr = FB21sr on public. That shrinks Final B's exposure to public members whose test files we can't audit (megayak's test file is a rank).
- **Nov 17 slate** (`scripts/vm_nov17_chain.sh`). Only 6 runs were banked, 4 of them known failures and B22cl a duplicate of B19cl, so six new blends are built:

| # | Tag | What | Twin / one change | PREDICT (OOF) |
|---|---|---|---|---|
| 1 | FB23sr | FB21sr + LGI4 | FB21sr: + LGI4 | +0.0000–0.0001 |
| 2 | FB24sr | FB22sr + LGI4 | FB22sr: + LGI4 | +0.0000–0.0001 |
| 3 | B24sr | B22sr at C 0.1 | B22sr: C | ±0.00005 |
| 4 | B25sr | B22sr at C 0.001 | B22sr: C | 0.95155–0.95162 (toward a rank mean) |
| 5 | B26sr | B22sr without its negative-weight legs (DK1 GL4 LGI1 LGI2) | B22sr: prune | ±0.00005 |
| 6 | B27rm | rank mean of B22sr and B21rm | B22sr: + B21rm | 0.95163–0.95172 |
| 7–10 | F4 · GL8 · NL7 · NL15 | (banked) failed probes | | calibration points for the OOF→public refit before CP6 |

  - **Why calibration counts:** finals are picked on OOF, and the trust in OOF comes from the OOF→public slope and σ. Degraded and failed runs spread that fit, which is what the `degraded` axis is for.
- **Built 01:39Z, all inside PREDICT:** FB23sr 0.952348 · FB24sr 0.952195 · B24sr 0.951616 · B25sr 0.951586 · B26sr 0.951585 · B27rm 0.951655. LGI4 adds ~nothing to either Final B stack. The stack's C and pruning barely move OOF, so tonight's public reads are about the shape's stability, not a gain. Dry run: 10 to send, 0 unfilled.

### 2026-11-17 (b): new axis `refit` (full-data refit for the test prediction); ten runs pre-registered
- **Why now.** After tonight nothing worth a slot is banked, and re-blending the same legs has stopped informing. One lever has never been tried here: every test prediction of ours is the mean of 5 fold models, each fit on 80% of train.
- **HYPOTHESIS:** one fit on all rows predicts test better than the fold mean.
- **MECHANISM:** +25% rows, so +25% frauds (9.4k → 11.7k). The digit-key target encodings gain most: test rows are encoded from all of train instead of 80%, which matters for rare keys. Against it: the fold mean is a free 5-model bag, and a 3-leaf model at 560k rows may already be saturated.
- **It cannot show in OOF** (the OOF is bit-identical by construction), so the read is public only. Under §5 that is provisional. The design is therefore a **sign test over paired solos**, each against its own twin's public score, plus refit versions of the two finals shapes.
- New key `full_refit` (default 0 = off): after the CV, refit on all rows with `n_estimators` = mean best iteration × the value, and write that as the test file. lgb and glm only. The fold-mean test file is kept as `foldmean_test_<learner>.csv`. `early_stopping_rounds` 0 now means fixed trees with no eval set. Tests: 24 pass.

| # | Tag | What | Twin (public) | PREDICT |
|---|---|---|---|---|
| 1 | GB5r | GB5 + `full_refit` 1.1 | GB5 (0.95048) | OOF identical; public +0.0000–0.0002 |
| 2 | DK6r | DK6 + refit | DK6 (0.95069) | same |
| 3 | LGI3r | LGI3 + refit | LGI3 (0.95143) | same |
| 4 | GL6r | GL6 + refit (GLM) | GL6 (0.94963) | same |
| 5 | DK7r | DK7 + refit | DK7 (0.95073) | same |
| 6 | GLI1r | GLI1 + refit | GLI1 (0.95086) | same |
| 7 | B28sr | B26sr with refit test files (GB5r for GB5bag) | B26sr (tonight) | OOF ±0.00003 of 0.951585 |
| 8 | B29rm | B21rm with refit legs | B21rm (0.95175) | OOF ±0.00003 of 0.951693 |
| 9 | FB25sr | FB24sr with refit test files for 8 of our legs | FB24sr (tonight) | OOF identical |
| 10 | B30rm | rank mean of B26sr and B28sr (both test styles) | B26sr | |

  - Legs only (NOSUBMIT): LGI4r, GB6r, GB1r, DK2r.
  - **GATE:** refit becomes the finals' test style only if ≥ 5 of the 6 solo pairs are positive *and* B28sr ≥ B26sr. Anything less: stays off.
  - **Queue:** tonight B28sr · FB25sr · B29rm · GB5r · DK6r · LGI3r · FB23sr · FB24sr · B26sr · B27rm. Nov 18: B30rm · GL6r · DK7r · GLI1r · B24sr · B25sr · F4 · GL8 · NL7 · NL15. If the fits fail, tonight's banked ten go unchanged.

### 2026-11-18: refit leans positive (blends 3 of 3, solos 2 of 3); Nov 18 slate pre-registered
- **The Nov 17 (b) chain** finished at 05:11Z: 10 refit fits, OOF bit-identical to each twin as designed. Each refit test file has Spearman 0.9965–0.9995 against its fold-mean twin. The cron sent 10 with 0 unfilled.

| Pair | Public, refit | Public, fold-mean twin | Δ |
|---|---|---|---|
| GB5r / GB5 | 0.95065 | 0.95048 | **+0.00017** |
| LGI3r / LGI3 | 0.95159 | 0.95143 | **+0.00016** |
| DK6r / DK6 | 0.95026 | 0.95069 | **−0.00043** |
| **B28sr** / B26sr | **0.95191** | 0.95180 | **+0.00011**: best ours-only |
| B29rm / B21rm | 0.95180 | 0.95175 | +0.00005 |
| **FB25sr** / FB24sr | **0.95285** | 0.95283 | +0.00002: best public |

- Also: FB23sr 0.95282, FB24sr 0.95283, B26sr 0.95180, B27rm 0.95180.
- **Reading.** Every blend pair is positive, and each blend mixes 8–11 refit legs, so leg-level noise partly averages out. DK6r is the outlier. DK6 refits with the most trees (1645), and its digit-key encodings change most between 80% and 100% of rows. DK7r (1668 trees, same family) is tonight's replication. Still public-only, so still provisional.
- **Gate, amended before tonight's results.** The sign test grows to **8 solo pairs** (+ DK1r, LGI1r): refit is adopted if **≥ 6 of 8** are positive *and* B31sr ≥ B22sr. Tonight's four wave-1 calibration runs are displaced; they stay banked as fallbacks.

| # | Tag | What | Twin (public) | PREDICT |
|---|---|---|---|---|
| 1 | B31sr | B22sr with refit test files on all 14 refittable legs | B22sr (0.95183) | OOF ±0.00003; public ≥ B22sr |
| 2 | FB26sr | FB25sr + refit DK1 GL4 LGI1 LGI2 | FB25sr (0.95285) | OOF ±0.00001 |
| 3 | GL6r | (built) | GL6 (0.94963) | public +0.0000–0.0002 |
| 4 | DK7r | (built), the DK-family replication | DK7 (0.95073) | same |
| 5 | GLI1r | (built) | GLI1 (0.95086) | same |
| 6 | DK1r | DK1 + refit | DK1 (0.95071) | same |
| 7 | LGI1r | LGI1 + refit | LGI1 (0.95132) | same |
| 8 | B30rm | (built) average of both test styles | B26sr (0.95180) | |
| 9 | B24sr | (built) B22sr at C 0.1 | B22sr | |
| 10 | B25sr | (built) B22sr at C 0.001 | B22sr | |

  - Legs only (NOSUBMIT): GL4r, LGI2r. Fallbacks: F4 · GL8 · NL7 · NL15. Script: `scripts/vm_nov18_chain.sh`.

### 2026-11-19: refit sign test FAILS as registered (4 of 8); a clean family split; Nov 19 slate pre-registered
| Pair | Δ public | Model type | Refit trees |
|---|---|---|---|
| GB5r | +0.00017 | GLM-init booster | 735 |
| LGI3r | +0.00016 | LM-init booster (DK6's features) | 318 |
| GL6r | +0.00012 | GLM | – |
| LGI1r | +0.00010 | LM-init booster | 363 |
| GLI1r | −0.00007 | GLM + LM logit | – |
| DK7r | −0.00031 | from-scratch booster | 1668 |
| DK6r | −0.00043 | from-scratch booster | 1645 |
| DK1r | −0.00047 | from-scratch booster | 1727 |

- Blends: B31sr 0.95192 (+0.00009 over B22sr) · FB26sr **0.95286** (+0.00001, best public) · B30rm 0.95187 · B24sr (C 0.1) **0.95189** (+0.00006) · B25sr (C 0.001) 0.95170 (−0.00013).
- **Verdict as registered: FAIL.** 4 of 8 solo pairs are positive, against the ≥ 6 needed. Refit is **not** adopted as a blanket rule.
- **But the split is clean, and it is post hoc.** Every from-scratch booster (DK1/DK6/DK7, ~1700 refit trees) lost 0.0003–0.0005. Every model anchored by an init (GLM or LM) or a plain GLM gained, or barely moved.
  - The sharpest contrast: **LGI3 is DK6's exact features plus an LM init.** DK6r −0.00043, LGI3r +0.00016.
  - **Candidate mechanism:** a long from-scratch booster's AUC curve is flat over hundreds of trees. "Mean best iteration × 1.1" then lands somewhere arbitrary on 25% more data, overshooting. An init-anchored model needs only ~300 trees of correction, which transfer better.
- **Tonight tests the rule out of sample.** 6 refit models are built but never submitted, and the rule predicts each sign in advance:

| # | Tag | What | PREDICT (Δ public vs twin) |
|---|---|---|---|
| 1 | B32sr | B31sr with DK1 DK6 DK7 DK2 back on fold-mean tests ("mixed refit") | > B31sr 0.95192 |
| 2 | FB27sr | FB26sr, same swap | ≥ FB26sr 0.95286 |
| 3 | B34sr | B32sr at C 0.1 | ≥ B32sr |
| 4 | DK2r | (built) from-scratch, ~1600 trees | **negative** vs DK2 0.95085 |
| 5 | GB6r | (built) GLM-init | **positive** vs GB6 0.95047 |
| 6 | GB1r | (built) GLM-init | **positive** vs GB1 0.95070 |
| 7 | LGI4r | (built) LM-init | **positive** vs LGI4 0.95141 |
| 8 | GL4r | (built) GLM | **positive** vs GL4 0.94984 |
| 9 | LGI2r | (built) LM-init, 33 trees | **positive** vs LGI2 0.95116 |
| 10 | DK6r8 | DK6r at `full_refit` 0.8 (fewer trees) | > DK6r 0.95026 (the mechanism) |

  - **GATE:** mixed refit becomes the finals' test style if **≥ 5 of the 6 predicted signs (rows 4–9) hold** and B32sr > B31sr. Otherwise finals use fold-mean tests throughout.
  - Fallbacks: F4 · GL8 · NL7 · NL15. Script: `scripts/vm_nov19_chain.sh`.

### 2026-11-20: rule test PASSES (5 of 6 signs, B32sr > B31sr), so mixed refit is adopted; the tree-count mechanism fails; Nov 20 slate pre-registered
| # | Tag | Predicted | Public | Δ vs twin | Hit |
|---|---|---|---|---|---|
| 1 | B32sr | > B31sr 0.95192 | 0.95196 | +0.00004 | ✓ |
| 2 | FB27sr | ≥ FB26sr 0.95286 | 0.95285 | −0.00001 | tie |
| 3 | B34sr (C 0.1) | ≥ B32sr | **0.95199** | +0.00003 (OOF +0.00003) | ✓ best ours |
| 4 | DK2r | − | 0.95036 | −0.00049 | ✓ |
| 5 | GB6r | + | 0.95073 | +0.00026 | ✓ |
| 6 | GB1r | + | 0.95055 | −0.00015 | ✗ |
| 7 | LGI4r | + | 0.95165 | +0.00024 | ✓ |
| 8 | GL4r | + | 0.95001 | +0.00017 | ✓ |
| 9 | LGI2r | + | 0.95122 | +0.00006 | ✓ |
| 10 | DK6r8 | > DK6r 0.95026 | 0.95016 | −0.00010 | ✗ |

- **GATE PASSES:** 5 of 6 predicted signs held, and B32sr beat B31sr. **Mixed refit is the finals' test style:** refit tests for init-anchored boosters and GLMs, fold-mean tests for from-scratch boosters.
  - All 14 pairs so far: from-scratch boosters lost 4 of 4, and init-anchored boosters or GLMs gained 8 of 10. The misses are GB1 and GLI1.
- **The tree-count mechanism fails.** DK6r8 refits with 20% fewer trees and scored *worse* than DK6r, so overshooting the tree count is not why scratch boosters lose.
- **Replacement mechanism: variance.**
  - A fold-mean test averages 15 fits: 5 folds × 3 seeds, each on a different 80% of the rows. That is bagging.
  - A refit test averages 3 fits, all on the same rows.
  - A long from-scratch booster is high-variance, so it loses more from giving up the bagging than it gains from the extra 25% of data.
  - An init-anchored model carries most of its signal in a stable GLM or LM logit and learns only a small correction, so for it the extra data wins.
  - **Testable consequence:** a *hybrid* test (rank mean of the fold-mean and refit tests) adds the full-data fit as one more bag member. If variance is the mechanism, a scratch booster's hybrid should score at least as well as its fold-mean test, not land at the midpoint between the two styles.

| # | Tag | What | PREDICT (public) |
|---|---|---|---|
| 1 | B36sr | B34sr with DK1 DK6 DK7 DK2 → hybrid legs (OOF identical) | ≥ B34sr 0.95199 |
| 2 | FB28sr | FB27sr at C 0.1 | OOF ≥ 0.952195; public ≥ 0.95285 |
| 3 | B37sr | B34sr legs at C 0.3 | OOF within 0.00003 of 0.951626 |
| 4 | B35sr | B34sr legs at C 0.03 | OOF within 0.00003 of 0.951626 |
| 5 | FB29sr | FB28sr with the DK legs → hybrids | ≥ FB28sr |
| 6–9 | DK6h · DK2h · DK1h · DK7h | rank mean of DKx and DKxr (OOF identical to DKx) | ≥ fold-mean twin (DK6 0.95069 · DK2 0.95085 · DK1 0.95071 · DK7 0.95073) |
| 10 | GB5h | rank mean of GB5 and GB5r | ≥ GB5r 0.95065 |

  - **GATE (variance mechanism):** supported if **≥ 3 of the 4 DK hybrids** score at or above their fold-mean twin. Then hybrid tests replace fold-mean tests for scratch boosters in the finals, provided B36sr ≥ B34sr.
    - If the hybrids land near the midpoint instead (DK6h ≈ 0.95048), refit is simply worse for scratch boosters, and the finals keep B34sr's mixed style.
    - Every read is public-only (the OOF is identical by construction), so per §5 the size is halved and only the sign is trusted.
  - **Stack C:** the finals use the **OOF-best** of C ∈ {0.01, 0.03, 0.1, 0.3}. Public (C 0.001 −0.00013; C 0.1 +0.00003 to +0.00006) only confirms the direction.
  - Fallbacks: F4 · GL8 · NL7 · NL15. Script: `scripts/vm_nov20_chain.sh` (blends only, no fits).

### 2026-11-21: hybrid gate FAILS (0 of 4); refit axis closed as mixed refit; Final B gains +0.00012 at C 0.1; Nov 21 slate (pool breadth + C) pre-registered
| Run | Predicted | Public | Δ vs twin | Midpoint of the two styles |
|---|---|---|---|---|
| DK6h | ≥ DK6 0.95069 | 0.95057 | −0.00012 | 0.950475 (+0.00010) |
| DK2h | ≥ DK2 0.95085 | 0.95070 | −0.00015 | 0.950605 (+0.00010) |
| DK1h | ≥ DK1 0.95071 | 0.95056 | −0.00015 | 0.950475 (+0.00009) |
| DK7h | ≥ DK7 0.95073 | 0.95066 | −0.00007 | 0.950575 (+0.00009) |
| GB5h | ≥ GB5r 0.95065 | 0.95063 | −0.00002 | 0.950565 |
| B36sr | ≥ B34sr 0.95199 | 0.95199 | 0 | |
| B35sr (C 0.03) · B34sr (C 0.1) · B37sr (C 0.3) | OOF-best | 0.95200 · 0.95199 · 0.95199 | OOF 0.951616 · **0.951626** · 0.951620 | |
| FB28sr (FB27sr at C 0.1) | OOF ≥ 0.952195 | **0.95297** | **+0.00012** (OOF +0.000035) | |
| FB29sr (hybrid DK legs) | ≥ FB28sr | 0.95298 | +0.00001 | |

- **Variance gate FAILS: 0 of 4** hybrids reached their fold-mean twin. Every hybrid scored *above* the midpoint between the two test styles, by +0.0001. But averaging two correlated rankings lands above the midpoint anyway, so this is weak evidence at best.
  - **Conclusion:** for from-scratch boosters the refit test is genuinely weaker, and adding it to the fold-mean bag dilutes it. We have no confirmed mechanism; the variance story is unproven.
  - **Refit axis CLOSED as mixed refit:** refit tests for init-anchored boosters and GLMs, fold-mean tests for from-scratch boosters. No hybrids.
- **Final A's C is flat** over 0.03–0.3, so we **keep C 0.1** (the OOF-best).
- **Final B's C is not flat:** C 0.01 → 0.1 gave +0.00012 public and +0.000035 OOF, the same sign on both. With 75 correlated legs, C 0.01 shrank the weights too hard. **Final B moves to C 0.1, and the bracket continues tonight.**
- **Tonight's question: pool breadth.** Final A stacks 15 hand-picked legs, while Final B's 75-leg stack is 0.001 ahead.
  - Part of that gap is the public members, and part may just be breadth: a nested stack can use many weak but different legs that hand-picking leaves out.
  - We have 121 full-OOF own runs.
  - The **wide pool** is every own run with OOF ≥ 0.945, one test style per model under the mixed-refit rule, which comes to about 90 legs.
  - The **quality pool** is the same rule at OOF ≥ 0.949.

| # | Tag | What | PREDICT |
|---|---|---|---|
| 1 | B39sr | wide own pool, C 0.1 | OOF 0.95163–0.95175 (≥ B34sr 0.951626); public ≥ 0.95199 |
| 2 | B40sr | wide, C 0.03 | OOF within 0.00005 of B39sr |
| 3 | B41sr | wide, C 0.3 | OOF within 0.00005 of B39sr |
| 4 | B45sr | wide, C 1.0 | OOF within 0.00005 of B39sr |
| 5 | B44sr | quality pool (OOF ≥ 0.949), C 0.1 | OOF within 0.00003 of B39sr |
| 6 | FB30sr | FB28sr legs, C 0.3 | OOF ≥ FB28sr 0.952230 |
| 7 | FB31sr | FB28sr legs, C 1.0 | OOF within 0.00003 of FB30sr |
| 8 | FB32sr | FB28sr legs, C 0.03 | OOF below FB28sr (completes the curve) |
| 9 | FB33sr | FB28sr legs ∪ wide own pool, C 0.1 | OOF ≥ FB28sr + 0.00002 |
| 10 | FB34sr | the same, C 0.3 | OOF within 0.00003 of FB33sr |

  - **GATE (Final A pool):** Final A switches to the wide pool or the quality pool, whichever has the better OOF, if its OOF beats B34sr by **≥ 0.00005** and its public is **≥ B34sr 0.95199**. Otherwise Final A stays on the B34 legs.
  - **C for both finals:** the OOF-best C within each pool. Public only confirms the direction.
  - **GATE (Final B breadth):** FB33/FB34 replace the FB28 legs if their OOF is ≥ +0.00002 over FB28sr and their public is ≥ FB28sr 0.95297.
  - Fallbacks: F4 · GL8 · NL7 · NL15. Script: `scripts/vm_nov21_chain.sh` (blends only, no fits).

### 2026-11-22: quality pool PASSES for Final A (B44sr 0.95212); widening Final B FAILS; Nov 22 slate (pool floor + Final B on the quality pool) pre-registered
| Run | Pool | C | OOF | Public | vs twin |
|---|---|---|---|---|---|
| B34sr | 15 hand-picked | 0.1 | 0.951626 | 0.95199 | (twin) |
| **B44sr** | **40 (own, OOF ≥ 0.949)** | 0.1 | **0.951831** | **0.95212** | **+0.000205 OOF / +0.00013 public** |
| B39sr | 89 (own, OOF ≥ 0.945) | 0.1 | 0.951779 | 0.95201 | +0.000153 / +0.00002 |
| B40sr · B41sr · B45sr | 89 | 0.03 · 0.3 · 1.0 | 0.951773 · 0.951760 · 0.951737 | 0.95198 · 0.95203 · 0.95205 | |
| FB28sr | 75 | 0.1 | 0.952230 | 0.95297 | (twin) |
| FB32sr · FB30sr · FB31sr | 75 | 0.03 · 0.3 · 1.0 | 0.952227 · 0.952217 · 0.952205 | 0.95294 · 0.95297 · 0.95298 | |
| FB33sr · FB34sr | 149 (FB28 + wide own) | 0.1 · 0.3 | 0.952226 · 0.952199 | 0.95283 · 0.95280 | −0.000004 / **−0.00014** |

- **Final A gate PASSES:** B44sr beats B34sr by +0.000205 OOF and +0.00013 public, the same sign on both. **Final A moves to the quality pool.** It is our largest Final A step since TF2.
  - Why breadth helps: the 15 hand-picked legs were chosen one at a time by ADD/SWAP against a small pool. A nested stack fitting 40 legs at once can use small, partly redundant signals that one-at-a-time gating rejects.
  - Why the 0.949 floor beat 0.945: the extra 49 legs (old wave-1 models, OOF 0.945–0.949) bring more noise in the weights than signal.
- **C:** 0.1 is the OOF-best in both pools again (the curves are flat-topped). Public leaned the other way by ≤ 0.00004, which is noise. **C 0.1 is settled for both finals.**
- **Final B breadth gate FAILS:** FB33sr's OOF was flat (−0.000004) and its public was −0.00014. Adding 74 weak own legs to the 75-leg public pool diluted it. This is the same floor effect as in Final A, only stronger.
- **Tonight:**
  - Final A: where should the floor sit, and do seed copies earn their place?
  - Final B: rebuild it on Final A's new 40-leg own pool instead of the old 15 hand-picked.

| # | Tag | What | PREDICT (OOF) |
|---|---|---|---|
| 1 | B46sr | own pool, floor 0.950 (35 legs), C 0.1 | within 0.00003 of B44sr 0.951831 |
| 2 | B47sr | floor 0.9505 (22 legs) | below B44sr |
| 3 | B48sr | floor 0.9485 (49 legs; adds the 0.9485–0.949 band) | within 0.00003 of B44sr |
| 4 | B49sr | floor 0.948 (59 legs; adds Z1 TabPFN and TF1) | within 0.00003 of B44sr |
| 5 | B50sr | B44 pool, C 0.3 | below B44sr |
| 6 | B51sr | B44 pool, C 0.03 | below B44sr |
| 7 | B52sr | B44 pool minus 6 seed copies (GB5s2-4, DK1s1, DG4s1-2): 34 legs | within 0.00002 of B44sr |
| 8 | FB35sr | FB28sr legs ∪ B44 pool, C 0.1 | ≥ FB28sr 0.952230 + 0.00002 |
| 9 | FB36sr | FB28's public legs + B44 pool (own legs swapped wholesale), C 0.1 | ≥ FB28sr + 0.00002 |
| 10 | FB38rm | rank mean of FB28sr and B44sr | below FB28sr (B44sr is the weaker parent) |

  - **GATE (Final A):** another floor replaces B44's pool only if its OOF is **≥ +0.00003** over 0.951831 *and* its public is ≥ 0.95212. Picking the best of six floors by OOF adds a little optimism, which is why the bar is 0.00003 and not 0.
  - **GATE (Final B):** FB35sr or FB36sr replaces FB28sr if its OOF is ≥ +0.00002 and its public is ≥ 0.95297.
  - Fallbacks: F4 · GL8 · NL7 · NL15. Script: `scripts/vm_nov22_chain.sh` (blends only).

### 2026-11-22 (b): why we dropped to rank 503 of 2,612. The board above ~0.9535 is public-steered.
- **The board (01:23Z):**
  - we are at 0.95298, rank 503;
  - 183 teams are at ≥ 0.955 and 4 at ≥ 0.957.
  - The most common scores are exactly the public chain files: 0.95527 (15 teams), 0.95504 (15), 0.95551 (12), 0.95547 (11). The crowd submits forks of the same public files.
- **How those files are made** (goodpjw2008 "Board Model + RealMLP" 0.95553, and the Areeb Ali, Malyshev Danil and Asterios Panoras notebooks):
  - Each of about 195 scored public files is one linear equation about the 60k hidden public labels.
  - A "board model" fitted on them forecasts a new file's public score, and each version steps the best file along forecast-positive directions by 1–4 points.
  - Most of these steps have no OOF reading.
- **Their own audit says it won't hold.** Asterios Panoras's "Will the top survive private?" replays each step on OOF rows:
  - the 0.95504 file is −37 points on OOF despite being +62 on public;
  - in their simulation a board-steered step reads +5.0 on public and 0.0 on private.
  - Public is 20% of the test set and private is 80%.
- **The honest ceiling:** nested-CV stacks stop at about **0.9526** (davutkursun "The 0.9526 Wall": 92 members 0.9526; goodpjw2008's 201-member stack 0.95257). davutkursun's CV-backed stack is about 0.9526 on public.
  - Ours: FB36sr nested 0.952293 (public tonight), FB28sr 0.95223 / 0.95298 public, Final A B46sr 0.951866.
  - Among CV-backed files we are near the front, and the gap to the crowd is mostly public-label fitting.
  - We expect a large shake-up on private. That is an estimate, not a measurement.
- **The real gap is about 0.0003 nested CV.** Members we lack that the 0.9526 stacks use: TabM, RealMLP and newer LM outputs (3 of davutkursun's first 10 forward picks are LMs; a TabM at 0.937 alone is pick 6).
  - davutkursun publishes `members.csv` and the OOF/test arrays on the same five folds.
  - **Next axis (proposed): ingest those members into `public_lib` and gate them by ADD/SWAP as usual.**
- **Q17 (for CP6):**
  - Recommendation: **both finals CV-backed**. Final A is our own models only (B44/B46 family); Final B adds public members (FB28/FB36 family).
  - The alternative is to spend Final B on a top-of-board file. Asterios's advice is "at most one, the best-supported, not the highest": goodpjw2008's step-E file, public 0.95487, OOF replay +9 points.
  - Sources: `kaggle kernels pull` of the five notebooks above (not committed).

### 2026-11-22 (c): GPU week Nov 21–27 = TF4, a second seed of our LM (user request: "train and bank some language models")
- **Why a seed and not a new LM variant:**
  - TF2 is our only proven LM recipe. TF3 (oversample + 6 epochs) and TF2b (6 epochs) both failed.
  - LM fold scores are noisy (TF2's folds span 0.9492–0.9543), so averaging two seeds should give a cleaner LM leg.
  - In the stack, B44's GBM seed copies added nothing (B52sr without them scored +0.00002 OOF). So TF4 is mainly tested as **an averaged leg (TF24rm = rank mean of TF2 and TF4)**, with separate legs as the control.
- **Cost:** 5 folds × ~3.3 h on a T4 = ~16.5 of the week's 30 h. Two kernels run at a time: folds 0+1, then 2+3, then 4, so the wall-clock time is about 10 h.
  - Everything runs from oci-free (`scripts/vm_tf4_chain.sh`): launch, poll, adopt, merge, blends, bank. Nothing waits on the laptop.
  - About 13 h remain for a decision after TF4.

| Tag | What | Twin | PREDICT |
|---|---|---|---|
| TF4f0–f4 | TF2's fold cfgs with `model_seed` 7 | TF2a / TF2af1–4 | each fold within ±0.001 of TF2's same fold. NOSUBMIT |
| TF4 | 5 folds merged | TF2 (seed) | OOF 0.9498–0.9506 (TF2 0.950255) |
| TF24rm | rank mean TF2 + TF4 | TF2 | OOF +0.0002–0.0006 over TF2 |
| B53sr | B44 pool with TF2 → TF24rm, C 0.1 | B44sr | OOF ≥ 0.951831 + 0.00003 |
| B54sr | B44 pool + TF4 as its own leg, C 0.1 | B53sr | OOF within 0.00002 of B53sr |
| FB39sr | FB36sr legs with TF2 → TF24rm, C 0.1 | FB36sr | OOF ≥ 0.952293 + 0.00002 |

  - **GATE:** TF24rm replaces TF2 in both finals' pools if B53sr and FB39sr each gain ≥ +0.00002 OOF and neither loses on public.
  - **Banking:** TF4, TF24rm, B53sr, B54sr and FB39sr are appended to the scheduler queue *behind* tonight's 10, so they go out on Nov 23 unless that night's plan reorders them.

### 2026-11-22 (d): the remaining GPU this week = DL1, a different LM (distilgpt2) (user request: "run something different for the LLM. Variety is good")
- **TF4 so far:** folds 0–3 = 0.948900 / 0.950181 / 0.955662 / f3 done; fold 4 is queued on Kaggle. The chain merges and banks it as planned.
- **What changes:** the backbone, `gpt2` (12 layers, 124M) → **`distilgpt2`** (6 layers, 82M; same tokenizer, same GPT-2 architecture, so no code change). Everything else is TF2's recipe: compact text-first, 3 epochs, frauds oversampled 3×, lr 1e-4, batch 128, 10 val / 4 test orders.
- **Why this variant:**
  - **Diversity, not strength.** A second seed of the same network (TF4) mostly re-draws noise. A different network pretrained on different text, distilled to half the depth, makes different mistakes, and errors that disagree are what a stack can use.
  - **The generator.** Step 0 showed the rows were sampled through the GPT-2 tokenizer (GReaT). The GReaT examples fine-tune `distilgpt2`, so this is the backbone the generator most plausibly was. We can't verify that; it's a reason to try, not a prediction.
  - **Cost.** Half the layers ≈ half the time per step, so 5 folds fit the ~13 h left this week; a different tokenizer (SmolLM, Pythia) would need code changes and a fresh untested path.
- **Its own replica.** TF2 starts from TFR (GPT-2 pre-trained on the 20k original rows). The distilled net can't load those weights, so **DTR** = TFR's cfg with the backbone swapped (30 epochs on the original rows, ~1.1 h).
- **Order and cost:** DTR (~1.1 h) → DL1f0 → fold-0 gate → f1–f4. About 1.7 h per fold if the halving holds, ~9.6 h total. Two kernels at a time; all driven from oci-free (`scripts/vm_dlm_chain.sh`). The chain waits for tf4f4 to leave Kaggle's queue before pushing code, because a queued kernel checks the code dataset's sha when it starts.

| Tag | What | Twin | PREDICT |
|---|---|---|---|
| DTR | TFR cfg, `backbone` distilgpt2 | TFR | replica loss within 0.1 of TFR's 1.79 at 30 ep. NOSUBMIT |
| DL1f0–f4 | TF2's fold cfgs, `backbone` distilgpt2 from DTR | TF2a / TF2af1–4 | fold 0 0.9470–0.9495 (TF2a 0.949226). NOSUBMIT |
| DL1 | 5 folds merged | TF2 (backbone) | OOF 0.9475–0.9500; rank corr with TF2 below TF4's |
| B55sr | B44 pool + DL1, C 0.1 | B44sr | OOF ≥ 0.951831 + 0.00003 |
| FB40sr | FB36sr legs + DL1, C 0.1 | FB36sr | OOF ≥ 0.952293 + 0.00002 |

  - **FOLD-0 GATE:** DL1f0 ≥ 0.9470 (TF1's fold 0). Below that, the chain stops after fold 1 (already running) and the rest of the quota is saved.
  - **GATE (adoption):** DL1 joins the Final A pool if B55sr gains ≥ +0.00003 OOF, and the Final B pool if FB40sr gains ≥ +0.00002; neither may lose on public. The solo score is not the test.
  - **Banking:** DL1, B55sr and FB40sr are appended to the queue behind TF4's five (expected ~03:30Z Nov 23, so they go out on Nov 23 or 24).

### 2026-11-23: Nov 22 scored (Final A → B46sr; Final B stays FB28sr); TF4 merged; DL1 fold 0 = TF2's; Nov 23 slate pre-registered
**Nov 22 results (gates from 2026-11-22):**

| Run | What | OOF | Public | Verdict |
|---|---|---|---|---|
| B46sr | own pool, floor 0.950 (35 legs) | 0.951866 (+0.000035) | **0.95213** | **PASS: new Final A** (by a hair) |
| B47sr | floor 0.9505 (22) | 0.951726 | 0.95205 | |
| B48sr | floor 0.9485 (49) | 0.951788 | 0.95204 | |
| B49sr | floor 0.948 (59) | 0.951756 | 0.95203 | |
| B50sr | B44 pool, C 0.3 | 0.951830 | 0.95216 | public-only; C stays 0.1 |
| B51sr | B44 pool, C 0.03 | 0.951796 | 0.95207 | |
| B52sr | B44 pool without seed copies | 0.951850 | 0.95212 | neutral |
| FB35sr | FB28 legs + B44 pool | 0.952273 | 0.95295 | FAIL |
| FB36sr | FB28 public legs + B44 pool | 0.952293 | 0.95295 | FAIL (needed ≥ 0.95297) |
| FB38rm | rank mean FB28sr + B44sr | 0.952196 | 0.95270 | FAIL |

- **What the floor bracket says:** OOF and public both peak at a floor of 0.949–0.950 and fall away on either side. Too few legs loses real signal; too many adds noise the stack partly fits. B46 vs B44 is a difference of five legs and +0.00001 public, so in practice it's a tie; the pre-registered rule picks B46sr. **The pool-breadth axis closes.**
- **Final B:** adding our pool to FB28's legs raises OOF (+0.00004–0.00006) but loses on public three times out of three (FB33, FB35, FB36). The public members already carry what our extra legs add, and the stack's extra weights cost more than they gain. Final B stays FB28sr.

**TF4 (TF2 at seed 7):** folds 0.948900 / 0.950181 / 0.955662 / 0.950282 / 0.945973, **OOF 0.950149** (predicted 0.9498–0.9506, held). The two-seed rank mean **TF24rm = 0.950458** (+0.000203, the bottom of the predicted +0.0002–0.0006). In the stacks: B53sr (B44 pool, TF2 → TF24rm) 0.951870 (+0.000039), FB39sr 0.952325 (+0.000032), B54sr (TF4 as a separate leg) 0.951861. Averaging the seeds first beats giving the stack two noisy copies, as with the boosters. Public is still pending for all of them.

**DL1 (distilgpt2):** DTR's replica loss is 1.838 (TFR 1.79; prediction held). **Fold 0 = 0.949159, level with TF2's 0.949226**, so the half-depth network loses nothing on its own. The gate passed and folds 1–4 are running (done ~05:30Z). Whether it brings anything *different* is the stack test below.

**Nov 23 slate, pre-registered.** TF24rm and DL1 are tested on the **actual finals' legs** (B46sr for A, FB28sr for B), not on B44/FB36. Two were built at 01:31Z, before this entry was committed; their OOF is reported with the PREDICT they were run under (in `--notes`):

| # | Tag | What | Twin | PREDICT (OOF) | Built |
|---|---|---|---|---|---|
| 1 | B53sr | B44 pool, TF2 → TF24rm | B44sr | ≥ +0.00003 | 0.951870 ✓ |
| 2 | FB41sr | FB28sr legs, TF2 → TF24rm | FB28sr | ≥ 0.952250 | 0.952279 ✓ |
| 3 | B56sr | B46sr legs, TF2 → TF24rm | B46sr | ≥ 0.951896 | 0.951905 ✓ |
| 4 | B55sr | B44 pool + DL1 | B44sr | ≥ 0.951861 | |
| 5 | FB42sr | FB28sr legs + DL1 | FB28sr | ≥ 0.952250 | |
| 6 | B57sr | B46 legs, TF24rm + DL1 | B56sr | ≥ B56sr + 0.00002 | |
| 7 | FB43sr | FB28 legs, TF24rm + DL1 | FB41sr | ≥ FB41sr + 0.00002 | |
| 8 | DL1 | distilgpt2 LM solo | TF2 | 0.9475–0.9500 | |
| 9 | FB39sr | FB36 legs, TF2 → TF24rm | FB36sr | ≥ +0.00002 | 0.952325 ✓ |
| 10 | TF24rm | two-seed LM solo | TF2 | | 0.950458 |

- **Behind them (fallbacks if DL1 doesn't merge by 22:30Z):** TF4, B54sr, FB40sr, F4, GL8, NL7, NL15.
- **GATES:**
  - **TF24rm** replaces TF2 in a final if that final's twin gains its OOF bar and doesn't lose on public: B56sr vs B46sr (0.95213) for A, FB41sr vs FB28sr (0.95297) for B.
  - **DL1** joins a final under the same rule: B57sr vs B56sr, FB43sr vs FB41sr (or B55sr/FB42sr if TF24rm fails).
- Built on oci-free by `scripts/vm_nov23_chain.sh`. It waits for the DL1 chain, then orders the queue.

### 2026-11-24: Nov 23 scored: DL1 is the biggest OOF step in a week and loses on public; the public board can't resolve it; Nov 24 slate pre-registered
**DL1 (distilgpt2 LM): OOF 0.950473**, above TF2 (0.950255) and above its predicted 0.9475–0.9500. Folds 0.949159 / 0.950696 / 0.955692 / 0.950418 / 0.946586; it beats TF2 on 3 of 5. Rank corr with TF2 is 0.9859 (TF4~TF2 0.9921), so it is both as strong and more different, which is what we wanted.

**Nov 23 results:**

| Run | What | OOF Δ vs twin | Public | Public Δ |
|---|---|---|---|---|
| B53sr | B44 pool, TF2 → TF24rm | +0.000039 | 0.95212 | 0 |
| B56sr | B46 legs, TF2 → TF24rm | +0.000039 | 0.95211 | −0.00002 |
| FB41sr | FB28 legs, TF2 → TF24rm | +0.000049 | 0.95296 | −0.00001 |
| FB39sr | FB36 legs, TF2 → TF24rm | +0.000032 | 0.95292 | −0.00003 |
| B55sr | B44 pool + DL1 | **+0.000142** | 0.95198 | −0.00014 |
| B57sr | B46 legs, TF24rm + DL1 | **+0.000119** | 0.95198 | −0.00013 |
| FB42sr | FB28 legs + DL1 | **+0.000133** | 0.95282 | −0.00015 |
| FB43sr | FB28 legs, TF24rm + DL1 | **+0.000104** | 0.95284 | −0.00012 |
| DL1 | solo vs TF2 | +0.000218 | 0.94983 | −0.00089 |
| TF24rm | solo vs TF2 | +0.000203 | 0.95067 | −0.00005 |

- **Pre-registered gates:** TF24rm loses on public by 0.00001–0.00002 in both finals, so it **fails as written**. DL1 loses by 0.00012–0.00015 in every blend, so it **fails as written**.
- **Is DL1's test file broken? No.** Rank corr DL1~TF2 is 0.9859 on OOF and 0.9899 on test; mean probability is 0.01737 on both; each fold's test predictions correlate with TF2's fold the same way (0.983–0.987).
- **How much can public resolve? (new instrument)** We drew 400 random 60k-row subsets of the OOF (the public board is 60k test rows) and measured the paired AUC difference of each twin pair:

| Pair | OOF Δ | sd on a 60k subset | Public Δ | z | P(Δ ≤ observed) |
|---|---|---|---|---|---|
| B57sr − B56sr | +0.000118 | 0.000184 | −0.00013 | −1.3 | 0.10 |
| B55sr − B44sr | +0.000142 | 0.000206 | −0.00014 | −1.4 | 0.10 |
| FB42sr − FB28sr | +0.000134 | 0.000190 | −0.00015 | −1.5 | 0.09 |
| FB43sr − FB41sr | +0.000104 | 0.000169 | −0.00012 | −1.3 | 0.11 |
| DL1 − TF2 | +0.000218 | 0.000625 | −0.00089 | −1.8 | 0.06 |
| B56sr − B46sr | +0.000039 | 0.000094 | −0.00002 | −0.6 | 0.24 |
| FB41sr − FB28sr | +0.000049 | 0.000088 | −0.00001 | −0.7 | 0.24 |

- **What this means:**
  - A 60k public sample cannot see a +0.0001 change between blends. The noise on the difference is about twice the effect.
  - The four DL1 blends share DL1's test predictions, so they are one draw, not four. That draw is about 1.4 sd unlucky (p ≈ 0.1). Every TF24rm reading is inside 0.7 sd.
  - On the full 700k OOF, the same paired sd is about 0.00005, so DL1's +0.00012–0.00014 is about 2.5 sd. The private board (240k rows, sd ≈ 0.00009) is closer to OOF than to public.
  - **Lesson for the gates:** "must not lose on public" is a fair veto only for changes much bigger than the 60k-subset sd. For blend changes below ~0.0002 it is a coin flip weighted by noise. Since the gates were pre-registered, both verdicts stand as FAIL here. **Whether to override them for the finals is a CP6 decision**: DL1 is the strongest OOF evidence we have, and it rests on OOF alone.

**Nov 24 slate, pre-registered.** How should the three LM legs enter each final? OOF decides; public on these is a sanity check, not a gate (sd 0.00009–0.0002, as above).

| # | Tag | What | Twin | PREDICT (OOF) |
|---|---|---|---|---|
| 1 | B58sr | B46 legs + DL1 | B46sr | ≥ +0.0001 |
| 2 | FB44sr | FB28 legs, TF1 → DL1 | FB28sr | ≥ +0.0001 |
| 3 | B59sr | B46 legs + TF4 + DL1 (three separate LMs) | B57sr | within 0.00002 |
| 4 | B60sr | B46 legs, TF2 → LM3rm (one averaged LM leg) | B57sr | below B57sr |
| 5 | FB45sr | FB28 legs, TF1 dropped, TF2 → TF24rm, + DL1 | FB43sr | within 0.00002 |
| 6 | FB46sr | FB28 legs + TF4 + DL1 | FB42sr | within 0.00002 |
| 7 | LM3rm | rank mean TF2 + TF4 + DL1, solo | TF24rm | ≥ 0.9507 |
| 8–10 | B54sr, TF4, FB40sr | banked from Nov 22–23 | | |

- **Mechanism being tested:** does the stack want DL1 as its own leg (B58/B59sr), or is the gain just LM averaging (B60sr)? If B60sr matches B57sr, averaging explains it; if it falls below, the stack is using DL1's different errors.
- Built on oci-free by `scripts/vm_nov24_chain.sh`.

### 2026-11-25: Nov 24 scored (the DL1 leg-shape slate)
| Run | OOF | Public | vs twin's public |
|---|---|---|---|
| B58sr (B46 + DL1) | 0.952018 | 0.95198 | −0.00015 vs B46sr |
| B59sr (three separate LMs) | 0.952022 | 0.95199 | |
| B60sr (one averaged LM leg) | 0.951998 | 0.95202 | |
| FB44sr (FB28, TF1 → DL1) | 0.952360 | 0.95278 | −0.00019 vs FB28sr |
| FB45sr | 0.952371 | 0.95278 | |
| FB46sr | 0.952378 | 0.95284 | |
| LM3rm (solo) | 0.950831 | 0.95068 | |
| TF4 (solo) | 0.950149 | 0.95039 | |
| B54sr | 0.951861 | 0.95211 | |
| FB40sr | 0.952400 | 0.95277 | |

- Every DL1 blend reads the same −0.00013 to −0.00019 again. These are the same DL1 test predictions on the same 60k public rows, so this is the Nov 23 draw read a second time, not new evidence. Diluting DL1 (B60sr, one averaged LM leg) loses less on public (0.95202), as a single shared draw predicts.

## Checkpoint 6 (2026-11-25): Phase 6 closed

**What Phase 6 set out to do (Nov 14–24):** make our own LM competitive with the public one, turn the blends into proper nested stacks, and settle the shape of both finals.

**What was done, and what it bought (OOF / public):**
| Lever | Result | Verdict |
|---|---|---|
| Fraud oversampling in the target-first LM (TF2) | TF1 0.948293 → **TF2 0.950255** / 0.95072 | the phase's biggest single-model step; TF3 (oversample + 6 epochs) and TF2b overfit or underperformed |
| Nested rank→logit stack (C 0.1) replacing rank means and climbs | Final A B11rm 0.951060 → B34sr 0.951626 | adopted; C 0.1 is OOF-best in every pool |
| Mixed refit (refit test files for GLM- and LM-initialised boosters only) | public +0.0001 to +0.0002 on the finals | adopted; mechanism unconfirmed |
| Quality pool (all own runs with OOF ≥ 0.949–0.950, stacked) | B34sr → **B46sr 0.951866 / 0.95213** | adopted; floor bracket closed the axis |
| Final B rebuilt on refit + C 0.1 | FB7sr 0.95273 → **FB28sr 0.952230 / 0.95297** | adopted; adding our wide pool to it fails on public |
| Second LM seed (TF4 → TF24rm) | +0.00004 OOF to each final; public −0.00001/−0.00002 | fails as pre-registered; it's noise either way |
| **Different LM backbone (DL1, distilgpt2)** | **0.950473** solo; **+0.00013–0.00015** OOF to each final; public −0.00013 to −0.00019 | fails as pre-registered; **decision D1 below** |
| TabPFN on key columns (Z2), lm-init boosters | fold-0 and Gate 2 failures | closed |

**Where the finals stand:**
- **Final A (ours only):** B46sr 0.951866 / 0.95213. With DL1, B58sr 0.952018 / 0.95198.
- **Final B (with public members):** FB28sr 0.952230 / 0.95297. With DL1, FB42sr 0.952363 / 0.95282.
- Since CP5: Final A +0.0008 OOF and +0.0012 public; Final B +0.0001 OOF (FB28; +0.00023 with DL1) and +0.0002 public.

**What was learned:**
1. **Variety beats repetition.** A second seed of the same LM bought +0.00004. A different, smaller backbone on the same recipe bought +0.00015 and is the best LM on its own. A stack needs errors that disagree; seeds mostly re-draw noise.
2. **The public board can't see a +0.0001 blend change.** On 60k rows, the paired difference between two twin blends has sd ≈ 0.00009–0.0002 (measured on OOF subsets, README 2026-11-24). Our "must not lose on public" veto was therefore a coin flip for every gate in the last three slates. Gates with a public veto should only be used where the expected change is several times that sd.
3. **Repeated public readings of the same leg aren't independent.** The eight DL1 blends share one test vector and one draw. CP5's "public resolution ~0.00004 between seeds" was right for near-identical files and wrong to generalise to new legs.
4. **Stack a quality-floored pool rather than hand-pick legs.** Fitting 35–40 weights at once found small signals that adding legs one at a time had rejected.
5. **The leaderboard above ~0.9535 is fitted to the public labels** (board models over ~195 scored files). The honest nested-CV wall is about 0.9526, and we are about 0.0002–0.0003 under it.

**Decisions for you:**
- **D1. Does DL1 go into the finals?**
  - The evidence: OOF +0.00013–0.00015 (about 2.5 sd on 700k rows); one public draw of −0.00015 (sd ≈ 0.00019). Weighting the two by their precision gives an expected private effect of about **+0.00012 ± 0.00005**. Private (240k rows) is drawn independently of public, so the bad public draw doesn't carry over.
  - **Recommendation: yes, in both finals** (Final A = B58sr, Final B = FB42sr or an equivalent DL1 variant).
  - The hedge: DL1 in Final A only, with FB28sr (best public) as Final B. That gives up about +0.0001 of expected private score in exchange for one final that's sure to look like the public board.
- **D2. Q17 (unchanged from Nov 22): both finals CV-backed.** The alternative is to spend Final B on a board-steered public file (goodpjw2008's step-E, 0.95487 public). Those files' own authors replay them as flat or negative on OOF.
- **D3. Phase 7 plan (below).**

**Phase 7 (proposed), Nov 25–30: finals.**
1. **Final B member refresh (Nov 25–26):** five public member libraries appeared Nov 20–24: xiffly (11 models), bizziberri (digit-TE trees + GLM), next2060 (GLM-boosted trees + RealMLP), megayak's RealMLP and updated LM. Audit → import → stack on FB28/FB42 legs. RealMLP and newer LMs are what the 0.9526 stacks have and we lack.
2. **GPU reset Nov 28:** DL2 = DL1 at seed 7 (5 folds, ~9 h, about 5.5 h wall time), then a DL1+DL2 average. Collected by Nov 29 12Z or it doesn't enter.
3. **CP7 (Nov 27):** freeze the finals shortlist, at most 3 per final, all already submitted.
4. **Nov 29:** `predict_private.py --write` for both picks.
5. **Nov 30:** select the two finals on Kaggle.
- **Slots:** 10 per night through Nov 30. They go to new-member stacks and the shortlist's sanity checks; no more sub-resolution blend twins.

### 2026-11-25 (b): Final B member refresh: 20 new public members; Nov 25 slate pre-registered
- **New libraries (Nov 20–24).** All are on our five folds; bizziberri and next2060 ship the fold column, which matches ours partition-for-partition.

| Dataset | Members imported (OOF ≥ 0.949) | Best |
|---|---|---|
| xiffly/s6e11-eleven-models-oof-0-951227 | 10 XGBoost/CatBoost on GPT-2 token keys ("token plan"), frequency blocks, a BPE posterior | `10_xgb_freq_block` **0.951118**, above our best single model (GB5 0.950776) |
| bizziberri/s6e11-digit-te-shallow-trees-oof | GLM, shallow LightGBM/XGBoost, GLM-boost ×2 | `glmboost` 0.950749 |
| next2060/s6e11-next2060-oof | GLM-boost, GLM-boost + pair keys, RealMLP (test = full-data refit for the GLM-boosts, as our mixed-refit rule) | `glmboost_pair` 0.950864 |
| megayak/s6e11-realmlp-member | RealMLP | `mlp` 0.950168 |
| alexchilton (refresh) | LightGBM boosted from the joint GLM | 0.950544 |

- **Excluded:** `P_megayak_lm`, the same OOF as our existing `P_megayak_megayak_lm` under a renamed file, with a test file on a rank scale (the Nov 10 hazard).
- **Tooling:**
  - `public_lib.py` now reads the wide `oof.csv`/`test.csv` layout and the margin `.npz` layout.
  - The audit ran in a scratch clone on the VM (`/data/kp_pub`), because the laptop ran out of memory and the audit must not dirty the main checkout before the cron.
  - The audit's other rows are unchanged; 196 of 250 kept.
- **Why it matters:** these are the families the 0.9526 stacks have and we lacked (RealMLP, token-key trees, more GLM-boosts). It's the one lever left with a plausible OOF size (+0.0001–0.0003).

| # | Tag | What | Twin | PREDICT (OOF) |
|---|---|---|---|---|
| 1 | FB48sr | FB28 legs + DL1 + 20 new | FB42sr | ≥ 0.952463 (+0.0001) |
| 2 | FB47sr | FB28 legs + 20 new | FB28sr | ≥ 0.952330 (+0.0001) |
| 3 | FB54sr | B58 legs (ours + DL1) + 20 new only | B58sr | between B58sr and FB48sr |
| 4 | FB49sr | FB28 legs + xiffly's 10 | FB28sr | ≥ +0.00005 |
| 5 | FB50sr | FB28 legs + 10 GLM-boost/RealMLP | FB28sr | ≥ +0.00005 |
| 6 | FB51sr | FB48 legs at C 0.3 | FB48sr | within 0.00003 |
| 7–10 | F4, GL8, NL7, NL15 | banked single models (OOF→LB calibration pairs) | | |

- **GATE (Final B).** Using the CP6 lesson, the bar is on OOF. A new stack replaces Final B's candidate if it gains **≥ +0.0001 OOF**. Public is used only as a veto against something broken: a drop below 0.9525. A +0.0001 change can't be read on 60k rows (paired sd ≈ 0.0002). *This changes the gate form from the last three slates, and it's written down before any of these runs exist.*
- Built on oci-free by `scripts/vm_nov25_chain.sh`.

### 2026-11-25 (c): Nov 25 slate built (01:00Z); one addition pre-registered
| Tag | OOF | vs twin | PREDICT | |
|---|---|---|---|---|
| FB48sr | **0.952419** | +0.000056 vs FB42sr | ≥ +0.0001 | missed |
| FB47sr | 0.952280 | +0.000050 vs FB28sr | ≥ +0.0001 | missed |
| FB50sr (+ GLM-boost/RealMLP 10) | 0.952298 | +0.000068 | ≥ +0.00005 | held |
| FB49sr (+ xiffly 10) | 0.952216 | −0.000014 | ≥ +0.00005 | **failed** |
| FB51sr (C 0.3) | 0.952392 | −0.000027 vs FB48sr | within 0.00003 | held |
| FB54sr (ours + DL1 + the 20 new) | 0.952201 | | between B58sr and FB48sr | held |

- **What this says:**
  - The new libraries are mostly redundant with the 60 public members we already had: +0.00005, not +0.0001.
  - **The GLM-boost/RealMLP half carries all of it.** xiffly's ten token-plan trees are strong alone (up to 0.9511) but correlated with each other and with our digit-key trees, so the stack spends weights on noise.
  - FB54sr shows that the 20 new members alone recover about two-thirds of what the old 60-member public pool adds to our models.
- **Gate:** no stack reaches +0.0001, so Final B's candidates stay FB28sr / FB42sr (D1).
- **Addition (pre-registered before it's built):** **FB55sr** = FB42sr legs + the 10 GLM-boost/RealMLP members. TWIN FB48sr (drop xiffly). PREDICT OOF ≥ FB48sr (0.952419). It takes NL15's slot.

### 2026-11-25 (d): ten more (user: "plan 10 more for tonight"); pre-registered before they're built
- **Test-file check on the 20 new members (done first).** For each member I compared:
  - its OOF rank correlation with FB28sr;
  - its test rank correlation with FB28sr.

  A broken or misaligned test file would show test ≪ OOF.
  - **Result:** every gap is within −0.0005 … +0.0057, so none is broken.
  - The GLM-boost members read *higher* on test (+0.003 to +0.005). That's expected, because their test files are full-data refits, which are smoother than fold models.
- **What's left to decide on Final B** is the shape of FB55sr, the best OOF so far:
  - its regularisation (C);
  - which of its 10 new members carry the gain;
  - whether one xiffly member helps where ten hurt;
  - a third LM leg.

  For Final A, the open question is whether B58sr's C is right now that it has DL1.
- **Gate:** unchanged from (b). A stack becomes a Final B candidate at **≥ +0.0001 OOF over FB42sr (≥ 0.952463)**. A run within 0.00003 of FB55sr counts as a *robustness* confirmation (same candidate). Public is a break-veto only (< 0.9525).

| # | Tag | What | Twin (one change) | PREDICT (OOF) |
|---|---|---|---|---|
| 1 | FB56sr | FB55 legs, C 0.03 | FB55sr: C 0.1 → 0.03 | within 0.00003 of FB55sr |
| 2 | FB57sr | FB55 legs, C 0.3 | FB55sr: C → 0.3 | within 0.00003 (FB51 lost 0.000027 at C 0.3) |
| 3 | FB58sr | FB42 legs + bizziberri's 5 | FB55sr minus the other 5 | ≥ FB42 + 0.00003 |
| 4 | FB59sr | FB42 legs + next2060's 3 + megayak RealMLP + alexchilton | FB55sr minus bizziberri's 5 | ≥ FB42 + 0.00003; the RealMLPs are the most diverse (ρ 0.975), so ≥ FB58sr |
| 5 | FB60sr | FB55 legs + xiffly_10 (the best xiffly, 0.951118) | FB55sr + 1 | within ±0.00002 (one member can't add the ten's noise, nor much signal) |
| 6 | FB61sr | FB55 legs + xiffly_09 (the CatBoost one, the only diverse xiffly, ρ 0.968) | FB55sr + 1 | ≥ FB55sr |
| 7 | FB62sr | FB55 legs + TF4 (three LM legs) | FB55sr + 1 | within 0.00002 (FB46sr: TF4 added ~0 on FB42) |
| 8 | FB64rm | rank mean of FB55sr and FB28sr | a hedge: averages two stacks' weight noise | between FB28sr and FB55sr |
| 9 | B61sr | B58sr legs, C 0.03 (Final A) | B58sr: C → 0.03 | within 0.00003 of B58sr 0.952018 |
| 10 | B62sr | B58sr legs, C 0.3 (Final A) | B58sr: C → 0.3 | within 0.00003 |

- **Tonight's order (rule set now):**
  1. FB55sr and FB48sr stay first.
  2. Then the new runs with OOF ≥ 0.952400 (Final B candidates need a public veto check before CP7, Nov 27).
  3. Then the rest of today's queue.

  The calibration singles (F4, GL8, NL7) and the diagnostic FB-stacks that don't fit roll to Nov 26. Built by `scripts/vm_nov25b_chain.sh`.

### 2026-11-25 (e): the ten built (15:47Z)
| Tag | OOF | vs twin | PREDICT | |
|---|---|---|---|---|
| FB56sr (C 0.03) | 0.952437 | −0.000005 vs FB55sr | within 0.00003 | held |
| FB57sr (C 0.3) | 0.952427 | −0.000015 | within 0.00003 | held |
| FB58sr (FB42 + bizziberri 5) | 0.952359 | −0.000004 vs FB42sr | ≥ +0.00003 | **failed** |
| FB59sr (FB42 + next2060 3 + megayak RealMLP + alexchilton) | **0.952442** | = FB55sr, 5 fewer legs | ≥ FB58sr | held |
| FB60sr (+ xiffly_10) | 0.952456 | +0.000014 | ±0.00002 | held |
| FB61sr (+ xiffly_09) | 0.952452 | +0.000010 | ≥ FB55sr | held |
| FB62sr (+ TF4) | **0.952457** | +0.000015 | ±0.00002 | held |
| FB64rm (FB55 ⊕ FB28 rank mean) | 0.952402 | between parents | between | held |
| B61sr (Final A, C 0.03) | 0.951972 | −0.000046 vs B58sr | within 0.00003 | **failed** |
| B62sr (Final A, C 0.3) | 0.952024 | +0.000006 | within 0.00003 | held |

- **What this says:**
  - **The Final B refresh's whole gain comes from five members:** next2060's GLM-boosts and RealMLP, megayak's RealMLP, and alexchilton's joint-boosted LightGBM. bizziberri's five add nothing, since they're near-copies of families we already had. So FB59sr is the same candidate as FB55sr with five fewer legs. Fewer legs means fewer weights fitted on the same OOF, so if anything it's slightly safer.
  - **Single additions are worth +0.00001–0.000015 each.** That's noise-sized (paired sd ≈ 0.00015), so none of them is a reason to change a final.
  - **C is flat between 0.1 and 0.3 for both finals; 0.03 costs Final A 0.00005.** The C 0.1 used everywhere stays.
- **Gate:** the best Final B OOF, FB62sr at 0.952457, is +0.000094 over FB42sr, just under +0.0001. No new Final B candidate yet. The shortlist for CP7 (Nov 27) will be FB28sr / FB42sr / FB59sr.
- **Tonight (dry run 10/10):** FB55sr, FB48sr, FB62sr, FB60sr, FB61sr, FB59sr, FB56sr, FB57sr, FB64rm, FB50sr. These are public break-veto checks on every FB55-family file.
- **Nov 26:** FB47sr, FB54sr, FB51sr, FB49sr, FB58sr, B61sr, B62sr, F4, GL8, NL7 (NL15 is 11th).

### 2026-11-26: Nov 25 scored; ten more pre-registered (user: "collect run results, plan 10 more submissions for tonight")
| Tag | OOF | Public | DL1? |
|---|---|---|---|
| FB28sr (Final B) | 0.952230 | 0.95297 | no |
| **FB50sr** (FB28 + GLM-boost/RealMLP 10) | 0.952298 | **0.95307** (best public) | no |
| FB64rm (FB55 ⊕ FB28 rank mean) | 0.952402 | 0.95301 | half |
| FB56sr / FB61sr / FB62sr | 0.952437 / 0.952452 / 0.952457 | 0.95296 | yes |
| FB55sr | 0.952442 | 0.95294 | yes |
| FB57sr / FB48sr / FB60sr / FB59sr | 0.952427 / 0.952419 / 0.952456 / 0.952442 | 0.95290 / 0.95289 / 0.95288 / 0.95287 | yes |

- **Veto:** all ten are ≥ 0.95287, so none is broken.
- **What this says:**
  - The refresh members are also up on public: FB28sr → FB50sr is +0.00007 OOF and +0.00010 public. Both instruments agree.
  - **DL1 reads −0.00013 on public again:** FB50sr 0.95307 → FB55sr 0.95294. It's the same shared test vector as Nov 23–24, so it's the same draw, not new evidence (CP6 D1 stands as written). The FB64rm half-DL1 hedge lands halfway (0.95301), which is what a real or a noise offset both predict.
  - The spread among the DL1 variants (0.95287–0.95296) is ±0.00005, which is public noise on near-identical files.
- **What's left:** D1 (DL1 in or out) is yours. So tonight builds the best file *for each answer*, on two bases (the 10 GLM-boost/RealMLP members, or the lean 5 that carry the gain), and tests whether the three small extras (TF4, xiffly_10, xiffly_09; +0.00001–0.000015 each alone) add up when combined.
- **Gate:** unchanged. A Final B candidate needs ≥ +0.0001 OOF over its own-DL1-status twin:
  - with DL1: over FB42sr, i.e. ≥ 0.952463;
  - without DL1: over FB28sr, i.e. ≥ 0.952330.

  Public is a break-veto (< 0.9525).

| # | Tag | What | Twin | PREDICT (OOF) |
|---|---|---|---|---|
| 1 | FB65sr | FB28 legs + the key 5 (no DL1) | FB50sr (−bizziberri 5) | within 0.00002 of FB50sr (as FB59 = FB55) |
| 2 | FB66sr | FB65 + TF4 + xiffly_10 + xiffly_09 | FB65sr + extras | +0.00002–0.00004 |
| 3 | FB70sr | FB50 legs + the three extras (no DL1) | FB50sr + extras | +0.00002–0.00004 → ≥ 0.952330, the no-DL1 gate |
| 4 | FB69sr | FB55 legs + the three extras (DL1) | FB55sr + extras | +0.00002–0.00004 → 0.95246–0.95248, at the DL1 gate |
| 5 | FB71sr | FB59 legs + the three extras (lean, DL1) | FB59sr + extras | ≈ FB69sr |
| 6 | FB74sr | FB28 legs + the three extras only | FB28sr + extras | +0.00002–0.00004 (do the extras need the new members?) |
| 7 | FB72rm | rank mean FB50sr ⊕ FB55sr (a half-DL1 hedge on the new base) | | between them |
| 8 | FB73rm | rank mean FB70sr ⊕ FB69sr (the same hedge with extras) | | between them |
| 9 | B63sr | B46 legs + TF4 (Final A, no-DL1 branch) | B46sr | within 0.00002 |
| 10 | B64rm | rank mean B46sr ⊕ B58sr (Final A half-DL1 hedge) | | between them |

- **Why combine the extras:** each one alone is under the noise floor. If their gains are independent, three of them add up to about the gate size. That's a fair, pre-registered question, *not* a search: the set is fixed now, before seeing any of its OOFs.
- **Tonight's order:** the ten above, in table order. The queued Nov 26 slate (FB47/54/51/49/58sr, B61/62sr, F4, GL8, NL7) rolls to Nov 27. Built by `scripts/vm_nov26_chain.sh`.

### 2026-11-26 (b): the ten built (19:49Z)
| Tag | OOF | vs twin | PREDICT | Gate (+0.0001 over own-DL1 twin) |
|---|---|---|---|---|
| FB65sr (FB28 + key 5) | 0.952301 | +0.000003 vs FB50sr | within 0.00002 | held |
| FB66sr (FB65 + 3 extras) | 0.952367 | +0.000066 | +0.00002–0.00004 | exceeded prediction; **PASS** (+0.000137 vs FB28sr) |
| **FB70sr** (FB50 + 3 extras, no DL1) | **0.952367** | +0.000069 | +0.00002–0.00004 | exceeded prediction; **PASS** |
| **FB69sr** (FB55 + 3 extras, DL1) | **0.952476** | +0.000034 | 0.95246–0.95248 | held; **PASS** (+0.000113 vs FB42sr) |
| FB71sr (FB59 + 3 extras, lean DL1) | 0.952475 | +0.000033 | ≈ FB69sr | held; **PASS** |
| FB74sr (FB28 + 3 extras) | 0.952304 | +0.000074 vs FB28sr | +0.00002–0.00004 | exceeded prediction |
| FB72rm / FB73rm (half-DL1 hedges) | 0.952415 / 0.952456 | between parents | between | held |
| B63sr (B46 + TF4, Final A no-DL1) | 0.951897 | +0.000031 | within 0.00002 | slightly over |
| B64rm (B46 ⊕ B58 rank mean) | 0.951997 | between | between | held |

- **What this says:**
  - **The three small extras do add up, and more without DL1 than with it:** +0.00007 without DL1, +0.00003 with it. TF4 is a GPT-2 LM, so it overlaps with DL1: once DL1 is in, the second LM has less new to offer. That's the same "variety beats seeds" lesson as CP6.
  - **Both D1 branches now have a gate-passing Final B candidate.** It's the first time since FB28sr:
    - without DL1: **FB70sr** 0.952367 (or FB66sr, the same OOF with 5 fewer legs);
    - with DL1: **FB69sr** 0.952476 (or the lean FB71sr, 0.952475).
- **Honest caveat:** these steps were chosen across several slates by OOF (FB28 → FB50/55 → FB69/70). Every stack is nested, so each OOF is honest for its own weights. But picking the best of many honest numbers still flatters the winner by roughly the paired sd / √(effective tries): about +0.00003–0.00005 here. So read FB69sr as "≈ +0.00007 real over FB42sr", still a gain, not a +0.0001 one.
- **Tonight (dry run 10/10):** the ten above, in table order. They are public break-veto checks for every candidate on the CP7 shortlist.
- **Nov 27:** FB47/54/51/49/58sr, B61/62sr, F4, GL8, NL7 (NL15 is 11th).

### 2026-11-28: Nov 26–27 scored; 57 new public members; Nov 28 slate pre-registered (user: "plan and submit 10 more tonight")
**Nov 26 slate (public):**

| Tag | OOF | Public |
|---|---|---|
| FB65sr (FB28 + key 5, no DL1) | 0.952301 | 0.95301 |
| FB70sr (no DL1 + extras) | 0.952367 | 0.95300 |
| FB72rm (FB50 ⊕ FB55) | 0.952415 | **0.95304** |
| FB73rm | 0.952456 | 0.95298 |
| FB66sr | 0.952367 | 0.95295 |
| FB69sr (DL1 + extras) | 0.952476 | 0.95291 |
| FB74sr | 0.952304 | 0.95290 |
| FB71sr | 0.952475 | 0.95284 |
| B63sr (B46 + TF4) | 0.951897 | 0.95211 |
| B64rm | 0.951997 | 0.95209 |

**Nov 27 (the rolled diagnostic slate):**
- FB47sr 0.95299, FB49sr 0.95289, FB58sr 0.95289, FB51sr 0.95284, FB54sr 0.95253;
- B62sr 0.95202, B61sr 0.95192;
- F4 0.95048, NL7 0.94997, GL8 0.94962.

- **Veto:** nothing is broken.
- **The extras read −0.00003 to −0.00007 on public**, and DL1 −0.00009 again. Both are single shared draws (same test vectors), inside public noise for files this close. The OOF gate stands.
- **57 new public members (Nov 28 audit, on the VM clone).** Four libraries we had never audited:

| Library | Kept | What | Best solo |
|---|---|---|---|
| busyaprime/s6e11-33-own-members | 32 | GLM-start boosters, shallow digit GBDTs, one-hot GLMs, EBMs, TabM, RealMLP; 52 columns in one array | 0.951085 (GLM-start LightGBM) |
| wenimohamed/…-bpe-realmlp-tabm-oof-pack | 6 | BPE-token CatBoost, LightGBM, GLM, RealMLP, TabM | 0.950931 |
| dimitriostsiakoulias/…-stack-oof-test-predictions | 16 | MSTE-encoded LightGBM, XGBoost, RealMLP, TabM, FM, GLM | 0.949845 |
| dariushafshar/s6e11-gpu-oof-members | 3 | digit transformer, target-first LM, CatBoost | 0.946592 |

- **Tooling:** `public_lib.py` now reads a column-stacked `oof.npy`/`test.npy` with a `manifest.csv` of names (busyaprime). Each column's audited AUC matches the owner's manifest to 6 decimals, so the column order is right. The near-copy filter dropped 20 of busyaprime's 52.
- **Import hygiene:** `import` on the clone also pulled in 114 *older* members that earlier imports had left out on purpose (quality filters). Only the 57 from the four new libraries were committed; the others' preds dirs stay on disk, unreferenced.
- **Test-file rule (pre-registered):** the chain first runs the Nov 25 check against FB28sr, computing ρ_test − ρ_OOF for each new member. Any member below **−0.01** is dropped from every stack below.
- **Gate (moved up to the current candidates):**
  - DL1 branch: ≥ +0.0001 over FB69sr, i.e. **≥ 0.952576**;
  - no-DL1 branch: ≥ +0.0001 over FB70sr, i.e. **≥ 0.952467**.

  Public stays a break-veto (< 0.9525).
- **Expected size:** on Nov 25, 20 new members gave +0.00005–0.00008, and the gain sat in the GLM-boost/RealMLP families. busyaprime's GLM-start boosters and the two RealMLP/TabM libraries are the same families again, so I expect less, not more: +0.00002–0.00006.

| # | Tag | What | PREDICT (OOF) |
|---|---|---|---|
| 1 | FB75sr | FB69 legs + all new (DL1) | +0.00002–0.00006 over FB69sr |
| 2 | FB76sr | FB70 legs + all new (no DL1) | +0.00002–0.00006 over FB70sr |
| 3 | FB77sr | FB69 + busyaprime | largest single group |
| 4 | FB78sr | FB69 + wenimohamed | ≥ 0 |
| 5 | FB79sr | FB69 + dimitriostsiakoulias | ≥ 0 |
| 6 | FB80sr | FB69 + dariushafshar | ≈ 0 (weak solos; digit transformer and LM overlap ours) |
| 7 | FB81sr | FB69 + only the groups that add ≥ +0.00002 alone (rule fixed now) | ≥ FB75sr |
| 8 | FB82sr | FB70 + the same groups | ≥ FB76sr |
| 9 | FB83rm | rank mean FB81sr ⊕ FB82sr (half-DL1 hedge) | between |
| 10 | FB84sr | FB75 legs at C 0.03 (about 145 legs: more regularisation) | within 0.00003 of FB75sr |

- If the group rule picks all four groups (= FB75/76) or exactly one (= FB77–80), FB81/82 aren't built and the next queued run takes the slot.
- **Tonight's order:** 1, 2, 7, 8, 9, 3, 4, 5, 6, 10. Built by `scripts/vm_nov28_chain.sh`.

### 2026-11-28 (b): Nov 28 slate built (01:33Z); leak check against the original dataset
| Tag | OOF | vs twin | PREDICT | |
|---|---|---|---|---|
| FB75sr (FB69 + all 57) | 0.952424 | −0.000052 vs FB69sr | +0.00002–0.00006 | **failed** |
| FB76sr (FB70 + all 57) | 0.952326 | −0.000041 vs FB70sr | +0.00002–0.00006 | **failed** |
| FB77sr (+ busyaprime) | 0.952439 | −0.000037 | largest group | **failed** |
| FB78sr (+ wenimohamed) | 0.952462 | −0.000014 | ≥ 0 | **failed** |
| FB79sr (+ dimitriostsiakoulias) | 0.952482 | +0.000006 | ≥ 0 | held (noise) |
| FB80sr (+ dariushafshar) | 0.952469 | −0.000007 | ≈ 0 | held |
| FB84sr (FB75 at C 0.03) | 0.952453 | +0.000029 vs FB75sr | within 0.00003 | held |
| FB81sr–FB83rm | not built | no group ≥ +0.00002 (the pre-registered rule) | | |

- **What this says:** at ~145 legs the stack starts to overfit. It fits more weights than the extra members carry information, and stronger regularisation (C 0.03) recovers only half the loss. The Nov 25 refresh got the useful families in already; these libraries are near-variants of them.
- **The Final B member refresh is closed.** The candidates stay FB69sr (DL1) and FB70sr (no DL1).
- **Tonight:** FB75sr, FB76sr, FB77sr, FB78sr, FB79sr, FB80sr, FB84sr, then the auto-fill NL15, B22cl, LT1. All are calibration/veto points; none is a candidate.

**Leak check (user: "check for a leak in the original dataset"; `scripts/leak_check_original.py`, run on the VM):**
- *Why:* the public board's top jumped to 0.9605–0.9705 on Nov 26–28, about 0.017 above every CV-backed stack. A copy leak (competition rows duplicated from the 20k-row original, with its labels) is the one honest mechanism that could do that.
- **Exact copies:** **0** of 699,960 train and 0 of 299,984 test rows match an original row on all 24 shared features. 0 test rows duplicate a train row, and there are 0 duplicate rows within train.
- **Value copies:** single values *are* copied:
  - 97% of `amount_usd`, 85% of `account_balance_usd` and 99.5% of the distance/hours values occur in the original;
  - but pairs almost never come from the same original row: amount+balance 0.016% of train, against 97% × 85% if rows were copied;
  - the copied value's original label predicts nothing: AUC 0.498–0.522 per column, and 0.49–0.55 on pair hits.

  So the generator samples each column from the original's values independently. That's the known value-lookup signal (hours TE +0.0008, already in the base since T5), not a row copy.
- **Add test:** nudging FB69sr's OOF by the original label on pair-hit rows gives 0.952476 → 0.952476 / 0.952475 / 0.952465 for w = 0.01 / 0.05 / 0.2. Nothing.
- **Conclusion:** there's **no leak from the original dataset.** The 0.96–0.97 public scores aren't explained by the data. The likely cause remains fitting to the public labels (the board-model approach), which the private board doesn't reward.

### 2026-11-30: Nov 28 scored; Nov 29's slots went unused; final-day slate pre-registered (user: "plan and submit 10 more tonight. I will choose the final two tomorrow.")
**Nov 29 was lost.** Its 23:15Z cron found an empty queue: auto-fill stops 2 days before the deadline, and nothing was banked for Nov 29. That's 10 slots gone, a breach of "bank before any pause".

**Nov 28 scored:**

| Run | What | OOF | Public |
|---|---|---|---|
| FB69sr | CV-best (DL1) | 0.952476 | 0.95291 |
| FB75sr | FB69 + 57 new members | 0.952424 | **0.95312** |
| FB84sr | FB75 at C 0.03 | 0.952453 | 0.95316 |
| FB77/78/79/80sr | FB69 + one library each | 0.952439 / 0.952462 / 0.952482 / 0.952469 | 0.95300 / 0.95301 / 0.95303 / 0.95290 |
| FB70sr | CV-best (no DL1) | 0.952367 | 0.95300 |
| FB76sr | FB70 + 57 new members | 0.952326 | **0.95321** (best public yet) |
| B22cl / NL15 / LT1 | calibration | 0.951618 / 0.950544 / 0.941123 | 0.95176 / 0.94986 / 0.94548 |

**The puzzle.** Adding the 57 members moves OOF *down* (−0.00004 to −0.00005) and public *up* (+0.00021) on both branches. Two explanations:
- **(a) Too many legs.** The members carry real signal, but at ~145 legs the stack's weights overfit. FB84 (C 0.03) recovering half of the OOF loss supports this.
- **(b) Board fitting.** Some of the members were tuned on the public LB, so their test predictions fit the public labels better than their OOF shows.

Under (a), compressing the members into a few averaged legs should recover OOF *and* keep the public gain. Under (b), public would rise while OOF stays flat or falls.

**Final-day slate.** Built on oci-free and submitted right away, so the scores are in before finals are picked. Gate: ≥ +0.0001 OOF over the twin. Public is a veto only. Each library's kept members are rank-averaged into one leg (`FLIB*rm`, NOSUBMIT).

| # | Tag | Change vs twin | PREDICT |
|---|---|---|---|
| 1 | FB85sr | FB69 legs + 4 library-mean legs (twin FB75sr: 57 legs → 4) | OOF ≥ FB69sr (0.952476); (a) if public ≈ FB75's |
| 2 | FB86sr | FB70 legs + the same 4 (twin FB76sr) | OOF ≥ FB70sr (0.952367) |
| 3 | FB87sr | FB69 legs + 1 mean leg of all 57 (twin FB85sr: 4 → 1) | within 0.00002 of FB85sr |
| 4 | FB88sr | FB75 legs at C 0.01 (twin FB84sr: C 0.03 → 0.01) | OOF ≥ FB84sr; if it passes FB69sr, (a) holds |
| 5 | FB89sr | FB76 legs at C 0.03 (twin FB76sr) | +0.00002–0.00004 over FB76sr |
| 6 | FB90rm | rank mean FB69sr + FB70sr: a half-DL1 hedge for Final B | OOF between the two |
| 7 | B65rm | rank mean B46sr + B58sr: a half-DL1 hedge for Final A | OOF between the two |
| 8 | FB91rm | rank mean FB69sr + FB76sr: CV-best + public-best hedge | OOF between the two |
| 9 | FB92sr | FB69 legs + wenimohamed + dimitriostsiakoulias (twin FB79sr: + weni) | ≈ FB79sr |
| 10 | FB93sr | FB70 legs + dimitriostsiakoulias (no-DL1 twin of FB79sr) | ≥ FB70sr |

**Results (submitted 01:16Z Nov 30):**

| Tag | OOF | vs twin | Public |
|---|---|---|---|
| FB85sr (FB69 + 4 library means) | 0.952460 | −0.000016 vs FB69sr | 0.95290 |
| FB86sr (FB70 + 4 library means) | 0.952350 | −0.000017 vs FB70sr | 0.95299 |
| FB87sr (FB69 + 1 all-new mean) | 0.952472 | −0.000004 | 0.95291 |
| FB88sr (FB75 at C 0.01) | 0.952448 | −0.000005 vs FB84sr | 0.95314 |
| FB89sr (FB76 at C 0.03) | 0.952350 | +0.000024 vs FB76sr | **0.95325** (best public) |
| FB90rm (FB69 ⊕ FB70) | 0.952456 | between | 0.95298 |
| B65rm (B46 ⊕ B58) | 0.951997 | between | 0.95209 |
| **FB91rm (FB69 ⊕ FB76)** | **0.952484** | +0.000008 vs FB69sr (best Final B OOF) | **0.95310** |
| FB92sr (FB69 + weni + dimi) | 0.952481 | = FB79sr | 0.95312 |
| FB93sr (FB70 + dimi) | 0.952375 | +0.000008 vs FB70sr | 0.95311 |

**What we learned.**
- **Explanation (a), "too many legs", is refuted.** Averaging the members into 1 or 4 legs removes the public gain completely: FB85, FB86 and FB87 all score their twins' public, ±0.00001.
- **The public gain comes from a few individual members carrying their own stack weight.** dimitriostsiakoulias alone gives +0.00012 (FB79). With wenimohamed, +0.00021 (FB92), at zero OOF change.
- **Explanation (b) fits:** those members' *test* files score better than their *OOF* files would predict. There are two ways that happens, and they're opposite for private:
  - **Benign: a full-data refit for test.** The notebook writes test predictions from a model trained on all of train, while its OOF comes from fold models. Test is stronger, and that **carries to private**.
  - **Bad: board tuning.** The notebook's settings were chosen on the public LB, which **won't carry to private**.
  - Our data can't tell these apart.
- **Hedge.** FB91rm takes half of each side and loses nothing on OOF: 0.952484, the best of the contest. It also gets most of the public gain (0.95310). If the gain is real, it keeps about half of it; if it's board-fit, OOF says it costs nothing.
- **No run passes the +0.0001 gate.** The OOF wall is ~0.95248.

### 2026-12-01: Contest close
- **Final: private 0.94894, rank 552 / 3,769** (public 0.95325, rank 778). The private winner scored 0.95019.
- Finals weren't selected on Kaggle, so it auto-picked the top-2 public files, FB89sr and FB76sr. The plan of record, FB91rm + B58sr, would have scored 0.94907. Our best submitted file was FB13sr / FB15rm at 0.94938.
- Private scores for all 276 submissions are in `experiments/private_scores.csv` (`scripts/collect_private.py`).
- **Post-mortem:** see **WRITEUP.md**.
  - Two public-led choices each cost ~0.0003 private: dropping the public LM members (Nov 17), and raising the stack's C from 0.01 to 0.1 (Nov 20). Stronger shrinkage won in every C twin on private.
  - Public-only gains (mixed refit, the 57 Nov 28 members) were null on private.
  - DL1 added +0.0002 private, as OOF said.
  - The public top (0.989) was fitted to the public labels.
- The repo is made public at the close (standing decision §5.1).
