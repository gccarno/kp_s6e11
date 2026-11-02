#!/usr/bin/env python3
"""Commit a PREDICTED private score for the final picks BEFORE the reveal.

S6E9 and S6E10 both skipped this, so neither contest could check its own instrument. The
estimate is deliberately simple and is written down, dated, before the deadline:

    predicted private = OOF + offset,  offset = median(public - OOF) over paired runs

The offset is a property of the split (playbook section 4), so the public offset is only a
proxy; the S6E10 private-minus-OOF offset (+0.00046) is printed as a cross-contest prior.
The spread shown is the IQR of the paired offsets, i.e. how much the proxy itself moves.

    python scripts/predict_private.py FINAL_A_TAG FINAL_B_TAG            # print
    python scripts/predict_private.py FINAL_A_TAG FINAL_B_TAG --write    # append to README section 8
"""
import argparse, sys
from datetime import datetime, timezone
from pathlib import Path

import numpy as np
import pandas as pd

REPO_ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(REPO_ROOT / "src"))
sys.path.insert(0, str(REPO_ROOT / "scripts"))
from config import RUNS_CSV  # noqa: E402

PRIOR_OFFSET_S6E10 = 0.00046     # private - OOF over S6E10's scored runs


def estimate(runs, keys):
    runs = runs.copy()
    runs["public_lb_score"] = pd.to_numeric(runs["public_lb_score"], errors="coerce")
    runs["final_oof_auc"] = pd.to_numeric(runs["final_oof_auc"], errors="coerce")
    paired = runs.dropna(subset=["final_oof_auc", "public_lb_score"])
    if len(paired) < 5:
        raise SystemExit(f"only {len(paired)} paired runs; need >= 5 for an offset")
    off = (paired.public_lb_score - paired.final_oof_auc).to_numpy()
    med, q1, q3 = float(np.median(off)), *np.percentile(off, [25, 75])
    out = []
    for k in keys:
        hit = runs[(runs.run_id == k) | (runs.run_tag == k)]
        if len(hit) != 1:
            raise SystemExit(f"{k!r} matches {len(hit)} runs")
        r = hit.iloc[0]
        out.append({"run_id": r.run_id, "run_tag": r.run_tag, "oof": r.final_oof_auc,
                    "public": r.public_lb_score, "pred_private": r.final_oof_auc + med,
                    "pred_private_prior": r.final_oof_auc + PRIOR_OFFSET_S6E10})
    return out, med, (q1, q3), len(paired)


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("runs", nargs="+")
    ap.add_argument("--write", action="store_true")
    a = ap.parse_args()
    out, med, (q1, q3), n = estimate(pd.read_csv(RUNS_CSV), a.runs)
    now = datetime.now(timezone.utc).strftime("%Y-%m-%d %H:%MZ")
    lines = [f"### Predicted private scores (committed {now}, before the reveal)", "",
             f"Offset = median(public - OOF) over {n} paired runs = {med:+.5f} "
             f"(IQR {q1:+.5f} .. {q3:+.5f}); S6E10 prior offset {PRIOR_OFFSET_S6E10:+.5f}.", "",
             "| Run | OOF | Public | Predicted private | With S6E10 prior |",
             "|---|---|---|---|---|"]
    for o in out:
        lines.append(f"| {o['run_tag']} ({o['run_id']}) | {o['oof']:.5f} | {o['public']} | "
                     f"{o['pred_private']:.5f} | {o['pred_private_prior']:.5f} |")
    text = "\n".join(lines) + "\n"
    print(text)
    if a.write:
        with (REPO_ROOT / "README.md").open("a", encoding="utf-8") as f:
            f.write("\n" + text)
        print("appended to README.md -- commit it now, before the deadline.")


if __name__ == "__main__":
    main()
