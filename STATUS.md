# STATUS — S6E11 (credit-card fraud, ROC AUC)

**Updated 2026-11-04 · Phase 2 closure (Checkpoint 2 held open) · deadline 2026-11-30 23:59 UTC (26 days)**

| | |
|---|---|
| Best OOF | **DG4** 0.94916: N3c + digit features of amount, balance, distance, merchant_risk |
| Best public | T10 0.94889 · N3c 0.94862 (T5 family public is flat at 0.9485–0.9489) |
| Champion (by strict gate) | T5 0.94818 (4 leaves + hours TE), public 0.94859 |
| Gate 1 | **+0.0007 OOF, FROZEN** (30 pairs: slope 0.885, σ 0.00062) |
| Instrument | seed SD 0.0002 · public paired SD 0.00079: public can't resolve < 0.0008 |
| Tonight | VM queue DG4, DG1, then auto-fill |

## Phase 2 closure so far
- **The residual loop on N3c** is clean on raw values. The digit keys were not clean (z 14–16). DG4 absorbs them (z → ~3) for +0.00034 OOF.
- **Public confirmation:** the A0 → T5 step transferred (+0.0036 OOF → +0.0031 public). The last ~0.0006 OOF (age TE, 3 leaves) is invisible on public, since its noise is larger than the effect. That's OOF-only evidence, though replicated.

## Waiting on the user (Checkpoint 2)
1. **Adopt sub-gate but replicated gains** (age TE ×4, 3 leaves ×3, digits ×1) for a base of DG4? Or keep T5, the last base that passed the gate on its own?
2. Approve **Phase 3: diversity** (CatBoost/XGBoost/MLP on the adopted base, then blending).

## Open items
- Dashboard: https://claude.ai/artifact/AK3ntv2PnY1a4YkYEEWMfV
