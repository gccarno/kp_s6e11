#!/usr/bin/env python3
"""Public OOF/test libraries as pseudo-runs, for Final B only (README Checkpoint 4, Phase 5).

Carried from S6E10 Checkpoint 4: public OOF/test pairs may enter Final B, fold-aligned and with a
manifest. Final A stays ours-only. Every public member becomes an ordinary archived run
(learner "public", tag P_<owner>_<name>, notes NOSUBMIT PUBLIC), so blend.py works on it
unchanged and the nightly scheduler never submits it on its own.

    python scripts/public_lib.py fetch <owner>/<s6e11-oof-dataset> ...
    python scripts/public_lib.py audit            # -> experiments/public_manifest.csv
    python scripts/public_lib.py import [--min-auc 0.949] [--tags P_a P_b]
                                                  # kept members -> runs.csv + preds + ledger

Downloads are untrusted data: each dataset gets its own directory under data/public/, .npy
files load with allow_pickle=False, and nothing in them is executed.

Layouts recognised (Nov 10, from the eleven libraries then public), per dataset directory:
  oof_<n>.npy + test_<n>.npy | pred_<n>.npy          <n>_oof.npy + <n>_test | _full | _preds .npy
  oof.npy + test.npy (named after the dataset)       [pair_]oof_<n>.csv + [pair_]test_<n>.csv
  <n>.npz holding `oof` and `test` or `fold_test` (folds x rows, averaged)
A CSV or .npz that ships ids is checked against our id order (and re-ordered when it is a
permutation). A JSON manifest keyed by member name with a "name" field supplies readable names.

The audit, per OOF/test pair:
  - shape config.N_TRAIN / N_TEST and finite values; logits and probabilities both work, since
    every blend here is rank-based;
  - solo OOF AUC and per-fold AUC on our frozen folds. An honest, aligned OOF has fold AUCs
    inside our legs' spread;
  - LEAK when solo OOF > LEAK_AUC, set per contest just above the best honest member
    known (S6E10: 0.9625), so a single member that high is fitting its own validation rows;
  - META when the name says stack, blend, ensemble, anchor, twin or submission: a
    meta-model refit over other members is not a member, and stacking it double-counts;
  - near-copy clusters: rank correlation > 0.999 with a stronger member already kept
    (S6E10: 181 of 340 public OOFs in one library were near-copies).
A dataset that ships its fold file (train_ids_folds.csv, folds.csv, fold_ids.npy) is checked
partition-for-partition against ours.
"""
import argparse, hashlib, json, re, subprocess, sys
from datetime import datetime, timezone
from pathlib import Path

import numpy as np
import pandas as pd
from scipy.stats import rankdata

REPO_ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(REPO_ROOT / "src"))
sys.path.insert(0, str(REPO_ROOT / "scripts"))
from config import ID, N_TEST, N_TRAIN, PREDS_DIR, TARGET, target_to_int  # noqa: E402
import runlog  # noqa: E402

PUB = REPO_ROOT / "data" / "public"
MANIFEST = REPO_ROOT / "experiments" / "public_manifest.csv"
LEDGER = REPO_ROOT / "experiments" / "ledger.csv"
# N_TRAIN / N_TEST come from config.py
LEAK_AUC = 0.953       # S6E11 (Nov 8): just above the best honest singles (DK1 0.9505, public GLM-boost 0.9511)
DUP_RHO = 0.999
META = re.compile(r"stack|blend|ens(emble)?\b|anchor|twin|submission|meta|hill", re.I)
# Known blend outputs re-hosted under member-like names: {(dataset, member_name), ...}.
# (S6E10 example: a library's "nj_01" was another author's blend.)
META_NAMES = {
    # Nov 13: the dataset README calls these a "12-Stream Logistic Meta-Stack", an LLM log-odds
    # fusion of megayak + masaya, and a hand-weighted de-dilution tuned on the full OOF. The
    # weights are not nested, so the OOF is optimistic, and the inputs are already pool members.
    ("amanatar/s6e11-sovereign-oof-test-and-orthogonal-vault", n)
    for n in ("sovereign_dediluted_0952572", "newton_cholesky_12stream",
              "trigen_native_logodds_hybrid", "s24_chimera_bpe_synergy")
}
REF_TAG = "A0"         # any archived full base run: gives the frozen folds and id orders


