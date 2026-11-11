"""Tabular LLM learners (plan: "Tabular LLMs"; README §8, 2026-11-04).

Three ways for a pretrained GPT-2 to read one table row, after the S6E10 1st-place writeup:
  embed       every field becomes one learned vector (column embedding + value embedding),
              fed to GPT-2 through inputs_embeds; a classification head on the last position.
  text_last   the row as text, target LAST ("..., is_fraud is 1"): P(target | features)
              read off the next-token probabilities of " 1" vs " 0".
  text_first  the row as text, target FIRST ("is_fraud is 1, ..."): P(features | target),
              scored for both labels and turned around with Bayes' rule, log-sum-exp over
              several random field orders.

Why text: Step 0 (scripts/great_fingerprint.py) shows this data was sampled by GPT-2 from
"column is value" text (GReaT). A model reading the same text can learn the generator's
token-level quirks, which the trees only see indirectly (the digit features).

Fields are always shuffled (rows have no natural order; it is also augmentation). Values are
written as the csv writes them: ints as 36, floats as 42.86 / 3233.0, flags True/False.

time_only: train each mode for a few hundred steps, score a few thousand rows, and print a
full-run projection (hours per fold), then return the prior. One kernel prices all modes.
"""
import math
import time

import numpy as np
import pandas as pd

from dataset import FLAGS, INT_COLS, RAW_CAT, RAW_NUM, load_origin

TARGET_TXT = "is_fraud"
_DONE = {"timed": False}
_REPLICA = {}


# ------------------------------------------------------------------ text
def fmt_value(col, v):
    if v is None or (isinstance(v, float) and math.isnan(v)):
        return "None"
    if col in FLAGS:
        return "True" if int(v) else "False"
    if col in INT_COLS:
        return str(int(v))
    if col in RAW_CAT:
        return str(v)
    return repr(float(v))   # float64 shortest repr == how pandas/csv wrote it


class FieldTokens:
    """Pre-tokenises every distinct " col is value" once; a row is then a list of token-id
    lists, one per field, that can be shuffled and joined with "," without re-tokenising."""

    def __init__(self, tok, cols):
        self.tok, self.cols, self.cache = tok, cols, {}
        self.comma = tok(",").input_ids
        self.eos = tok.eos_token_id
        self.lab = {y: tok(f" {TARGET_TXT} is {y}").input_ids for y in (0, 1)}
        self.lab_prefix = tok(f" {TARGET_TXT} is").input_ids          # text_last prompt
        self.lab_tok = {y: tok(f" {y}").input_ids[0] for y in (0, 1)}  # single tokens

    def rows(self, X):
        out = [[None] * len(self.cols) for _ in range(len(X))]
        for k, c in enumerate(self.cols):
            vals = X[c].astype(object).to_numpy()
            for i, v in enumerate(vals):
                s = fmt_value(c, v)
                key = (c, s)
                ids = self.cache.get(key)
                if ids is None:
                    ids = self.cache[key] = self.tok(f" {c} is {s}").input_ids
                out[i][k] = ids
        return out


class CompactTokens:
    """compact rows (megayak's format): each column is ONE new learned token followed by the
    GPT-2 tokens of its value; no "col is", no commas. Column tokens are inputs only (their
    order is our own shuffle, so predicting them is noise); `input_only` marks them.
    used_ids() is every token that can ever be a target, for a restricted softmax."""

    def __init__(self, tok, cols):
        self.tok, self.cols, self.cache = tok, cols, {}
        v0 = len(tok)
        self.col_id = {c: v0 + k for k, c in enumerate(cols)}
        self.lab_col = v0 + len(cols)
        self.n_new = len(cols) + 1
        self.input_only = set(self.col_id.values()) | {self.lab_col}
        self.comma = []
        self.eos = tok.eos_token_id
        self.lab_tok = {y: tok(f" {y}").input_ids[0] for y in (0, 1)}
        self.lab = {y: [self.lab_col, self.lab_tok[y]] for y in (0, 1)}
        self.lab_prefix = [self.lab_col]
        self._targets = {self.eos, self.lab_tok[0], self.lab_tok[1]}

    def rows(self, X):
        out = [[None] * len(self.cols) for _ in range(len(X))]
        for k, c in enumerate(self.cols):
            vals = X[c].astype(object).to_numpy()
            cid = self.col_id[c]
            for i, v in enumerate(vals):
                key = (c, fmt_value(c, v))
                ids = self.cache.get(key)
                if ids is None:
                    vt = self.tok(f" {key[1]}").input_ids
                    self._targets.update(vt)
                    ids = self.cache[key] = [cid] + vt
                out[i][k] = ids
        return out

    def used_ids(self):
        return sorted(self._targets)

    def col_name_ids(self):
        """GPT-2 tokens of each new token's name, to initialise its embedding."""
        names = list(self.cols) + [TARGET_TXT]
        return [self.tok(f" {n}").input_ids for n in names]


