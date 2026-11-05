# STATUS — S6E11 (credit-card fraud, ROC AUC)

**Updated 2026-11-05 · Phase 2 closure (Checkpoint 2 held open) + GPU track started · deadline 2026-11-30 23:59 UTC (25 days)**

| | |
|---|---|
| Best OOF | **DG4** family, 3-seed mean 0.94920: N3c + digit features |
| Best public | T10 0.94889 · N3c 0.94862 (T5 family public is flat at 0.9485–0.9489) |
| Champion (by strict gate) | T5 0.94818 (4 leaves + hours TE), public 0.94859 |
| Gate 1 | **+0.0007 OOF, FROZEN** (30 pairs: slope 0.885, σ 0.00062) |
| Instrument | seed SD 0.0002 · public paired SD 0.00079: public can't resolve < 0.0008 |
| Tonight (23:15 UTC) | public A/B: DG4, DG1, DG4s1, DG4s2, T5D, then auto-fill |
| GPU track | **Z1 TabPFN-3.5** (full context) running on a Kaggle T4, ~9 h; Z0s smoke OK |

## What's new
- **The data is GPT-2/GReaT generated** (`scripts/great_fingerprint.py`). Train writes 3-digit balances as two GPT-2 tokens, which the original never does. So the target-first LLM from the S6E10 winner is likely our strongest single model.
- **Plan amended:** a GPU track runs alongside the CPU phases so no weekly quota is wasted. The order is TabPFN-3.5 → LLM + embeddings → LLM text target-last → LLM text target-first.
- **Batch 8:** the DG4 seeds agree (spread 0.00006). T5D shows digits add +0.0004 on T5 too, below the gate but replicated.

## Waiting on the user (Checkpoint 2)
1. **Base: DG4 or T5?** Tonight's public A/B feeds this decision. The decision rule was pre-registered in README §8.
2. Approve **Phase 3: diversity** on the CPU track (CatBoost/XGBoost/MLP on the adopted base).

## Open items
- Collect Z1 with `collect_run.py --adopt` when it completes. Its watcher was stopped for laptop memory; the kernel itself is unaffected.
- Dashboard: https://claude.ai/artifact/AK3ntv2PnY1a4YkYEEWMfV