def folds_ids():
    """Our frozen fold array and the train/test id orders, from an archived base run."""
    ref = next(r for r in runlog.read_rows() if r.get("run_tag") == REF_TAG)
    d = REPO_ROOT / ref["preds_dir"]
    o = pd.read_csv(next(d.glob("oof_proba_*.csv")))
    t = pd.read_csv(next(d.glob("test_proba_*.csv")))
    tr = pd.read_csv(REPO_ROOT / "data" / "train.csv", usecols=[ID, TARGET])
    assert (o["id"].to_numpy() == tr[ID].to_numpy()).all()
    return o["fold"].to_numpy(), tr[ID].to_numpy(), t["id"].to_numpy(), \
        target_to_int(tr[TARGET]).astype(np.int8)


def auc(s, y):
    r = rankdata(s)
    pos = y == 1
    n1, n0 = pos.sum(), (~pos).sum()
    return float((r[pos].sum() - n1 * (n1 + 1) / 2) / (n1 * n0))


def cmd_fetch(datasets):
    for ds in datasets:
        out = PUB / ds.replace("/", "__")
        out.mkdir(parents=True, exist_ok=True)
        r = subprocess.run(["kaggle", "datasets", "download", ds, "-p", str(out), "--unzip", "-q"])
        if r.returncode != 0:
            if not any(out.iterdir()):
                out.rmdir()
            print(f"{ds}: download FAILED (exit {r.returncode}), skipped")
            continue
        print(f"{ds}: {len(list(out.iterdir()))} files -> {out.relative_to(REPO_ROOT)}")


REF = re.compile(r"^(.*\.(?:npz|csv|npy)):([^:\\/]+)$")   # "file.npz:key" / "file.csv:column" / "file.npy:<col>"
TEST_SUFFIX = ("test", "full", "preds")                 # <n>_oof.npy pairs with the first that exists
FOLD_FILES = ("train_ids_folds.csv", "folds.csv", "fold_ids.npy", "oof.csv")   # oof.csv: wide layout with id + fold (Nov 25)


def split_ref(ref):
    m = REF.match(str(ref))
    return (m.group(1), m.group(2)) if m else (str(ref), "")


def labels(d):
    """{member name: readable name} from a JSON manifest shaped {name: {"name": ...}}."""
    out = {}
    for j in sorted(d.glob("*.json")):
        try:
            m = json.loads(j.read_text(encoding="utf-8"))
        except (ValueError, OSError):
            continue
        if isinstance(m, dict):
            out.update({k: str(v["name"]) for k, v in m.items()
                        if isinstance(v, dict) and isinstance(v.get("name"), str)})
    return out


def csv_col(path):
    """The one prediction column of a CSV member (not the id, not a fold column)."""
    cols = [c for c in pd.read_csv(path, nrows=0).columns if c.lower() not in ("id", "fold")]
    return cols[0] if len(cols) == 1 else None