def _join(fields, order, comma):
    seq = []
    for n, k in enumerate(order):
        if n:
            seq += comma
        seq += fields[k]
    return seq


def build_seq(ft, fields, order, mode, y=None):
    """Returns (ids, loss_mask). loss_mask marks the tokens whose log-prob counts."""
    body = _join(fields, order, ft.comma) if mode != "anywhere" else None
    if mode == "text_first":
        pre = ft.lab[y] + ft.comma
        ids = pre + body + [ft.eos]
        mask = [0] * len(pre) + [1] * (len(body) + 1)
    elif mode == "anywhere":
        # GReaT's own training format: the label is one more field at a random position.
        # `order` here ranges over len(cols) + 1 slots; slot len(cols) is the label.
        lab_field = ft.lab[y]
        parts = [lab_field if k == len(fields) else fields[k] for k in order]
        ids = []
        for n_, f in enumerate(parts):
            ids += (ft.comma if n_ else []) + f
        ids += [ft.eos]
        mask = [1] * len(ids)
    elif mode == "text_last":
        ids = body + ft.comma + ft.lab_prefix + ([ft.lab_tok[y]] if y is not None else [])
        mask = [0] * (len(ids) - 1) + [1] if y is not None else [0] * len(ids)
    else:
        raise ValueError(mode)
    io = getattr(ft, "input_only", None)
    if io:
        mask = [0 if t in io else m_ for t, m_ in zip(ids, mask)]
    return ids, mask


def pad(seqs, masks, pad_id):
    L = max(map(len, seqs))
    ids = np.full((len(seqs), L), pad_id, np.int64)
    att = np.zeros((len(seqs), L), np.int64)
    lm = np.zeros((len(seqs), L), np.float32)
    for i, (s, m) in enumerate(zip(seqs, masks)):
        ids[i, :len(s)], att[i, :len(s)], lm[i, :len(m)] = s, 1, m
    return ids, att, lm


# ------------------------------------------------------------------ models
def _torch():
    import torch
    return torch


def _weights(p):
    """Backbone to load: an earlier kernel's output (mounted as a kernel source) when
    init_from names one -- the replica (replica/) or a fold's saved weights (weights/) --
    else the Hugging Face backbone. Fails loudly if it is missing or ambiguous."""
    if not p.get("init_from"):
        return p["backbone"]
    import glob
    import os
    root = os.environ.get("KINPUT", "/kaggle/input")
    hits = [os.path.dirname(c) for d in ("replica", "weights")
            for c in glob.glob(f"{root}/**/{d}/config.json", recursive=True)
            if p["init_from"] in c]
    if len(hits) != 1:
        raise SystemExit(f"init_from {p['init_from']!r}: found {hits}")
    print(f"    llm: init from {hits[0]}", flush=True)
    return hits[0]


