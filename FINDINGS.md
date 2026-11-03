# FINDINGS (S6E11)

The explanatory layer, written as results arrive. README.md is the contract and wins on conflict.

1. **The leaderboard is a coarse instrument here.** At 1.67% positives, each validation fold holds ~2,300 frauds. A seed change alone moves public by up to 0.001; the public paired SD is 0.00079 (5× S6E10). Decisions run on OOF.
2. **Small trees fit this target best** (Phase 1). 7 leaves beat 63 by +0.002 OOF; logistic regression is only 0.003 behind GBDT. The generator's fraud function looks mostly additive, so deep trees spend their capacity on noise in the rare class.
3. **`customer_age` is a lookup the trees can't read** (Phase 1). Per-age fraud rates jump around (0/1,370 at age 30, 6.7% at age 70) and the residual test stays high (5.4) even for the best model. Giving age to LightGBM as a raw categorical made things worse (−0.0005): the 64-way split overfits. A smoothed encoding is the next test.

## 4. Read residual chi2/df with its group count (2026-11-03)
The leftover signal on `hours_since_last_txn` under C1 was only 1.44× noise (chi2/df), and I predicted its target encoding would be "small". It gave +0.0008, the biggest Phase 2 gain. The ratio hides the sample size. Under pure noise, chi2/df over *g* groups has an SD of √(2/g), so 1.44 over 1,850 groups is 13 SDs from noise. By contrast, age's 4.5 over 64 groups is z = 20, and 1.03 over 43 groups is nothing. **Rank lookup candidates by z, not by the ratio.** `residual_lookup.py` prints z now.

## 5. The capacity optimum is 3–4 leaves (2026-11-03)
63 → 15 → 7 → 4 leaves each improve OOF, 3 is flat, and stumps (2 leaves, no interactions) lose 0.0008. So the target is close to additive, with a small but real interaction component. Trees bigger than that spend their splits fitting noise in the 1.7% positive class.

## 6. Residual z of about 3 is not enough (2026-11-03)
I target-encoded four columns with residual z between 2.6 and 3.8 (merchant risk score, balance, amount, distance), and all four came out null or slightly harmful. The two columns that paid had z of 13 (hours, +0.0008) and 20 (age, about +0.0004). A model that isn't perfectly specified inflates chi2/df a little on every column, so a few-SD excess is the floor, not a signal. **Working threshold: z ≳ 10.**