def members():
    """(dataset dir, name, oof ref, test ref, label) for every recognised OOF/test pair.
    A ref is a .npy path, "file.npz:key" or "file.csv:column"; test ref None when missing."""
    for d in sorted(p for p in PUB.iterdir() if p.is_dir()):
        lab = labels(d)
        slug = re.sub(r"^s6e11-|^ps-?s6e11-", "", d.name.split("__", 1)[-1])
        for o in sorted(d.rglob("*.npy")):
            st = o.stem
            if st == "oof" and (d / "manifest.csv").exists() and (d / "test.npy").exists():
                # Column-stacked library (Nov 28, busyaprime): oof.npy (rows x K) + test.npy with
                # manifest.csv naming the K columns in order. Each column is one member.
                names = pd.read_csv(d / "manifest.csv")["name"].tolist()
                k = np.load(o, mmap_mode="r", allow_pickle=False).shape
                if len(k) == 2 and k[1] == len(names) > 2:
                    for j, nm in enumerate(names):
                        yield d, nm, f"{o}:{j}", f"{d / 'test.npy'}:{j}", lab.get(nm, "")
                    continue
                name, tests = slug, ["test"]
            elif st == "oof":
                name, tests = slug, ["test"]
            elif st.startswith("oof_"):
                name = st[4:]
                tests = [f"test_{name}", f"pred_{name}"]
            elif st.endswith("_oof"):
                name = st[:-4]
                tests = [f"{name}_{x}" for x in TEST_SUFFIX]
            elif st.endswith("_oof_5fold"):     # goodpjw2008 LM seeds (Nov 12)
                name = st[:-10]
                tests = [f"{name}_test_5fold", f"{name}_test_f0"]   # f0 = fold-0 model only
            else:
                continue
            t = next((o.with_name(x + ".npy") for x in tests
                      if o.with_name(x + ".npy").exists()), None)
            yield d, name, o, t, lab.get(name, "")
        # Wide CSV pair (Nov 25: bizziberri, next2060): oof.csv = id, fold, target, one column per
        # model; test.csv = id + the same columns. A `<col>_refit3` test column (a full-data refit
        # of a GLM-initialised booster) is preferred, as in our mixed-refit rule (README 2026-11-21).
        if (d / "oof.csv").exists() and (d / "test.csv").exists():
            oc = [c for c in pd.read_csv(d / "oof.csv", nrows=0).columns
                  if c.lower() not in ("id", "fold", "is_fraud", "target")]
            tc = set(pd.read_csv(d / "test.csv", nrows=0).columns)
            for c in oc:
                t = f"{c}_refit3" if f"{c}_refit3" in tc else c if c in tc else None
                if t:
                    yield (d, c, f"{d / 'oof.csv'}:{c}", f"{d / 'test.csv'}:{t}", lab.get(c, ""))
        for o in sorted(d.rglob("*.csv")):
            m = re.match(r"^((?:pair_)?)oof_(.+)$", o.stem)
            if not m:
                continue
            t = o.with_name(f"{m.group(1)}test_{m.group(2)}.csv")
            co = csv_col(o)
            ct = csv_col(t) if t.exists() else None
            yield d, m.group(2), f"{o}:{co}", (f"{t}:{ct}" if ct else None), lab.get(m.group(2), "")
        for z in sorted(d.rglob("*.npz")):
            with np.load(z, allow_pickle=False) as f:
                keys = set(f.files)
            tk = next((k for k in ("test", "fold_test") if k in keys), None)
            if "oof" in keys and tk:
                yield d, z.stem, f"{z}:oof", f"{z}:{tk}", lab.get(z.stem, "")
            elif {"oof_margin", "test_margin"} <= keys:     # xiffly (Nov 25): models/<name>/predictions.npz
                name = z.parent.name if z.stem == "predictions" else z.stem
                yield d, name, f"{z}:oof_margin", f"{z}:test_margin", lab.get(name, "")


def rel(ref):
    p, key = split_ref(ref)
    return Path(p).relative_to(PUB).as_posix() + (f":{key}" if key else "")


def align(a, theirs, ids):
    """Values in our id order: unchanged when ids match, re-ordered when a permutation."""
    if ids is None:
        return a
    theirs = np.asarray(theirs)
    if len(theirs) != len(ids):
        return None
    if (theirs == ids).all():
        return a
    s = pd.Series(a, index=theirs)
    if not s.index.is_unique or set(theirs) != set(ids):
        return None
    return s.reindex(ids).to_numpy()


def load(ref, n, ids=None):
    """A member array as float64 in our row order, or None when it does not fit.
    `ids` (our train or test ids) is used when the file carries its own."""
    p, key = split_ref(ref)
    theirs = None
    if p.endswith(".csv"):
        df = pd.read_csv(p)
        if key not in df.columns:
            return None
        a = df[key].to_numpy()
        theirs = df["id"].to_numpy() if "id" in df.columns else None
    elif p.endswith(".npy") and key.isdigit():        # one column of a column-stacked library
        a = np.load(p, mmap_mode="r", allow_pickle=False)[:, int(key)]
    elif key:
        with np.load(p, allow_pickle=False) as f:
            a = f[key]
            idk = "train_id" if key.startswith("oof") else "test_id"
            theirs = f[idk] if idk in f.files else None
    else:
        a = np.load(p, allow_pickle=False)
    a = np.asarray(a, dtype=np.float64)
    if a.ndim == 2 and a.shape[1] == 2:
        a = a[:, 1]
    elif a.ndim == 2 and n in a.shape and min(a.shape) <= 20:   # folds x rows: fold average
        a = a.mean(axis=0 if a.shape[1] == n else 1)
    if a.size != n:
        return None
    a = a.reshape(-1)
    return align(a, theirs, ids) if theirs is not None else a


