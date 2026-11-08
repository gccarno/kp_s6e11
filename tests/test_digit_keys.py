import sys
from pathlib import Path

import numpy as np
import pandas as pd

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "src"))
from pipeline import DIGIT_KEYS, digit_keys  # noqa: E402


def test_digit_keys_exact_and_nan():
    # 0.29 * 100 = 28.999999999999996 in float: truncation would give cents 28.
    s = pd.Series([1234.56, 0.29, 7.0, np.nan, 99701.39])
    k = digit_keys(s)
    assert set(DIGIT_KEYS) <= set(k)
    np.testing.assert_array_equal(k["int"][[0, 1, 2, 4]], [1234, 0, 7, 99701])
    np.testing.assert_array_equal(k["div10"][[0, 1, 2, 4]], [123, 0, 0, 9970])
    np.testing.assert_array_equal(k["cents"][[0, 1, 2, 4]], [56, 29, 0, 39])
    np.testing.assert_array_equal(k["d1"][[0, 1, 2, 4]], [12345, 2, 70, 997013])
    assert all(np.isnan(k[n][3]) for n in DIGIT_KEYS)


def test_lead_keys():
    from pipeline import key_types
    s = pd.Series([1371.37, 7.5, 0.29, 99701.39])
    k = digit_keys(s)
    np.testing.assert_array_equal(k["lead1"], [41, 17, 10, 59])
    np.testing.assert_array_equal(k["lead2"], [413, 170, 100, 599])
    assert key_types({"fe_digit_key_extra": []}) == list(DIGIT_KEYS)
    assert key_types({"fe_digit_key_extra": ["lead2"]})[-1] == "lead2"
