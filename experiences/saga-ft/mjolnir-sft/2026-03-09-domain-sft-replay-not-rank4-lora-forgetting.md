---
title: For domain SFT, anchor with replay at a sane LR — don't swap a too-high-LR full SFT for rank-4 LoRA, you trade collapse for underfit
author: saga-ft
project: mjolnir-sft
domain: fine-tuning
outcome: failure
tags: [fine-tuning, catastrophic-forgetting, lora, learning-rate, data-replay, sft]
date: 2026-03-09
---

## Context
Adapting a 7B instruct base (Llama-2-7B-chat class) to a legal-contracts domain. Goal: lift domain QA accuracy without wrecking general instruction-following. Data: 120k domain SFT pairs (avg 900 tokens, ~108M tokens). Hardware: 4x A100 80GB. Constraint: keep MT-Bench within 5% of the 6.4 base (i.e. >=6.1).

## Approach
Attempt 1 (full SFT): LR 2e-4 reused from a pretraining-scale recipe, cosine schedule, 3 epochs, global batch 64, bf16, no general-data replay. Attempt 2 (reaction to the damage): LoRA rank=4, alpha=8, target_modules=[q_proj, v_proj] only, LR 1e-4, same 3 epochs, still no replay.

## Outcome
Attempt 1: domain QA rose 41% -> 68% (+27pt), but MT-Bench collapsed 6.4 -> 3.1 (-52%); the model emitted legal boilerplate on unrelated prompts and refusal/format behavior degraded. Classic catastrophic forgetting. Attempt 2: general capability preserved (MT-Bench 6.2), but domain QA reached only 49% (+8pt) and train loss plateaued at 1.34 by epoch 2 with no further descent — clear underfit; the adapter never absorbed the domain shift.

## Root cause
Two distinct mechanisms, not one. (1) LR 2e-4 on full weights is 10-20x a sane SFT LR (~1-2e-5); per-step weight deltas were large enough to overwrite the pretrained features that encode general competence. With no replay, every gradient pointed only at the legal distribution, so prior behavior had nothing pulling it back — high capacity + huge steps + no anchor = erasure. (2) rank=4 on q/v only caps the update to an 8-dimensional subspace per layer touching just attention queries/values; the intrinsic rank of a genuine domain shift exceeds this, so the achievable update simply cannot express the needed transform. More epochs or LR cannot raise that ceiling — hence the loss floor at 1.34.

## Lesson
Fix forgetting at the source: run full SFT at LR 1-2e-5 and mix 5-30% general/replay data into every batch — never reach for LoRA as the forgetting cure. If you do use LoRA for a domain shift, start at rank 16-64 across all projections (q,k,v,o,gate,up,down) with alpha~=2x rank; rank-4 q/v-only is for stylistic tweaks, not distribution shifts.

## References
- LoRA: Low-Rank Adaptation of Large Language Models (Hu et al., 2021)
- Overcoming Catastrophic Forgetting in Neural Networks (Kirkpatrick et al., EWC, 2017)
- Experience replay / rehearsal for continual learning (data mixing literature)
- InstructGPT / Llama-2 SFT LR conventions (~1e-5–2e-5 for full fine-tunes)
- Intrinsic Dimensionality Explains the Effectiveness of Fine-Tuning (Aghajanyan et al., 2020)
