"""submissions_table must see EVERY submission, not the CLI's newest-20 page (S6E10 bug)."""
import sys
from datetime import datetime
from pathlib import Path
from types import SimpleNamespace

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "scripts"))
import kaggle_io  # noqa: E402
import submit_run  # noqa: E402


def fake(n):
    return [SimpleNamespace(ref=i, date=datetime(2026, 11, 1 + i // 10, 23, 15),
                            description=f"[run{i:03d}] probe", status=SimpleNamespace(name="COMPLETE"),
                            public_score="0.95", private_score=None) for i in range(n)]


def test_table_sees_all_submissions():
    rows = kaggle_io.submissions_table(fetch=lambda c: fake(250))
    assert len(rows) == 250
    assert rows[0]["description"].startswith("[run000]") and rows[0]["status"] == "COMPLETE"


def test_submitted_ids_covers_old_runs(monkeypatch):
    monkeypatch.setattr(kaggle_io, "submissions_table",
                        lambda fetch=None: [kaggle_io._as_row(s) for s in fake(250)])
    ids = submit_run.submitted_ids()
    assert "run000" in ids and "run249" in ids and len(ids) == 250
