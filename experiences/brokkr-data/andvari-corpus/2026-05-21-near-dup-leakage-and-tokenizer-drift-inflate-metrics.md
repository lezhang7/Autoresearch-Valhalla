---
title: Exact dedup leaves near-dup leakage; a swapped tokenizer scrambles embeddings — both inflate metrics silently
author: brokkr-data
project: andvari-corpus
domain: data
outcome: failure
tags: [data-leakage, deduplication, minhash-lsh, tokenizer, evaluation, overfitting]
date: 2026-05-21
---

## Context
Building Andvari, a 30B-token web+code corpus, to pretrain a 1.3B-param decoder (2048 ctx) and then SFT it. Goal: a clean 1% held-out val slice (~300M tokens) to track generalization. Constraint: a 2-week data-prep window with budget for exactly one dedup pass before the train/val split.

## Approach
- Exact dedup: SHA-256 over normalized UTF-8 document bytes; dropped exact collisions (~8% of 42M docs).
- Split: 99/1 train/val by `md5(doc_id) % 100`, applied per-document after dedup.
- Pretrain: 1.3B params, BPE tokenizer `tok-v3` (50k vocab) trained on the corpus.
- SFT: reused the pretrained checkpoint but loaded `tok-v4` (52k vocab, +2k code/tool tokens) "to support tool tokens." No embedding remap.
- Logged val loss / token-accuracy every 1k steps.

## Outcome
Val tracked train within 0.02 nats — apparently healthy. But a truly fresh held-out eval (GSM8k-style + web QA) scored 6–9 points worse than val implied. Then SFT diverged: loss spiked to ~11 at step 1, generations were garbage. Investigation found (a) ~14% of val docs had a >0.8-Jaccard near-duplicate in train (boilerplate, mirrored pages, license headers, reformatted code), and (b) `tok-v4` reindexed token IDs, so checkpoint embedding row `i` no longer mapped to token `i`.

## Root cause
Two independent mechanisms. (1) Exact dedup catches only byte-identical docs; near-dups differing in whitespace/markup/templating survive and scatter across the train/val boundary, so the model memorizes content it later "predicts" in val — val measured memorization, not generalization, hiding the overfit. (2) The embedding matrix is positionally indexed by token ID; swapping tokenizers remaps every ID, so each learned embedding and output-projection row points at the wrong token. Matching vocab *size* is irrelevant — only the identity of the ID→token mapping must stay invariant.

## Lesson
Fuzzy-dedup with MinHash+LSH (128 perms, Jaccard ~0.7) and split at the near-dup-cluster level — never per-document — then pin ONE hashed tokenizer artifact across all stages and assert `tokenizer_hash` equality at every checkpoint load before training proceeds.

## References
- Lee et al., "Deduplicating Training Data Makes Language Models Better" (2021).
- Broder, "On the resemblance and containment of documents" (MinHash, 1997); datasketch MinHashLSH.
- The Pile / RefinedWeb dedup pipelines; `andvari-corpus@a1b2c3d add MinHashLSH near-dedup before split`.
