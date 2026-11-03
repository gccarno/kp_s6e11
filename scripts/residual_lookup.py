#!/usr/bin/env python3
"""Residual lookup test: does a run's OOF still miss value-specific signal in some column?

For each key (a column, or a pair of columns), group the OOF residuals r = y - p by the key's
value and compare their per-group means with what calibrated noise allows:

    chi2 = sum_g (sum_{i in g} r_i)^2 / sum_{i in g} p_i (1 - p_i),   df = number of groups

chi2/df near 1 means the model has already used the column's values. Well above 1 means
the values carry label information the model misses: it's a lookup the model can't see.
Read the z column, not the ratio alone: under noise chi2/df has SD sqrt(2/df), so 1.44 over
1850 groups is z=13 (S6E11 T5, hours_since_last_txn, +0.0008 when target-encoded) while
1.03 over 43 groups is nothing.
Groups with fewer than --min-n rows are skipped. This is the CONDITIONED test, so it asks
about what is left after the model, not about raw variance (the T20 lesson, README
Phase 3).

    python scripts/residual_lookup.py experiments/preds/<run_id> [--min-n 30]
    python scripts/residual_lookup.py <preds> --keys amount_usd*merchant_category,FLAGS

--keys replaces the default key list: comma-separated keys, components joined by '*'.
FLAGS stands for the full 6-flag tuple as one key.
"""
import argparse, sys
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(REPO_ROOT / "src"))
import numpy as np, pandas as pd  # noqa: E402
from dataset import FLAGS, RAW_CAT, RAW_NUM, load_competition  # noqa: E402

# Default pairs: every high-cardinality numeric x every categorical. Phase 2 extends this
# once the per-column test points at a candidate key.
HICARD = ["amount_usd", "account_balance_usd", "distance_from_home_km", "hours_since_last_txn"]
PAIRS = [(k, c) for k in HICARD for c in RAW_CAT]


def chi2_df(key, r, v, min_n):
    d = pd.DataFrame({"k": key, "r": r, "v": v})
    g = d.groupby("k", observed=True).agg(n=("r", "size"), s=("r", "sum"), var=("v", "sum"))
    g = g[g["n"] >= min_n]
    if len(g) == 0:
        return 0, float("nan")
    return len(g), float((g["s"] ** 2 / g["var"]).sum() / len(g))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("preds_dir")
    ap.add_argument("--min-n", type=int, default=30)
    ap.add_argument("--keys", default=None, help="custom keys, e.g. amount_usd*channel,FLAGS")
    a = ap.parse_args()
    tr, _, _, y = load_competition()
    oof = pd.read_csv(Path(a.preds_dir) / "oof_proba_lgb.csv") if \
        (Path(a.preds_dir) / "oof_proba_lgb.csv").exists() else \
        pd.read_csv(next(Path(a.preds_dir).glob("oof_proba_*.csv")))
    p = np.clip(oof.iloc[:, -1].to_numpy(np.float64), 1e-6, 1 - 1e-6)
    assert len(p) == len(y), (len(p), len(y))
    r, v = y - p, p * (1 - p)
    print(f"{a.preds_dir}: residual chi2/df by key (groups with n>={a.min_n})")
    if a.keys:
        keys = [[c for part in k.split("*") for c in (FLAGS if part == "FLAGS" else [part])]
                for k in a.keys.split(",")]
        names = [k.replace("*", " x ") for k in a.keys.split(",")]
    else:
        keys = [[c] for c in RAW_NUM + RAW_CAT] + [list(pr) for pr in PAIRS]
        names = [" x ".join(k) for k in keys]
    rows = []
    for name, cols in zip(names, keys):
        key = tr[cols[0]].map(str)
        for c in cols[1:]:
            key = key + "|" + tr[c].map(str)
        rows.append((name, *chi2_df(key.to_numpy(), r, v, a.min_n)))
    for name, n, x in sorted(rows, key=lambda t: -np.nan_to_num(t[2])):
        z = (x - 1) / np.sqrt(2 / n) if n else np.nan   # chi2/df under H0 has SD sqrt(2/df)
        print(f"  {name:<34} groups {n:>6}  chi2/df {x:6.2f}  z {z:6.1f}")


if __name__ == "__main__":
    main()
