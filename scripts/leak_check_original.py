#!/usr/bin/env python3
"""Leak check (README 2026-11-28 (b)): do train/test rows copy rows of the original dataset (or each other),
and does a copied row's original label carry information beyond our OOF?  Read-only; prints a report."""
import sys
import numpy as np, pandas as pd
from sklearn.metrics import roc_auc_score
sys.path.insert(0, "scripts"); import blend

D = "data/"
tr = pd.read_csv(D + "train.csv"); te = pd.read_csv(D + "test.csv")
og = pd.read_csv(D + "original/credit_card_fraud_2026.csv")
T = "is_fraud"
feats = [c for c in tr.columns if c not in ("id", T) and c in og.columns]
print("shared feature columns:", len(feats), "| original-only:", [c for c in og.columns if c not in tr.columns])
print("rows: train", len(tr), "test", len(te), "original", len(og), "| fraud rate train %.4f original %.4f" % (tr[T].mean(), og[T].mean()))

def key(df, cols):
    return pd.util.hash_pandas_object(df[cols].astype(str), index=False)

def report(name, cols):
    ko, kt, ks = key(og, cols), key(tr, cols), key(te, cols)
    lab = pd.Series(og[T].values, index=ko).groupby(level=0).mean()      # original label per key
    m_tr = kt.isin(lab.index); m_te = ks.isin(lab.index)
    line = f"[{name}] keys {len(cols)} cols | train hits {m_tr.sum():7d} ({m_tr.mean():.4%}) | test hits {m_te.sum():7d} ({m_te.mean():.4%})"
    if m_tr.sum() > 50:
        ol = kt[m_tr].map(lab).values; y = tr.loc[m_tr.values, T].values
        agree = ((ol >= 0.5) == y).mean()
        auc = roc_auc_score(y, ol) if 0 < y.sum() < len(y) and len(np.unique(ol)) > 1 else float("nan")
        line += f" | on hits: fraud {y.mean():.4f}, original-label AUC {auc:.4f}, agree {agree:.4f}"
    print(line)
    return m_tr.values, kt.map(lab).values

# 1) exact copies of an original row (all shared features)
report("original exact", feats)
# 2) exact copies within the competition data (test row == train row)
kt, ks = key(tr, feats), key(te, feats)
dup_tt = ks.isin(set(kt)); print(f"[train<->test exact] test rows identical to a train row: {dup_tt.sum()} ({dup_tt.mean():.4%})")
g = pd.Series(tr[T].values, index=kt).groupby(level=0).agg(["mean", "size"]); g = g[g["size"] > 1]
print(f"[train<->train exact] duplicate keys {len(g)}, rows {int(g['size'].sum())}, label-pure share {((g['mean']==0)|(g['mean']==1)).mean():.4f}")
# 3) high-precision continuous columns, singly and in pairs
num = [c for c in ("amount_usd", "account_balance_usd", "distance_from_home_km", "hours_since_last_txn") if c in feats]
for c in num:
    report(f"original {c}", [c])
for i in range(len(num)):
    for j in range(i + 1, len(num)):
        report(f"original {num[i]}+{num[j]}", [num[i], num[j]])
# 4) does the original label add to our best OOF on the rows that hit? (paired: OOF alone vs OOF + label nudge)
best = sys.argv[1] if len(sys.argv) > 1 else "FB69sr"
_, _, oof, _, _, _ = blend.leg(best)
ids, y = blend.truth()
assert (tr["id"].values == ids).all()
m, ol = report("original amount+balance (for the add test)", ["amount_usd", "account_balance_usd"])
if m.sum() > 50:
    r = pd.Series(oof).rank(pct=True).values
    base = roc_auc_score(y, r)
    for w in (0.01, 0.05, 0.2):
        s = r.copy(); s[m] = s[m] + w * (ol[m] - 0.5); print(f"  {best} OOF {base:.6f} -> with original-label nudge w={w}: {roc_auc_score(y, s):.6f}")
    print(f"  {best} AUC on hit rows only: {roc_auc_score(y[m], r[m]):.6f}  vs original label on them: {roc_auc_score(y[m], ol[m]):.6f}")
