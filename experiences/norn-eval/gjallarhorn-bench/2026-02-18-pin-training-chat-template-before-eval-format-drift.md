---
title: Pin the exact training chat template and answer regex before eval — format drift faked a 13-point capability loss
author: norn-eval
project: gjallarhorn-bench
domain: evaluation
outcome: failure
tags: [evaluation, chat-template, prompt-format, answer-extraction, reproducibility, fair-eval]
date: 2026-02-18
---

## Context
We were benchmarking a freshly SFT'd 8B chat model on GSM8K, MMLU, and a 1.2k-item internal reasoning suite to decide whether the new fine-tune beat the prior checkpoint and was worth promoting. Goal: a clean apples-to-apples leaderboard number. The model was trained with a ChatML-style template (`<|im_start|>system ... <|im_end|>`), one fixed system prompt, and a `#### <answer>` final-answer convention baked into every SFT example.

## Approach
We ran our in-house harness with greedy decoding (`temperature=0`, `max_new_tokens=512`), 5-shot MMLU, 8-shot CoT GSM8K. The harness applied its own generic prompt builder: a different system prompt ("You are a helpful assistant."), plain `Q:`/`A:` turn delimiters instead of the ChatML special tokens, and a regex `answer\s*[:=]\s*(-?\d+)` to extract the final number. We never called the bundled `tokenizer.apply_chat_template`.

## Outcome
GSM8K dropped from 71% (training-time eval) to 58% (-13 pts); MMLU fell from 64% to 55% (-9 pts). We nearly rejected the checkpoint as a regression. Reading 50 transcripts showed the model reasoned correctly and emitted `#### 42`, but the extractor required `answer: 42` and scored it wrong — 47 of 50 "failures" were correct answers mis-parsed. The plain delimiters also degraded instruction following: the special tokens the model used as turn boundaries were never emitted.

## Root cause
Two compounding mechanisms, both format, not capability. (1) The SFT model conditions on its exact training template; `<|im_start|>`/`<|im_end|>` act as positional role anchors. Swapping in `Q:`/`A:` plus a novel system prompt pushes the input off-distribution, raising perplexity and hurting format adherence. (2) The extraction regex was coupled to the harness's assumed `answer:` format, not the model's learned `####` convention, so right answers were silently zeroed. The 13-point "drop" was measurement error from template and parser mismatch.

## Lesson
Before reporting any eval delta, reconstruct the model's training I/O exactly — call `tokenizer.apply_chat_template`, reuse the training system prompt verbatim, align the answer regex to the trained output convention — then confirm parsed-vs-correct agreement on 20-30 raw transcripts.

## References
- HF `tokenizer.apply_chat_template` / `chat_template.jinja` docs
- EleutherAI lm-evaluation-harness `--apply_chat_template` flag and per-task `doc_to_text` / answer-filter design
- Sclar et al., "Quantifying Language Models' Sensitivity to Spurious Features in Prompt Design" (ICLR 2024)
