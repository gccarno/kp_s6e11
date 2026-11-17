"""full_refit (README 2026-11-17): early_stopping_rounds 0 = fixed trees, no eval set."""
import sys
from pathlib import Path

import numpy as np
import pandas as pd
import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))
from learners import INIT_COL, fit_predict  # noqa: E402
from pipeline import load_cfg  # noqa: E402


def frames(n=2000, seed=0, init=False):
    rng = np.random.default_rng(seed)
    X = pd.DataFrame({"x": rng.normal(size=n), "z": rng.normal(size=n)})
    y = (X.x + X.z + rng.normal(size=n) > 1.5).astype(int).to_numpy()
    if init:
        X[INIT_COL] = X.z
    return X.iloc[:1500], y[:1500], X.iloc[1500:], y[1500:]


@pytest.mark.parametrize("glm,init", [(False, False), (True, False), (False, True)])
def test_fixed_trees_ignore_the_validation_slice(glm, init):
    Xtr, ytr, Xte, _ = frames(init=init)
    cfg = load_cfg({"learner": "lgb", "early_stopping_rounds": 0, "lgb_init_glm": glm,
                    "init_run": "x" if init else "",
                    "lgb_params": {"n_estimators": 37, "learning_rate": 0.05, "num_leaves": 3}})
    a = fit_predict(cfg, Xtr, ytr, Xtr.iloc[:50], ytr[:50], Xte, [])
    b = fit_predict(cfg, Xtr, ytr, Xtr.iloc[100:300], 1 - ytr[100:300], Xte, [])
    assert a[2] == b[2] == 37                      # all trees used, none stopped early
    np.testing.assert_array_equal(a[1], b[1])      # the placeholder slice changes nothing
