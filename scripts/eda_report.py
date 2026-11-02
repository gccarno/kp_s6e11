#!/usr/bin/env python
"""Small EDA aggregates for the dashboard's EDA tab -> reports/eda.json. Read-only on data/.

    python scripts/eda_report.py

Generic over dataset.py's column lists (S6E10's version was hard-wired to flight_distance /
ratings / delays). Contents: data facts; positive rate by every categorical and every
low-cardinality numeric; quantile-binned rate for every high-cardinality numeric; train vs
original rates; residual chi2/df per column at A0 and at the ledger champion (when they exist).
"""
import json, sys
from pathlib import Path

import numpy as np
import pandas as pd
from sklearn.isotonic import IsotonicRegression

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT / "src"), str(ROOT / "scripts")]
from dataset import RAW_CAT, RAW_NUM, load_competition, load_origin  # noqa: E402
from residual_lookup import PAIRS, chi2_df  # noqa: E402

OUT = ROOT / "reports" / "eda.json"
LOWCARD = 64          # numerics with <= this many values are shown per value
N_BINS = 40


def rate_by(key, y, min_n=1):
    g = pd.DataFrame({"k": key, "y": y}).groupby("k", observed=True)["y"].agg(["size", "mean"])
    g = g[g["size"] >= min_n]
    return {"x": [str(i) if not isinstance(i, (int, np.integer, float)) else float(i) for i in g.index],
            "n": g["size"].astype(int).tolist(), "rate": g["mean"].round(5).tolist()}


def binned(s, y):
    q = pd.qcut(s, N_BINS, duplicates="drop")
    g = pd.DataFrame({"b": q, "v": s, "y": y}).groupby("b", observed=True).agg(
        x=("v", "median"), n=("y", "size"), rate=("y", "mean"))
    return {"x": g.x.round(4).tolist(), "n": g.n.astype(int).tolist(), "rate": g.rate.round(5).tolist()}


def champion_oof():
    """(champion_tag, {tag: oof}) for A0 and the ledger CHAMPION, or (None, {}) early on."""
    try:
        runs = pd.read_csv(ROOT / "experiments/runs.csv").set_index("run_tag")
        led = pd.read_csv(ROOT / "experiments/ledger.csv", dtype=str)
        champ = led.loc[led.verdict == "CHAMPION", "run_tag"].iloc[0]
    except (FileNotFoundError, IndexError, KeyError, pd.errors.EmptyDataError):
        return None, {}
    out = {}
    for tag in dict.fromkeys(["A0", champ]):
        d = ROOT / runs.loc[tag, "preds_dir"]
        f = d / "oof_proba_lgb.csv" if (d / "oof_proba_lgb.csv").exists() else next(d.glob("oof_proba_*.csv"))
        out[tag] = pd.read_csv(f).iloc[:, -1].to_numpy(np.float64)
    return champ, out


def main():
    tr, te, _, y = load_competition()
    og, oy = load_origin()
    y = np.asarray(y, dtype=np.float64)
    oyy = np.asarray(oy, dtype=np.float64)
    feats = RAW_NUM + RAW_CAT
    e = {"facts": {
        "train_rows": len(tr), "test_rows": len(te), "original_rows": len(og),
        "pos_rate_train": round(float(y.mean()), 6), "pos_rate_original": round(float(oyy.mean()), 6),
        "cardinality": {c: int(tr[c].nunique()) for c in feats},
        "nan": {c: int(tr[c].isna().sum()) for c in feats if tr[c].isna().any()},
        "unseen_in_test": {c: int((~te[c].isin(set(tr[c]))).sum()) for c in feats},
    }}
    low = [c for c in RAW_NUM if tr[c].nunique() <= LOWCARD]
    high = [c for c in RAW_NUM if c not in low]
    e["cats"] = {c: rate_by(tr[c], y) for c in RAW_CAT + low}
    e["original_cats"] = {c: rate_by(og[c], oyy) for c in RAW_CAT + low}
    e["numeric_binned"] = {c: binned(tr[c], y) for c in high}

    champ, oofs = champion_oof()
    if oofs:
        keys = [[c] for c in feats] + [list(p) for p in PAIRS]
        chi = {"keys": [" x ".join(k) for k in keys], "models": {}, "champion": champ}
        for tag, p in oofs.items():
            if tag != "A0":
                # A rank-mean champion: map ranks to probabilities with an in-sample isotonic
                # fit on the OOF (slightly optimistic -- a diagnostic, not a score).
                p = IsotonicRegression(out_of_bounds="clip").fit(p, y).predict(p)
            p = np.clip(p, 1e-6, 1 - 1e-6)
            r, v = y - p, p * (1 - p)
            vals = []
            for k in keys:
                key = tr[k[0]].map(str)
                for c in k[1:]:
                    key = key + "|" + tr[c].map(str)
                vals.append(round(chi2_df(key.to_numpy(), r, v, 30)[1], 3))
            chi["models"][tag] = vals
        e["chi2"] = chi

    OUT.parent.mkdir(exist_ok=True)
    OUT.write_text(json.dumps(e, separators=(",", ":")), encoding="utf-8")
    f = e["facts"]
    print(f"wrote {OUT.relative_to(ROOT)} ({OUT.stat().st_size // 1024} KB); champion {champ}")
    print(f"rows {f['train_rows']}/{f['test_rows']}  pos {f['pos_rate_train']} (orig {f['pos_rate_original']})")


if __name__ == "__main__":
    main()
