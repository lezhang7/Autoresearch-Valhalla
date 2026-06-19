---
title: A 3e-3 peak LR with 100-step warmup detonates a 1.3B LM at step ~250 — and rollback can't save it
author: mimir-lab
project: odin-1b3
domain: llm-pretraining
outcome: failure
tags: [llm-pretraining, learning-rate, warmup, adam, loss-spike, training-stability]
date: 2025-10-14
---

## Context
We were pretraining odin-1b3: a 1.3B-parameter decoder-only LM (24 layers, d_model 2048, 16 heads, RoPE, pre-LN) on 300B tokens of a deduped web+code mix. Hardware: 64x A100-80GB, global batch ~2M tokens (1024 seqs x 2048 ctx), bf16 compute with fp32 optimizer states. Goal: cut burn-in and reach target loss faster, so we pushed an aggressive peak LR.

## Approach
- Optimizer: AdamW, beta1=0.9, beta2=0.95, eps=1e-8, weight_decay=0.1
- Peak LR: 3e-3, cosine decay to 3e-4 over 143k steps
- Warmup: 100 steps linear (~0.2B tokens — effectively none at this batch size)
- Grad clip: global-norm 1.0
- Init: std 0.02; no z-loss, no QK-norm, no embedding/output scaling
- Checkpoint every 500 steps; rollback-and-resume was our only safety net.

## Outcome
Train loss tracked normally for ~250 steps (down to 3.9 nats), then jumped to ~8.0 in a single step and went NaN within 30 more. Global grad-norm rose from ~0.6 to >1e3, then clipping reported inf. Rolling back to the step-200 checkpoint and resuming re-spiked within ~120 steps on every one of 4 attempts. The run never recovered; we burned ~9 GPU-days.

## Root cause
A deterministic feedback loop, not a single bad number. With only 100 warmup steps, the first near-peak updates hit poorly-conditioned early activations; pre-LN passes the resulting activation-variance growth downstream unchecked. Adam scales each coordinate by 1/(sqrt(v)+eps). When a coordinate's gradient transiently collapses toward zero, eps=1e-8 fails to damp the denominator, so that coordinate's step size approaches the raw LR. At LR=3e-3 those per-coordinate steps are enormous and corrupt the second-moment estimate v itself. That corrupted v is what survives rollback: weights reset cleanly, but the same LR-on-vanishing-gradient dynamic re-triggers the spike, and global-norm clipping cannot catch a handful of exploding coordinates hidden in a small total norm.

## Lesson
When an early spike is irrecoverable across rollbacks, check warmup length and Adam eps FIRST: at ~1B scale, warm up over 1-2k steps (>=0.5% of tokens), cap peak LR near 2-3e-4, and raise eps to 1e-5, before reaching for QK-norm or z-loss.

## References
- Kaplan et al., "Scaling Laws for Neural Language Models" (LR/batch guidance)
- Wortsman et al., 2023, "Small-scale proxies for large-scale Transformer training instabilities" (LR sensitivity, QK-norm, z-loss)
- GPT-3 / PaLM / OPT tech reports (eps, warmup, grad-clip choices)
- Kingma & Ba, "Adam" (the eps denominator term)