def make_lm(p, dev, ft, last_only=False):
    """last_only (text_last): run the transformer body, then the LM head on the last real
    token only -- the label is predicted there and nowhere else, so the (B, L, 50257)
    logits that dominate memory and a third of the FLOPs are never formed."""
    from transformers import GPT2LMHeadModel
    torch = _torch()

    class SeqLogProb(torch.nn.Module):
        """Returns per-row summed log-prob of the masked tokens (and the last-position
        logits for text_last). Reducing inside forward keeps DataParallel's gather small."""

        def __init__(self, m, lab_ids, used=None):
            super().__init__()
            self.m = m
            # A buffer, not a forward() argument: DataParallel splits every tensor argument
            # along dim 0, so a 2-element label list became 1 element per GPU on T4 x2
            # (LT1f0/f1 died on an out-of-bounds gather). Buffers are copied whole.
            self.register_buffer("lab_ids", torch.tensor(lab_ids), persistent=False)
            self.compact = used is not None
            if self.compact:
                n_tot = m.transformer.wte.weight.shape[0]
                remap = torch.full((n_tot,), -1, dtype=torch.long)
                remap[torch.tensor(used)] = torch.arange(len(used))
                self.register_buffer("used", torch.tensor(used), persistent=False)
                self.register_buffer("remap", remap, persistent=False)

        def forward(self, ids, att, lm):
            lab_ids = self.lab_ids
            last = att.sum(1) - 1                          # index of the last real token
            rows = torch.arange(len(ids), device=ids.device)
            if self.compact:
                # Restricted softmax over the tokens that can ever be targets (~1.4k of
                # 50k): the head is the tied embedding rows of those tokens only.
                h = self.m.transformer(input_ids=ids, attention_mask=att).last_hidden_state
                W = self.m.transformer.wte.weight[self.used]
                logits = h[:, :-1] @ W.t()
                tgt = self.remap[ids[:, 1:]]
                tok_lp = -torch.nn.functional.cross_entropy(
                    logits.float().transpose(1, 2), tgt.clamp(min=0), reduction="none")
                s = (tok_lp * lm[:, 1:] * (tgt >= 0)).sum(1)
                return s, torch.zeros(len(ids), 2, device=ids.device)
            if last_only:
                h = self.m.transformer(input_ids=ids, attention_mask=att).last_hidden_state
                last_lp = torch.log_softmax(self.m.lm_head(h[rows, last]).float(), -1)
                return torch.zeros(len(ids), device=ids.device), last_lp[:, lab_ids]
            logits = self.m(input_ids=ids, attention_mask=att).logits
            # Fused CE instead of log_softmax + gather: one fp32 (B, L, 50257) copy, not two.
            tok_lp = -torch.nn.functional.cross_entropy(
                logits[:, :-1].transpose(1, 2), ids[:, 1:], reduction="none")
            s = (tok_lp * lm[:, 1:]).sum(1)
            last_lp = torch.log_softmax(logits[rows, last].float(), -1)
            return s, last_lp[:, lab_ids]

    m = GPT2LMHeadModel.from_pretrained(_weights(p))
    used = None
    if isinstance(ft, CompactTokens):
        n_tot = ft.lab_col + 1
        if m.transformer.wte.weight.shape[0] != n_tot:
            # Fresh backbone: add one embedding per column (+ the label column), each
            # initialised to the mean embedding of its name's GPT-2 tokens.
            m.resize_token_embeddings(n_tot)
            with torch.no_grad():
                E = m.transformer.wte.weight
                for k, ids in enumerate(ft.col_name_ids()):
                    E[ft.col_id[ft.cols[0]] + k] = E[torch.tensor(ids)].mean(0)
        used = ft.used_ids()
    m = m.to(dev)
    w = SeqLogProb(m, [ft.lab_tok[0], ft.lab_tok[1]], used).to(dev)
    if dev == "cuda" and torch.cuda.device_count() > 1:
        w = torch.nn.DataParallel(w)
    return m, w


