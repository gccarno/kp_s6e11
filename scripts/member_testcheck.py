#!/usr/bin/env python3
"""Per-member test-file check (README 2026-11-25 (d)): rank correlation with a reference run on OOF vs on test.
A broken or misaligned test file shows rho_test << rho_oof.  Usage: member_testcheck.py <ref> <member>..."""
import sys; sys.path.insert(0,'scripts')
import numpy as np, blend
from scipy.stats import spearmanr
from sklearn.metrics import roc_auc_score
ids,y=blend.truth()
ref=sys.argv[1]; _,_,ro,_,_,rt=blend.leg(ref)
for k in sys.argv[2:]:
    _,_,o,_,_,t=blend.leg(k)
    so=spearmanr(o,ro)[0]; st=spearmanr(t,rt)[0]
    print(f"{k:60s} auc {roc_auc_score(y,o):.6f}  rho_oof {so:.4f}  rho_test {st:.4f}  gap {st-so:+.4f}  test_mean {t.mean():.4f} oof_mean {o.mean():.4f}")