def check_fold_file(d, fold, ids):
    f = next((d / x for x in FOLD_FILES if (d / x).exists()), None)
    if f is None:
        return "no fold file"
    if f.suffix == ".npy":
        g = np.load(f, allow_pickle=False).reshape(-1)
        if len(g) != len(ids):
            return "FOLD FILE length differs"
    else:
        df = pd.read_csv(f)
        if len(df) != len(ids) or not (df["id"].to_numpy() == ids).all():
            return "FOLD FILE id order differs"
        g = df["fold"].to_numpy()
    # Same partition, up to fold labels: every one of their folds maps to one of ours.
    m = pd.crosstab(g, fold)
    return "aligned (fold file)" if ((m > 0).sum(axis=1) == 1).all() else "FOLDS DIFFER"


def cmd_audit():
    fold, ids, test_ids, y = folds_ids()
    rows, cand, fold_state = [], [], {}
    for d, name, o, t, label in members():
        rec = {"dataset": d.name.replace("__", "/", 1), "name": name, "label": label,
               "oof_file": rel(o), "test_file": rel(t) if t else ""}
        oof = load(o, N_TRAIN, ids)
        te = load(t, N_TEST, test_ids) if t else None
        flags = []
        if oof is None or te is None:
            flags.append("SHAPE")
        elif not (np.isfinite(oof).all() and np.isfinite(te).all()):
            flags.append("NONFINITE")
        if META.search(name) or META.search(label) or (rec["dataset"], name) in META_NAMES:
            flags.append("META")
        if not flags:
            rec["oof_auc"] = round(auc(oof, y), 6)
            fa = [auc(oof[fold == f], y[fold == f]) for f in np.unique(fold)]
            rec["fold_aucs"] = " ".join(f"{a:.6f}" for a in fa)
            rec["fold_std"] = round(float(np.std(fa)), 6)
            if LEAK_AUC is None:
                raise SystemExit("set LEAK_AUC in public_lib.py before auditing")
            if rec["oof_auc"] > LEAK_AUC:
                flags.append("LEAK")
            if d not in fold_state:
                fold_state[d] = check_fold_file(d, fold, ids)
            rec["folds"] = fold_state[d]
            if rec["folds"].startswith("FOLD"):
                flags.append("FOLDS")
            rec["oof_sha"] = hashlib.sha256(oof.tobytes()).hexdigest()[:16]
        rec["flags"] = " ".join(flags)
        rows.append(rec)
        if not flags:
            r = rankdata(oof)       # standardised ranks as float32: ~2.8 MB a member
            cand.append((rec["oof_auc"], len(rows) - 1,
                         ((r - r.mean()) / r.std()).astype(np.float32)))
    # Near-copy clustering, strongest first: a member is kept unless its rank correlation
    # with an already-kept member exceeds DUP_RHO.
    # An already-imported member wins a tie, so a re-audit never re-imports its copy.
    have = {r.get("run_tag") for r in runlog.read_rows()}
    tag = lambda i: tag_for(rows[i]["dataset"], rows[i]["label"] or rows[i]["name"])
    kept = []
    for a, i, r in sorted(cand, key=lambda c: (-c[0], tag(c[1]) not in have)):
        dup = next((rows[j]["name"] + "@" + rows[j]["dataset"] for j, rk in kept
                    if float(np.dot(r, rk)) / len(r) > DUP_RHO), None)
        if dup:
            rows[i]["flags"] = f"DUP of {dup}"
        else:
            kept.append((i, r))
            rows[i]["keep"] = True
    df = pd.DataFrame(rows)
    df["keep"] = df.get("keep", False).fillna(False).astype(bool)
    df["tag"] = [tag_for(r.dataset, r.label or r.name) for r in df.itertuples()]
    # Two kept members of one owner may share a name across datasets: suffix the later ones.
    k = df["keep"]
    n = df[k].groupby("tag").cumcount()
    df.loc[k, "tag"] = [t if i == 0 else f"{t}_{chr(97 + i)}" for t, i in zip(df.loc[k, "tag"], n)]
    df.to_csv(MANIFEST, index=False)
    print(df[["tag", "oof_auc", "fold_std", "folds", "flags", "keep"]].to_string())
    print(f"\n{df['keep'].sum()} kept of {len(df)} -> {MANIFEST.relative_to(REPO_ROOT)}")


def tag_for(dataset, name):
    owner = dataset.split("/")[0]
    return f"P_{owner[:10]}_{re.sub(r'[^0-9A-Za-z]+', '_', name)[:40].strip('_')}"