def make_embed(p, dev, cols, cards, num_stats):
    from transformers import GPT2Model
    torch = _torch()
    nn = torch.nn

    class RowAsSet(nn.Module):
        """One vector per field: column embedding + value embedding (lookup for categoricals,
        flags and ints; a small PLR-style MLP for floats). GPT-2 reads the fields (shuffled
        per step) plus a final [CLS] slot; the head reads the [CLS] hidden state."""

        def __init__(self):
            super().__init__()
            self.gpt = GPT2Model.from_pretrained(p["backbone"])
            d = self.gpt.config.n_embd
            self.col = nn.Embedding(len(cols) + 1, d)
            self.cat = nn.ModuleDict({c: nn.Embedding(n + 1, d) for c, n in cards.items()})
            self.freq = nn.Parameter(torch.randn(len(num_stats), 16) * 0.5)
            self.num = nn.ModuleList([nn.Sequential(nn.Linear(32, d), nn.GELU(), nn.Linear(d, d))
                                      for _ in num_stats])
            self.head = nn.Linear(d, 1)

        def forward(self, xcat, xnum, order):
            B = len(xcat if xcat is not None else xnum)
            parts = []
            ci = ni = 0
            for k, c in enumerate(cols):
                if c in cards:
                    v = self.cat[c](xcat[:, ci]); ci += 1
                else:
                    a = 2 * math.pi * xnum[:, ni, None] * self.freq[ni]
                    v = self.num[ni](torch.cat([a.sin(), a.cos()], -1)); ni += 1
                parts.append(v + self.col.weight[k])
            h = torch.stack(parts, 1)[:, order]
            h = torch.cat([h, self.col.weight[-1].expand(B, 1, -1)], 1)
            out = self.gpt(inputs_embeds=h).last_hidden_state[:, -1]
            return self.head(out)[:, 0].float()

    m = RowAsSet().to(dev)
    w = torch.nn.DataParallel(m) if dev == "cuda" and torch.cuda.device_count() > 1 else m
    return m, w


# ------------------------------------------------------------------ training
def _opt(model, p, total_steps):
    torch = _torch()
    from transformers import get_linear_schedule_with_warmup
    opt = torch.optim.AdamW(model.parameters(), lr=p["lr"], weight_decay=0.0)
    sch = get_linear_schedule_with_warmup(opt, int(0.02 * total_steps), max(total_steps, 1))
    return opt, sch


