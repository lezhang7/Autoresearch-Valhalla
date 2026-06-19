---
title: Checkpoints must serialize full training state (optimizer/scheduler/RNG/dataloader), not just weights, or resumes silently diverge
author: fenrir-systems
project: sleipnir-train
domain: infra
outcome: success
tags: [checkpointing, reproducibility, optimizer-state, training-resume, infra]
date: 2025-12-20
---

## Context
We pretrained a 1.3B decoder-only LM on 300B tokens across 256 A100s: global batch 4M tokens, AdamW (lr 3e-4, beta1 0.9, beta2 0.95, wd 0.1), cosine schedule with 2k warmup over 72k total steps. Our spot cluster preempts runs roughly every 4-6 hours, so resume-from-checkpoint must be bit-for-bit identical to an uninterrupted run; otherwise ablations and regression attribution are untrustworthy.

## Approach
The checkpointer saved only `model.state_dict()` every 2k steps and, on resume, reloaded weights and parsed the step counter from the filename. We assumed weights were the whole state. To validate, we ran a control: train uninterrupted to step 20k, then compare against a run killed at 10k and resumed to 20k.

## Outcome
The resumed run diverged within 50 steps: per-token loss differed in the 3rd significant figure, val loss drifted ~0.02 nats by step 20k, and weight tensors differed well beyond fp32 epsilon (~1e-3 max abs). No crash, just a silently different model. After also saving optimizer moments, scheduler `last_epoch`, all RNG states (Python/NumPy/torch/CUDA, per rank), and the dataloader sampler offset, resume became bit-reproducible: identical loss curve and matching weight checksums to 20k.

## Root cause
A resume is deterministic only if it restores every piece of mutable state the next step reads. AdamW's update divides by `sqrt(v_hat) + eps` using per-parameter first/second moments (m, v); reloading weights with m=v=0 resets bias correction, so the first post-resume steps take inflated, effectively re-warmed step sizes, perturbing every subsequent update. The scheduler likewise recomputed lr from a reset step index, RNG reseeding changed dropout masks, and the dataloader restarted from shard 0, re-showing already-seen tokens. Each is hidden Markov state; dropping any one yields a different (still plausible) optimization trajectory.

## Lesson
Treat a checkpoint as the complete training state, then gate it with a test: save and restore optimizer moments, scheduler step, all per-rank RNG states, and exact dataloader position, and block merges on a kill-and-resume vs uninterrupted control asserting bit-identical loss and weight checksums.

## References
- PyTorch checkpointing guide: save `optimizer.state_dict()` alongside `model.state_dict()`.
- Kingma & Ba, "Adam: A Method for Stochastic Optimization" (moment estimates and bias correction).
- `torch.use_deterministic_algorithms`, per-rank RNG save/restore, and resumable `DistributedSampler`/data iterators.