def cmd_import(min_auc=0.0, tags=()):
    """Kept members -> runs.csv + preds + ledger. `min_auc` / `tags` narrow the import: a wide
    pool's weak tail adds ~0.0001 to a stack (Nov 10) and 100+ rows to every listing."""
    fold, ids, test_ids, _ = folds_ids()
    man = pd.read_csv(MANIFEST)
    man["label"] = man["label"].fillna("").astype(str) if "label" in man else ""
    have = {r.get("run_tag") for r in runlog.read_rows()}
    led = pd.read_csv(LEDGER, dtype=str, keep_default_na=False)  # "NULL" is a verdict, not NaN
    new_led = []
    for r in man[man["keep"]].itertuples():
        if r.tag in have or r.oof_auc < min_auc or (tags and r.tag not in tags):
            continue
        oof = load(f"{PUB.as_posix()}/{r.oof_file}", N_TRAIN, ids)
        te = load(f"{PUB.as_posix()}/{r.test_file}", N_TEST, test_ids)
        # Logits/log-odds (any value outside [0, 1]) -> probabilities, monotone so ranks
        # are unchanged. Archived files are read as probabilities by blend.py's logit stack,
        # which clipped megayak's LM log-odds to 0/1 (Nov 8).
        for a in (oof, te):
            if np.nanmin(a) < 0 or np.nanmax(a) > 1:
                a[:] = 1.0 / (1.0 + np.exp(-a))
        run_id = "p" + hashlib.sha256(f"{r.dataset}/{r.name}".encode()).hexdigest()[:7]
        out = PREDS_DIR / run_id
        out.mkdir(parents=True, exist_ok=True)
        pd.DataFrame({"id": ids, "fold": fold, "proba": oof}).to_csv(
            out / "oof_proba_public.csv", index=False)
        pd.DataFrame({"id": test_ids, "proba": te}).to_csv(out / "test_proba_public.csv",
                                                           index=False)
        (out / "manifest.json").write_text(json.dumps(
            {"source": r.dataset, "oof_file": r.oof_file, "test_file": r.test_file,
             "oof_sha": r.oof_sha, "folds": r.folds}, indent=2), encoding="utf-8")
        fa = [float(x) for x in str(r.fold_aucs).split()]
        what = f"{r.name} = {r.label}" if r.label else r.name
        metrics = {"run_tag": r.tag, "learner": "public", "n_folds": len(fa),
                   "sample_frac": 1.0, "final_oof_auc": r.oof_auc,
                   "fold_auc_mean": round(float(np.mean(fa)), 6), "fold_auc_std": r.fold_std,
                   "fold_aucs": fa}
        row = runlog.build_row(
            metrics, run_id=run_id,
            timestamp_utc=datetime.now(timezone.utc).isoformat(timespec="seconds"),
            git_commit="", git_dirty=False, kernel_ref=f"public:{r.dataset}",
            kernel_version="", description=f"{r.tag}: public member {what} ({r.dataset})",
            public_lb_score="", private_lb_score="", submission_msg="",
            preds_dir=out.relative_to(REPO_ROOT).as_posix(),
            notes=f"NOSUBMIT PUBLIC source={r.dataset}/{r.oof_file}. Final B only.")
        runlog.append_run_row(row)
        new_led.append({"tag": r.tag, "phase": "5", "axis": "public", "twin": "",
                        "role": "member", "verdict": "INFO",
                        "summary": f"Public member {what} from {r.dataset}: OOF {r.oof_auc:.6f}; Final B only"})
        print(f"{r.tag} -> {run_id}  OOF {r.oof_auc:.6f}")
    if new_led:
        cols = list(led.columns)
        add = pd.DataFrame(new_led).rename(columns=dict(zip(
            ["tag", "phase", "axis", "twin", "role", "verdict", "summary"], cols[:7])))
        pd.concat([led, add[cols[:7]]], ignore_index=True).to_csv(LEDGER, index=False)
    print(f"imported {len(new_led)} member(s)")


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    p = sub.add_parser("fetch"); p.add_argument("datasets", nargs="+")
    sub.add_parser("audit")
    p = sub.add_parser("import")
    p.add_argument("--min-auc", type=float, default=0.0, help="only members at or above this OOF AUC")
    p.add_argument("--tags", nargs="*", default=[], help="only these manifest tags")
    a = ap.parse_args()
    {"fetch": lambda: cmd_fetch(a.datasets), "audit": cmd_audit,
     "import": lambda: cmd_import(a.min_auc, set(a.tags))}[a.cmd]()


if __name__ == "__main__":
    main()
