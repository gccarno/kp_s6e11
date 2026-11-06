"""Join per-fold kernel runs (cfg only_folds) into ONE archived run.

The text LLM legs cost hours per fold on a T4, so each fold runs in its own kernel with
{"only_folds": [k]}. Each part's OOF covers only its folds (NaN elsewhere) and its test
prediction averages only its fold models. This script checks that the parts' folds are
disjoint and together cover every row, then writes
    oof  = each row's proba from the part that held that row out
    test = mean over parts, weighted by how many folds each part ran
as a normal archive (oof_proba_<learner>.csv, test_proba_<learner>.csv, submission.csv)
plus a runs.csv row, so blend.py / compare_oof.py treat it like any other run.

    python scripts/merge_folds.py --tag T1 --parts T1f0 T1f1 T1f2 T1f3 T1f4 \
        --description "T1: ..." --notes "..."
"""
import argparse, json, sys, uuid
from datetime import datetime, timezone
from pathlib import Path

import numpy as np
import pandas as pd
from sklearn.metrics import roc_auc_score

sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))
import runlog  # noqa: E402
from config import ID, TARGET, PREDS_DIR, REPO_ROOT, N_FOLDS, target_to_int  # noqa: E402


def load_part(key):
    hit = [r for r in runlog.read_rows() if key in (r["run_id"], r.get("run_tag", ""))]
    if len(hit) != 1:
        raise SystemExit(f"{key!r} matches {len(hit)} runs")
    r = hit[0]
    d = REPO_ROOT / r["preds_dir"]
    (oof_f,), (te_f,) = sorted(d.glob("oof_proba_*.csv")), sorted(d.glob("test_proba_*.csv"))
    return r, pd.read_csv(oof_f), pd.read_csv(te_f), oof_f.stem.removeprefix("oof_proba_")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--tag", required=True)
    ap.add_argument("--parts", nargs="+", required=True)
    ap.add_argument("--description", required=True)
    ap.add_argument("--notes", default="")
    a = ap.parse_args()
    runlog.check_tag_free(a.tag)

    parts = [load_part(k) for k in a.parts]
    learner = {p[3] for p in parts}
    if len(learner) != 1:
        raise SystemExit(f"parts mix learners {learner}")
    learner = learner.pop()
    base = parts[0][1]
    ids = base[ID].to_numpy()
    oof = np.full(len(base), np.nan)
    fold = np.full(len(base), -1, dtype=np.int8)
    test, w_sum, runtime, fold_aucs = 0.0, 0, 0.0, {}
    tr = pd.read_csv(REPO_ROOT / "data" / "train.csv", usecols=[ID, TARGET])
    assert (tr[ID].to_numpy() == ids).all(), "OOF ids not aligned to train.csv"
    y = np.asarray(target_to_int(tr[TARGET]))
    for r, o, t, _ in parts:
        assert (o[ID].to_numpy() == ids).all(), f"{r['run_tag']}: OOF ids differ"
        got = o["fold"].to_numpy()
        mine = np.unique(got[got >= 0])
        if (fold[got >= 0] >= 0).any():
            raise SystemExit(f"{r['run_tag']}: folds {mine.tolist()} overlap an earlier part")
        sel = got >= 0
        oof[sel], fold[sel] = o["proba"].to_numpy()[sel], got[sel]
        test = test + t["proba"].to_numpy() * len(mine)
        w_sum += len(mine)
        runtime += float(r.get("notebook_runtime_sec") or 0)
        for f in mine:
            fold_aucs[int(f)] = roc_auc_score(y[got == f], o["proba"].to_numpy()[got == f])
    if (fold < 0).any() or w_sum != N_FOLDS:
        raise SystemExit(f"parts cover folds {sorted(fold_aucs)} ({(fold < 0).sum()} rows uncovered)")
    test = test / w_sum
    final = roc_auc_score(y, oof)

    run_id = uuid.uuid4().hex[:8]
    out = PREDS_DIR / run_id
    out.mkdir(parents=True)
    pd.DataFrame({ID: ids, "fold": fold, "proba": oof}).to_csv(out / f"oof_proba_{learner}.csv", index=False)
    pd.DataFrame({ID: parts[0][2][ID], "proba": test}).to_csv(out / f"test_proba_{learner}.csv", index=False)
    pd.DataFrame({ID: parts[0][2][ID], TARGET: test}).to_csv(out / "submission.csv", index=False)
    (out / "manifest.json").write_text(json.dumps(
        {"method": "merge_folds", "parts": {r["run_tag"]: r["run_id"] for r, *_ in parts}}, indent=2),
        encoding="utf-8")

    git = lambda *x: __import__("subprocess").run(["git", *x], capture_output=True, text=True,
                                                  cwd=REPO_ROOT).stdout.strip()
    fa = [round(fold_aucs[f], 6) for f in sorted(fold_aucs)]
    metrics = {"run_tag": a.tag, "learner": learner, f"{learner}_oof_auc": round(final, 6),
               "final_oof_auc": round(final, 6), "fold_auc_mean": round(float(np.mean(fa)), 6),
               "fold_auc_std": round(float(np.std(fa)), 6), "fold_aucs": fa, "n_folds": N_FOLDS,
               "sample_frac": 1.0, "notebook_runtime_sec": round(runtime, 1),
               "engineered": [r["run_tag"] for r, *_ in parts]}
    row = runlog.build_row(
        metrics, run_id=run_id, timestamp_utc=datetime.now(timezone.utc).isoformat(timespec="seconds"),
        git_commit=git("rev-parse", "HEAD"), git_dirty=bool(git("status", "--porcelain")),
        kernel_ref="merge_folds", kernel_version="", description=a.description,
        public_lb_score="", private_lb_score="", submission_msg="",
        preds_dir=out.relative_to(REPO_ROOT).as_posix(), notes=a.notes)
    runlog.append_run_row(row)
    print(f"{a.tag} -> {run_id}: {len(parts)} parts, OOF {final:.6f}  folds {fa}")


if __name__ == "__main__":
    main()
