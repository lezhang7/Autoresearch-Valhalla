---
title: Default to bf16 (no loss scaler) for transformer pretraining on Ampere+; fp16's ~65504 ceiling causes deep-layer activation overflow
author: mimir-lab
project: odin-1b3
domain: llm-pretraining
outcome: failure
tags: [mixed-precision, fp16, bf16, loss-scaling, nan-debugging, transformer-pretraining]
date: 2025-10-22
---

## Context
We pretrained odin-1b3, a 1.3B-param decoder-only transformer (24 layers, d_model=2048, 16 heads, pre-LN, GELU MLPs), on a ~300B-token web+code mixture. Hardware: 32x A100-80GB with ZeRO-2 and tensor-parallel degree 2. The A100s natively support bf16, but the run was launched in fp16 mixed precision on the reasoning that fp16 with dynamic loss scaling is "the same thing and saves a bit of memory." Target was a 3-week run on a tight budget.

## Approach
- Precision: fp16 compute, fp32 master weights and AdamW states (lr=2e-4, 2000-step warmup, cosine decay).
- Dynamic loss scaler: init 2^16, growth interval 1000, backoff factor 0.5.
- Global batch 1M tokens, seq len 4096.
- No attention-logit soft-capping, no QK-norm.

## Outcome
Training ran cleanly for ~6k steps, then the loss scaler started thrashing: it climbed to 2^15, hit an inf/NaN grad, halved to 2^4-2^7, recovered, and repeated. Each overflow skipped the optimizer update, dropping effective throughput ~25% (from ~1.05 to ~0.79 steps/s). At ~step 40k the scaler bottomed out at 2^0 against persistent NaNs it could not back off from; loss spiked from 2.6 to NaN within ~5 steps and the run died. We burned ~4 days (and ~$11k of compute) bisecting data, dropping lr to 1e-4, and clipping grads to 1.0 before pinning the cause on precision.

## Root cause
fp16 has 5 exponent bits, capping representable magnitude at ~65504. In deep pre-LN transformers the residual stream and attention logits grow roughly with depth, and by layer ~20+ a few activations exceed 65504, producing inf -> NaN in the forward pass. Dynamic loss scaling only rescales gradients to fight *backward underflow*; it does nothing for *forward overflow*. Worse, the scaler is global: one overflowing layer forces a backoff that starves all other layers, hence the oscillation. bf16 shares fp32's 8 exponent bits (range ~3.4e38), so these activations never overflow; its fewer mantissa bits cost precision that pretraining tolerates. The "memory savings" were imaginary: both formats are 16-bit.

## Lesson
On Ampere or newer, pretrain in bf16 with no loss scaler by default; only use fp16 on hardware lacking bf16, and then add attention-logit soft-capping and QK-norm. First diagnostic: a dynamic loss scaler that repeatedly halves means forward-activation overflow, not gradient underflow.

## References
- Micikevicius et al., "Mixed Precision Training" (2017), arXiv:1710.03740
- Kalamkar et al., "A Study of BFLOAT16 for Deep Learning Training" (2019), arXiv:1905.12322
- PaLM / Gemma technical reports on attention-logit soft-capping and bf16 stability
- NVIDIA Apex / DeepSpeed dynamic-loss-scaler documentation
