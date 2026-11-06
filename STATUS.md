# STATUS — S6E11 (credit-card fraud, ROC AUC)

**Updated 2026-11-06 · Phase 3 (diversity) + GPU track · deadline 2026-11-30 23:59 UTC (24 days)**

| | |
|---|---|
| Champion / base | **DG4**: 3 leaves, hours + age TE, digit features. OOF 3-seed mean 0.94920, public mean 0.94893 |
| Hedge | T5: OOF 0.94818, public 0.94859 |
| Gate 1 | +0.0007 OOF, frozen · Gate 2 (blend ADD) decides every Phase 3 leg |
| Pool so far | DG4 · Z1 TabPFN-3.5 0.94809 · X2 XGB 0.94777 · K2 Cat 0.94749 · M1 MLP 0.94683 → rank mean 0.94916, logit stack 0.94934 |
| GPU now (2/2 slots) | **LT1f0, LT1f1**: LLM + text, target last, from the R0 replica; folds 0 and 1, ≤ 4 h each |
| GPU this week | ~16.5 h used + ≤ 8 h running ≈ 24.5 of ~30 h |

## What's new (Nov 6)
- **L1 (LLM + tabular embeddings): OOF 0.9173. Fails Gate 2** (ADD −0.0015; stack weight ≈ 0). The embed mode is closed.
- **R0 replica is done:** GPT-2 trained for 50 epochs on the 20k original rows (5.4 h). The loss was flat after about 5 epochs. Its weights now seed the text legs.
- **The text_last cuts are built:**
  - one kernel per fold (`only_folds` + `merge_folds.py`);
  - a last-token-only LM head;
  - starting from the R0 weights;
  - test scored with 1 order per fold.
  - The default pipeline path is checked bit-identical.

## Next
- Collect LT1f0/f1 (`collect_run.py --adopt`, same cfg) and read their fold AUCs against DG4's on the same folds.
- Week 2 GPU: LT1 folds 2–4, then merge → Gate 2. Then text_first from R0.
- Bank tonight's slots (scheduler at 23:15 UTC), then `submit_run.py --fill-missing`.

## Open items
- Dashboard: https://claude.ai/artifact/AK3ntv2PnY1a4YkYEEWMfV
