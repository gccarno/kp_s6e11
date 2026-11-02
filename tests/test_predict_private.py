import sys
from pathlib import Path

import pandas as pd

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "scripts"))
from predict_private import estimate  # noqa: E402


def test_estimate_uses_median_offset():
    runs = pd.DataFrame({"run_id": list("abcdef"), "run_tag": list("ABCDEF"),
                         "final_oof_auc": [0.95, 0.951, 0.952, 0.953, 0.954, 0.955],
                         "public_lb_score": [0.9505, 0.9515, 0.9525, 0.9535, 0.9545, None]})
    out, med, _, n = estimate(runs, ["F"])
    assert n == 5 and abs(med - 0.0005) < 1e-12
    assert abs(out[0]["pred_private"] - 0.9555) < 1e-12
