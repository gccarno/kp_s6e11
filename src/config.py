"""Competition-wide constants -- the one place a new contest's names get changed.

Every script and src/ module imports from here rather than hard-coding the slug, target,
user, row counts, VM path or dates (S6E10 still had ~10 of these hard-coded in scripts;
S6E11 moved them all here -- see the kaggle-contest-bootstrap skill).
"""
from pathlib import Path

COMPETITION = "playground-series-s6e11"
SHORT = "s6e11"                      # slug prefix for kernels / code dataset
TARGET = "is_fraud"
ID = "id"
KAGGLE_USER = "gcarno"

# The code reaches Kaggle kernels as a PRIVATE dataset (scripts/push_code.py), not a git
# clone of a public repo: it keeps the code private during the contest and pins every
# kernel to an exact, recorded code version.
CODE_DATASET = f"{KAGGLE_USER}/{SHORT}-code"
# The 20,000-row source dataset the competition's generator was fit to (public, CC0).
ORIGIN_DATASET = "uditjain13/credit-card-fraud-detection-2026"
ORIGIN_FILE = "credit_card_fraud_2026.csv"      # local: data/original/<ORIGIN_FILE>

# Shapes of the competition files -- public-library audits and split_resolution use these.
N_TRAIN = 699_960
N_TEST = 299_984

# Frozen CV -- README section 2. Never change these after Phase 1.
SEED = 42
CV_SEED = 42
N_FOLDS = 5

REPO_ROOT = Path(__file__).resolve().parent.parent
RUNS_CSV = REPO_ROOT / "experiments" / "runs.csv"
PREDS_DIR = REPO_ROOT / "experiments" / "preds"
VM_REPO = f"/data/kp_{SHORT}"        # repo checkout on oci-free


def target_to_int(s):
    """train.csv stores is_fraud as float 0.0/1.0; the original stores int 0/1."""
    if s.dtype == bool:
        return s.astype(int).to_numpy()
    if s.dtype == object or str(s.dtype) in ("str", "string"):
        return s.astype(str).str.strip().str.lower().isin(["true", "1", "1.0"]).astype(int).to_numpy()
    return (s.astype(float) > 0.5).astype(int).to_numpy()


# Kaggle's final-submission deadline. The slot scheduler stops auto-filling AUTOFILL_DAYS
# before it (the final days' slots are for hand-picked finals).
DEADLINE_UTC = "2026-11-30T23:59:00+00:00"
AUTOFILL_DAYS_BEFORE_DEADLINE = 2
