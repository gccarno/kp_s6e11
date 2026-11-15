"""init_run (README 2026-11-15): another run's OOF logit as the starting score."""
import sys
from pathlib import Path

import numpy as np
import pandas as pd
import pytest
from sklearn.metrics import roc_auc_score

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))
from learners import INIT_COL, fit_predict  # noqa: E402
from pipeline import load_cfg  # noqa: E402


def frames(n=3000, seed=0):
    rng = np.random.default_rng(seed)
    x = rng.normal(size=n)
    z = rng.normal(size=n)                      # the signal only the "LM" knows
    y = (x + 2 * z + rng.normal(size=n) > 2.5).astype(int)
    X = pd.DataFrame({"x": x, INIT_COL: 2 * z})
    return X.iloc[:2000], y[:2000], X.iloc[2000:2500], y[2000:2500], X.iloc[2500:]


def cfg(**kw):
    return load_cfg({"learner": "lgb", "init_run": "deadbeef", "early_stopping_rounds": 20,
                     "lgb_params": {"n_estimators": 200, "learning_rate": 0.05,
                                    "num_leaves": 7}, **kw})


@pytest.mark.parametrize("glm", [False, True])
def test_init_carries_signal_and_frames_untouched(glm):
    Xtr, ytr, Xva, yva, Xte = frames()
    before = Xtr.copy()
    pva, pte, _ = fit_predict(cfg(lgb_init_glm=glm), Xtr, ytr, Xva, yva, Xte, [])
    # x alone gives ~0.7; with the init's signal the model must do much better
    assert roc_auc_score(yva, pva) > 0.9
    assert len(pte) == len(Xte)
    pd.testing.assert_frame_equal(Xtr, before)   # seed_bag reuses the same frames


def test_init_refused_for_other_learners():
    Xtr, ytr, Xva, yva, Xte = frames()
    with pytest.raises(SystemExit):
        fit_predict(cfg(learner="xgb"), Xtr, ytr, Xva, yva, Xte, [])
