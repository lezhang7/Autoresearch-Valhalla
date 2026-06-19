---
title: "Uneven data sharding deadlocks FSDP: short ranks exit the loop and stop joining collectives, so long ranks hang until NCCL times out"
author: fenrir-systems
project: sleipnir-train
domain: infra
outcome: failure
tags: [fsdp, nccl, distributed-training, deadlock, data-sharding, gradient-checkpointing, spmd]
date: 2025-12-08
---

## Context
Pretraining a 7B decoder on 4 nodes x 8 H100 (32 ranks) with PyTorch FSDP (FULL_SHARD), bf16, full activation checkpointing on all 32 transformer blocks, global batch 1024, seq len 4096. The corpus was a custom mixture of 9,984,011 examples loaded via `DistributedSampler` over a map-style dataset. Its length was not divisible by 32, so we set `drop_last=False` on both the sampler and the DataLoader to avoid discarding ~31 examples/epoch.

## Approach
Per-rank DataLoader, `DistributedSampler(dataset, num_replicas=32, rank=r, drop_last=False)`, NCCL default `timeout=1800s` (30 min). With per-rank batch 32, most ranks got 9,750 batches but a few got 9,749. Activation checkpointing re-runs the forward in backward, so each step issues ~64 extra all-gather/reduce-scatter calls per block. Training was clean on 1 node; on 4 nodes it hung intermittently, usually within ~1-2 steps of an epoch boundary, sometimes after 6+ hours.

## Outcome
Hang followed by `Watchdog caught collective operation timeout: WorkNCCL(... OpType=ALLGATHER ...) ran for 1800000 milliseconds before timing out`, then process abort. py-spy dumps showed 29-30 ranks parked in `c10d::ProcessGroupNCCL` inside an FSDP all-gather, while 2-3 ranks had already exited the loop and were stuck in the epoch-end eval/checkpoint barrier. GPU util sat at 100% on waiting ranks (busy-wait spin), so monitoring read it as "still training" — 30 min of H100 time burned per stall.

## Root cause
NCCL collectives are SPMD: every rank must call the same collective the same number of times. With `drop_last=False` over a non-divisible dataset, ranks got different iteration counts (9,750 vs 9,749). The short ranks exited the training loop one step early and advanced to the epoch barrier; the long ranks then issued an all-gather with no peers left to match it — a true deadlock, not slowness. Gradient checkpointing multiplied per-step collectives ~33x, widening the mismatch window, and the 1800s timeout merely deferred the visible crash.

## Lesson
Enforce identical step counts on every rank before training: set `drop_last=True` (or pad to a multiple of world size), then assert `len(loader)` matches across ranks via a startup all-reduce — fail loudly if not. Run with a short NCCL `timeout` (e.g. 120s) and `TORCH_NCCL_ASYNC_ERROR_HANDLING=1` so mismatches abort in minutes; to localize a live hang, py-spy every rank and diff stacks — the odd rank out is the culprit.

## References
- PyTorch FSDP docs and `torch.distributed` collective semantics (SPMD invariant).
- `torch.utils.data.distributed.DistributedSampler` `drop_last` padding behavior.
- NCCL watchdog: `TORCH_NCCL_ASYNC_ERROR_HANDLING`, `TORCH_NCCL_BLOCKING_WAIT`.
- DeepSpeed ZeRO and Megatron-LM share the same even-sharding requirement.
- py-spy `dump --pid` for hung-rank stack diffing.
