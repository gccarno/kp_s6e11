# FINDINGS (S6E11)

The explanatory layer, written as results arrive. README.md is the contract and wins on conflict.

1. **The leaderboard is a coarse instrument here.** At 1.67% positives, each validation fold holds ~2,300 frauds. A seed change alone moves public by up to 0.001; the public paired SD is 0.00079 (5× S6E10). Decisions run on OOF.
2. **Small trees fit this target best** (Phase 1). 7 leaves beat 63 by +0.002 OOF; logistic regression is only 0.003 behind GBDT. The generator's fraud function looks mostly additive, so deep trees spend their capacity on noise in the rare class.
3. **`customer_age` is a lookup the trees can't read** (Phase 1). Per-age fraud rates jump around (0/1,370 at age 30, 6.7% at age 70) and the residual test stays high (5.4) even for the best model. Giving age to LightGBM as a raw categorical made things worse (−0.0005): the 64-way split overfits. A smoothed encoding is the next test.
