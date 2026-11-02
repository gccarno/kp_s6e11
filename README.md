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
| Seed-noise floor (\|OOF(A0) − OOF(A0s)\|) | TBD | Phase 1 |
| Paired dAUC SD, seed-twin pair | TBD | `split_resolution.py` |
| OOF→public slope, residual σ | TBD | `oof_lb_fit.py` (≥ 10 pairs) |
| **SHIPPING GATE** (σ ÷ slope) | TBD — frozen at Checkpoint 1 | |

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
