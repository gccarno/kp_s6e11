"""Everything specific to the S6E11 DATA lives here, and only here.

Credit-card fraud. Column names are already snake_case. The six boolean flags are read as
bool and converted to 0/1 numerics; the original dataset names its id `transaction_id`.
"""
from pathlib import Path

import numpy as np
import pandas as pd

from config import ID, ORIGIN_FILE, REPO_ROOT, TARGET, target_to_int

ON_KAGGLE = Path("/kaggle/input").exists()

RENAME = {"transaction_id": "orig_id"}

FLAGS = ["is_foreign_transaction", "is_new_merchant", "used_vpn", "ip_country_mismatch",
         "billing_shipping_mismatch", "is_ai_generated_scam_attempt"]
RAW_NUM = ["amount_usd", "hours_since_last_txn", "txn_count_last_24h",
           "distance_from_home_km", "card_age_months", "customer_age",
           "account_balance_usd", "cvv_retry_count", "velocity_score", "time_of_day_hour",
           "day_of_week", "merchant_risk_score", "prior_disputes"] + FLAGS
RAW_CAT = ["merchant_category", "card_type", "auth_method", "channel", "device_type"]
# Integer-valued columns (the csv writes them without a decimal point); used by llm_tab to
# write values exactly as the generator saw them.
INT_COLS = ["txn_count_last_24h", "card_age_months", "customer_age", "cvv_retry_count",
            "time_of_day_hour", "day_of_week", "prior_disputes"]


def _find(name, kaggle_glob):
    """Locally, files live under data/. On Kaggle, mount paths have changed between
    contests (S6E9's P0 smoke test hit a FileNotFoundError on the guessed path), so search
    /kaggle/input instead of hard-coding it."""
    if not ON_KAGGLE:
        return REPO_ROOT / "data" / name
    hits = sorted(Path("/kaggle/input").glob(kaggle_glob))
    if not hits:
        raise FileNotFoundError(f"{kaggle_glob} not found under /kaggle/input")
    return hits[0]


def _clean(df):
    df = df.rename(columns=RENAME)
    for c in FLAGS:
        df[c] = df[c].astype(str).str.lower().eq("true").astype(np.int8)
    return df


def load_competition():
    """Return (train, test, sample, y) with clean column names."""
    train = _clean(pd.read_csv(_find("train.csv", "**/train.csv")))
    test = _clean(pd.read_csv(_find("test.csv", "**/test.csv")))
    sample = pd.read_csv(_find("sample_submission.csv", "**/sample_submission.csv"))
    y = target_to_int(train[TARGET])
    return train, test, sample, y


def load_origin():
    """The 20,000-row source dataset (id renamed orig_id), clean names, plus its labels."""
    og = _clean(pd.read_csv(_find(f"original/{ORIGIN_FILE}", f"**/{ORIGIN_FILE}")))
    return og, target_to_int(og[TARGET])


def dataset_features(tr, te, cfg, feats_num, feats_cat):
    """Dataset-specific UNSUPERVISED features (no target read; safe over train + test).
    Every block is a separate default-off config key so it can be strict-twin tested.
    Phase 2 adds blocks here (amount transforms, time features, flag counts...)."""
    if cfg.get("fe_flag_count"):
        for df in (tr, te):
            df["flag_count"] = df[FLAGS].sum(1)
        feats_num += ["flag_count"]
    return tr, te, feats_num, feats_cat


__all__ = ["ID", "TARGET", "RAW_NUM", "RAW_CAT", "FLAGS", "INT_COLS", "ON_KAGGLE",
           "load_competition", "load_origin", "dataset_features"]
