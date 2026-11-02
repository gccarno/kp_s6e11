import sys
from pathlib import Path

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "scripts"))
from collect_run import check_tfm_budget  # noqa: E402


def test_tfm_needs_projection():
    check_tfm_budget("lgb", None)
    check_tfm_budget("tabpfn", None, adopt=True)
    check_tfm_budget("tabpfn", 9.0)
    with pytest.raises(SystemExit):
        check_tfm_budget("tabicl", None)
    with pytest.raises(SystemExit):
        check_tfm_budget("tabicl", 11.5)
