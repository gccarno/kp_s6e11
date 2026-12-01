# STATUS — S6E11 (credit-card fraud, ROC AUC)

**Contest closed 2026-11-30 23:59 UTC · final write-up: [WRITEUP.md](WRITEUP.md)**

| | Score | Rank |
|---|---|---|
| **Private (final)** | **0.94894** (FB89sr; auto-picked) | **552 / 3,769** |
| Public | 0.95325 | 778 / 3,769 |
| Best submitted file | 0.94938 (FB13sr) | between 50th and 541st |
| Private winner | 0.95019 | 1 |

**Three takeaways**
1. **Where OOF can't separate two choices, take the simpler, more regularised one.** Never let public decide. Two public-led choices each cost ~0.0003 private: dropping the public LMs, and C 0.1 over C 0.01.
2. **Public-only gains were null on private**, as our rule said, and DL1 (OOF up, public down) was real: +0.0002.
3. **Select finals on Kaggle a day early.** Ours were auto-picked from the top public scores.