def train_lm(m, w, ft, fields, y, p, mode, dev, steps, rng, tag, on_step=None):
    """Causal-LM fine-tune: loss on every masked token (text_first: all feature tokens;
    text_last: the label token). Returns rows/s after a short warmup."""
    torch = _torch()
    bs, n = p["batch"], len(fields)
    opt, sch = _opt(m, p, steps)
    scaler = torch.cuda.amp.GradScaler(enabled=dev == "cuda")
    m.train()
    t0, warm, seen = time.time(), min(20, steps // 5), 0
    perm = rng.permutation(n)
    for s in range(steps):
        if s == warm:
            if dev == "cuda":
                torch.cuda.synchronize()
            t0, seen = time.time(), 0
        idx = perm[(s * bs) % n: (s * bs) % n + bs]
        if len(idx) < bs:
            perm = rng.permutation(n); idx = perm[:bs]
        nslot = len(ft.cols) + (mode == "anywhere")
        last = mode == "text_last"   # prompt ends at "is_fraud is"; label read at the last slot
        seqs, masks = zip(*(build_seq(ft, fields[i], rng.permutation(nslot), mode,
                                      None if last else int(y[i])) for i in idx))
        ids, att, lm = (torch.from_numpy(a).to(dev) for a in pad(seqs, masks, ft.eos))
        with torch.autocast(dev, dtype=torch.float16, enabled=dev == "cuda"):
            s_lp, ll = w(ids, att, lm)
        if last:
            yb = torch.from_numpy(np.asarray(y[idx], dtype=np.int64)).to(dev)
            loss = -ll.float().gather(1, yb[:, None]).mean()
        else:
            loss = -(s_lp.sum() / lm[:, 1:].sum().clamp(min=1))
        opt.zero_grad(set_to_none=True)
        scaler.scale(loss).backward()
        scaler.unscale_(opt)
        torch.nn.utils.clip_grad_norm_(m.parameters(), 1.0)
        scaler.step(opt); scaler.update(); sch.step()
        seen += len(idx)
        if on_step is not None:
            on_step(s + 1)
        if s % max(1, steps // 10) == 0:
            print(f"    [{tag}] step {s}/{steps} loss {loss.item():.4f}", flush=True)
    if dev == "cuda":
        torch.cuda.synchronize()
    return seen / max(time.time() - t0, 1e-9)


def score_lm(m, w, ft, fields, p, mode, dev, prior, rng, n_orders):
    """text_first: log-odds = logit(prior) + LSE_o lp(x|1,o) - LSE_o lp(x|0,o).
    text_last: mean over orders of log p(" 1") - log p(" 0") at the label slot."""
    torch = _torch()
    m.eval()
    bs = p["pred_batch"]
    out = np.empty(len(fields))
    with torch.no_grad():
        for a in range(0, len(fields), bs):
            chunk = fields[a:a + bs]
            orders = [[rng.permutation(len(ft.cols)) for _ in chunk] for _ in range(n_orders)]
            if mode == "text_first":
                lp = np.zeros((2, n_orders, len(chunk)))
                for yv in (0, 1):
                    for o in range(n_orders):
                        seqs, masks = zip(*(build_seq(ft, f, orders[o][i], mode, yv)
                                            for i, f in enumerate(chunk)))
                        ids, att, lm = (torch.from_numpy(x).to(dev) for x in pad(seqs, masks, ft.eos))
                        with torch.autocast(dev, dtype=torch.float16, enabled=dev == "cuda"):
                            s, _ = w(ids, att, lm)
                        lp[yv, o] = s.float().cpu().numpy()
                lse = lambda x: x.max(0) + np.log(np.exp(x - x.max(0)).sum(0))
                lo = math.log(prior / (1 - prior)) + lse(lp[1]) - lse(lp[0])
            else:
                lo = np.zeros(len(chunk))
                for o in range(n_orders):
                    seqs, masks = zip(*(build_seq(ft, f, orders[o][i], mode, None)
                                        for i, f in enumerate(chunk)))
                    ids, att, lm = (torch.from_numpy(x).to(dev) for x in pad(seqs, masks, ft.eos))
                    with torch.autocast(dev, dtype=torch.float16, enabled=dev == "cuda"):
                        _, ll = w(ids, att, lm)
                    ll = ll.float().cpu().numpy()
                    lo += (ll[:, 1] - ll[:, 0]) / n_orders
            out[a:a + len(chunk)] = 1 / (1 + np.exp(-lo))
    return out


def train_replica(m, w, ft, p, dev, rng, save_dir=None):
    """GReaT-style LM on the 20k original rows (label at a random position, loss on every
    token). With save_dir, saves the weights every `replica_save_epochs` and at the end, so
    a kernel that hits the time limit still leaves a usable checkpoint."""
    import os
    og, og_y = load_origin()
    fo = ft.rows(og)
    per_epoch = max(1, len(fo) // p["batch"])
    r_steps = int(p["replica_epochs"] * per_epoch)
    every = max(1, int(p["replica_save_epochs"] * per_epoch))

    def save(step, final=False):
        if save_dir and (final or step % every == 0):
            os.makedirs(save_dir, exist_ok=True)
            m.save_pretrained(save_dir)
            with open(os.path.join(save_dir, "progress.txt"), "w") as fh:
                fh.write(f"step {step} of {r_steps} ({step / per_epoch:.1f} epochs)\n")
            print(f"    replica saved at step {step}/{r_steps} ({step / per_epoch:.1f} ep)", flush=True)

    r = train_lm(m, w, ft, fo, og_y, p, p.get("replica_mode", "anywhere"), dev, r_steps, rng,
                 "replica", on_step=save)
    save(r_steps, final=True)
    print(f"    replica: {r_steps} steps ({p['replica_epochs']} ep) at {r:,.0f} rows/s", flush=True)


# ------------------------------------------------------------------ embed mode
def embed_arrays(X, cols, cards, cat_maps, num_stats):
    xc = np.stack([X[c].astype(object).map(cat_maps[c]).fillna(0).astype(np.int64).to_numpy()
                   for c in cols if c in cards], 1)
    xn = np.stack([((X[c].astype(float) - mu) / sd).fillna(0).to_numpy(np.float32)
                   for c, (mu, sd) in num_stats.items()], 1)
    return xc, xn


def run_embed(p, dev, Xtr, ytr, Xs, cols, steps, rng, tag, timing=False):
    """Returns (rows/s train, [predictions for each X in Xs], rows/s predict)."""
    torch = _torch()
    discrete = [c for c in cols if c in RAW_CAT or c in FLAGS or c in INT_COLS]
    cat_maps = {c: {v: i + 1 for i, v in enumerate(pd.unique(Xtr[c].astype(object)))} for c in discrete}
    cards = {c: len(cat_maps[c]) for c in discrete}
    num_stats = {c: (float(Xtr[c].mean()), float(Xtr[c].std() or 1.0)) for c in cols if c not in cards}
    m, w = make_embed(p, dev, cols, cards, num_stats)
    xc, xn = embed_arrays(Xtr, cols, cards, cat_maps, num_stats)
    yt = np.asarray(ytr, np.float32)
    bs, n = p["batch"], len(xc)
    opt, sch = _opt(m, p, steps)
    scaler = torch.cuda.amp.GradScaler(enabled=dev == "cuda")
    m.train()
    t0, warm, seen = time.time(), min(20, steps // 5), 0
    for s in range(steps):
        if s == warm:
            if dev == "cuda":
                torch.cuda.synchronize()
            t0, seen = time.time(), 0
        idx = rng.integers(0, n, bs)
        order = torch.from_numpy(rng.permutation(len(cols))).to(dev)
        with torch.autocast(dev, dtype=torch.float16, enabled=dev == "cuda"):
            z = w(torch.from_numpy(xc[idx]).to(dev), torch.from_numpy(xn[idx]).to(dev), order)
        loss = torch.nn.functional.binary_cross_entropy_with_logits(z, torch.from_numpy(yt[idx]).to(dev))
        opt.zero_grad(set_to_none=True)
        scaler.scale(loss).backward()
        scaler.step(opt); scaler.update(); sch.step()
        seen += bs
        if s % max(1, steps // 10) == 0:
            print(f"    [{tag}] step {s}/{steps} loss {loss.item():.4f}", flush=True)
    if dev == "cuda":
        torch.cuda.synchronize()
    rate = seen / max(time.time() - t0, 1e-9)
    m.eval()
    preds, t1, npred = [], time.time(), 0
    with torch.no_grad():
        for X in Xs:
            a_c, a_n = embed_arrays(X, cols, cards, cat_maps, num_stats)
            z = np.zeros(len(a_c))
            for o in range(p["n_orders"]):
                order = torch.from_numpy(rng.permutation(len(cols))).to(dev)
                for a in range(0, len(a_c), p["pred_batch"]):
                    with torch.autocast(dev, dtype=torch.float16, enabled=dev == "cuda"):
                        z[a:a + p["pred_batch"]] += w(torch.from_numpy(a_c[a:a + p["pred_batch"]]).to(dev),
                                                      torch.from_numpy(a_n[a:a + p["pred_batch"]]).to(dev),
                                                      order).float().cpu().numpy() / p["n_orders"]
            preds.append(1 / (1 + np.exp(-z)))
            npred += len(a_c)
    prate = npred * p["n_orders"] / max(time.time() - t1, 1e-9)
    del m, w
    return rate, preds, prate


# ------------------------------------------------------------------ entry point
def _make_ft(p, tok, cols, frames):
    """FieldTokens, or CompactTokens with every frame pre-tokenised so the restricted
    softmax covers every token any row (train, val, test, origin) can produce."""
    if not p.get("compact"):
        return FieldTokens(tok, cols)
    ft = CompactTokens(tok, cols)
    for X in frames:
        ft.rows(X)
    print(f"    llm compact: {len(ft.used_ids()):,} target tokens, {len(ft.cache):,} distinct fields",
          flush=True)
    return ft


def _cols(X):
    return [c for c in RAW_NUM + RAW_CAT if c in X.columns]


def fit_predict_llm(cfg, Xtr, ytr, Xva, yva, Xte, feats_cat):
    import gc
    import os  # noqa: F811
    os.environ.setdefault("PYTORCH_CUDA_ALLOC_CONF", "expandable_segments:True")
    torch = _torch()
    from transformers import AutoTokenizer
    p = cfg["llm_params"]
    dev = "cuda" if torch.cuda.is_available() else "cpu"
    rng = np.random.default_rng(cfg["model_seed"])
    torch.manual_seed(cfg["model_seed"])
    prior = float(np.mean(ytr))
    cols = _cols(Xtr)
    ngpu = torch.cuda.device_count() if dev == "cuda" else 0
    print(f"    llm: device {dev} x{ngpu}, cols {len(cols)}, train {len(Xtr):,}", flush=True)

    if p["replica_only"]:
        # Fold-independent (original rows only): train once, save the weights as kernel
        # output for later kernels to start from, and return the prior for every fold.
        flat = (np.full(len(Xva), prior), np.full(len(Xte), prior), 0)
        if _DONE["timed"]:
            return flat
        _DONE["timed"] = True
        tok = AutoTokenizer.from_pretrained(p["backbone"])
        ft = _make_ft(p, tok, cols, [Xtr, Xva, Xte, load_origin()[0]])
        m, w = make_lm(p, dev, ft)
        train_replica(m, w, ft, p, dev, rng, save_dir=os.path.join(os.environ.get("KOUT", "."), "replica"))
        del m, w
        gc.collect()
        return flat

    if p["time_only"]:
        flat = (np.full(len(Xva), prior), np.full(len(Xte), prior), 0)
        if _DONE["timed"]:
            return flat
        _DONE["timed"] = True
        tok = AutoTokenizer.from_pretrained(p["backbone"])
        ft = _make_ft(p, tok, cols, [Xtr, Xva, Xte, load_origin()[0]])
        n_tr, n_va, n_te = p["full_train_rows"], p["full_val_rows"], p["full_test_rows"]
        sub = Xtr.iloc[: p["time_pred_rows"]]
        t = time.time(); fr = ft.rows(Xtr); tok_rate = len(Xtr) / (time.time() - t)
        lens = [len(build_seq(ft, f, np.arange(len(cols)), "text_first", 0)[0]) for f in fr[:2000]]
        print(f"    TIMING tokenise {tok_rate:,.0f} rows/s; text_first seq len mean {np.mean(lens):.0f} "
              f"max {max(lens)}; vocab cache {len(ft.cache):,}", flush=True)
        for mode in p["modes"]:
            torch.cuda.empty_cache() if dev == "cuda" else None
            if dev == "cuda":
                torch.cuda.reset_peak_memory_stats()
            if mode == "embed":
                tr_rate, _, pr_rate = run_embed(p, dev, Xtr, ytr, [sub], cols, p["time_steps"], rng, "embed")
                passes = p["n_orders"]
            else:
                m, w = make_lm(p, dev, ft, last_only=mode == "text_last")
                tr_rate = train_lm(m, w, ft, fr, np.asarray(ytr), p, mode, dev, p["time_steps"], rng, mode)
                t = time.time()
                score_lm(m, w, ft, fr[: p["time_pred_rows"]], p, mode, dev, prior, rng, p["n_orders"])
                passes = p["n_orders"] * (2 if mode == "text_first" else 1)
                pr_rate = p["time_pred_rows"] * passes / (time.time() - t)
                del m, w
            peak = torch.cuda.max_memory_allocated() / 2**30 if dev == "cuda" else 0
            train_h = n_tr * p["epochs"] / tr_rate / 3600
            score_h = (n_va + n_te) * passes / pr_rate / 3600
            print(f"    TIMING {mode}: train {tr_rate:,.0f} rows/s, score {pr_rate:,.0f} seq/s "
                  f"({passes} passes/row), peak {peak:.1f} GB | per fold at {p['epochs']} ep: "
                  f"train {train_h:.2f} h + score {score_h:.2f} h = {train_h + score_h:.2f} h", flush=True)
            if mode == "text_first" and p["replica_epochs"]:
                print(f"    TIMING replica ({p['replica_rows']:,} orig rows x {p['replica_epochs']} ep): "
                      f"{p['replica_rows'] * p['replica_epochs'] / tr_rate / 3600:.2f} h (once)", flush=True)
            gc.collect()
        return flat

    mode = p["mode"]
    if p["save_weights"] and len(cfg["only_folds"]) != 1:
        raise SystemExit("llm_params.save_weights needs only_folds with exactly one fold "
                         "(KOUT/weights holds one model)")
    over = int(p["pos_oversample"])
    if over != p["pos_oversample"] or over < 1:
        raise SystemExit(f"llm_params.pos_oversample must be an integer >= 1, got {p['pos_oversample']!r}")
    # Training index: every row once, fraud rows `over` times. An epoch is one pass over it.
    y_arr = np.asarray(ytr)
    rep = (np.concatenate([np.arange(len(y_arr)), np.repeat(np.flatnonzero(y_arr == 1), over - 1)])
           if over > 1 else None)
    n_tr = len(Xtr) if rep is None else len(rep)
    steps = max(1, int(p["epochs"] * n_tr / p["batch"]))
    if mode == "embed":
        rate, (pv, pt), _ = run_embed(p, dev, Xtr, ytr, [Xva, Xte], cols, steps, rng, "embed")
        print(f"    llm embed: {rate:,.0f} rows/s", flush=True)
        return pv, pt, steps

    tok = AutoTokenizer.from_pretrained(p["backbone"])
    ft = _make_ft(p, tok, cols, [Xtr, Xva, Xte] + ([load_origin()[0]] if p["replica_epochs"] else []))
    m, w = make_lm(p, dev, ft, last_only=mode == "text_last")
    if mode == "text_first" and p["replica_epochs"]:
        # Replica: GReaT's objective on the original rows first (the generator's own
        # training data), so the classifier starts from a model of the generator.
        if "state" not in _REPLICA:
            train_replica(m, w, ft, p, dev, rng)
            _REPLICA["state"] = {k: v.detach().cpu().clone() for k, v in m.state_dict().items()}
        else:
            m.load_state_dict(_REPLICA["state"])
    fr = ft.rows(Xtr)
    y_tr = y_arr
    if rep is not None:
        fr, y_tr = [fr[i] for i in rep], y_arr[rep]
        print(f"    llm: pos_oversample x{over}: {len(rep):,} training rows per epoch "
              f"({int(y_tr.sum()):,} fraud, {y_tr.mean():.2%}); prior stays {prior:.4%}", flush=True)
    rate = train_lm(m, w, ft, fr, y_tr, p, mode, dev, steps, rng, mode)
    print(f"    llm {mode}: {steps} steps at {rate:,.0f} rows/s", flush=True)
    if p["save_weights"]:
        wdir = os.path.join(os.environ.get("KOUT", "."), "weights")
        os.makedirs(wdir, exist_ok=True)
        m.save_pretrained(wdir)
        with open(os.path.join(wdir, "progress.txt"), "w") as fh:
            fh.write(f"fold {cfg['only_folds'][0]}: {steps} steps ({p['epochs']} epochs, "
                     f"pos_oversample {over}) from {p['init_from'] or p['backbone']}\n")
        print(f"    llm: weights saved to {wdir}", flush=True)
    t = time.time()
    pv = score_lm(m, w, ft, ft.rows(Xva), p, mode, dev, prior, rng, p["n_orders"])
    pt = score_lm(m, w, ft, ft.rows(Xte), p, mode, dev, prior, rng, p["test_orders"] or p["n_orders"])
    print(f"    llm {mode}: scored {len(Xva) + len(Xte):,} rows in {(time.time() - t) / 60:.1f} min", flush=True)
    del m, w
    gc.collect()
    torch.cuda.empty_cache() if dev == "cuda" else None
    return pv, pt, steps
