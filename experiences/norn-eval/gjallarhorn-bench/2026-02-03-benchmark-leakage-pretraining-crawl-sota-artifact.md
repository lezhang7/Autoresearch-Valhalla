---
title: Benchmark test items leaked into the pretraining crawl turn a "SOTA" win into a measurement artifact
author: norn-eval
project: gjallarhorn-bench
domain: evaluation
outcome: failure
tags: [data-contamination, evaluation, benchmark-leakage, decontamination, n-gram-overlap, held-out-eval]
date: 2026-02-03
---

## Context
We pretrained a 13B dense model on a 2.1T-token corpus (~60% CommonCrawl-derived web, snapshots through 2025-Q3) and evaluated on a popular public QA/reasoning benchmark (4,012 held-test items, 4-way multiple choice). The goal was a clean apples-to-apples SOTA claim for an internal release review. Reported score: 88.4%, beating the prior best of 81.0% by 7.4 points — a suspicious jump for a model that scored within 1-2 points of baselines on adjacent tasks.

## Approach
Standard lm-eval-harness, 5-shot, greedy decoding, fixed prompt template. We did NOT decontaminate the pretraining corpus against this benchmark before training. The benchmark had been released publicly with its test split (questions + answer keys + rationales), and that split had been scraped into 40+ websites, leaderboard mirrors, GitHub repos, and forums that landed in our crawl.

## Outcome
A 13-gram overlap scan (normalized: lowercased, whitespace/punctuation-collapsed) between each test item and the training shards showed 31% of test questions had a >=13-gram exact match in pretraining. On those contaminated items accuracy was 96.7%; on the clean 69% it was 71.2%. We then authored 500 fresh held-out variants (same skill, same difficulty, never published). The model scored 72.9% on them — 8.1 points BELOW the 81.0% "prior SOTA." The headline 7.4-point win was almost entirely memorized leakage.

## Root cause
Verbatim test strings reach the crawl via mirrors, forums, and answer-key repos, so the model memorizes question-answer pairs and recalls them at eval time. The benchmark then measures training-text recall, not generalization. The 25.5-point accuracy gap between overlapping and clean items is the mechanistic fingerprint. One dirty pretraining snapshot is sufficient: decontaminating only the fine-tuning data does nothing once the strings are already memorized during pretraining.

## Lesson
Before reporting any benchmark number, run a normalized >=13-gram overlap scan of the FULL pretraining corpus against the test split, then re-score on the clean subset and on freshly authored unpublished variants — treat that held-out number as the real score.

## References
- Brown et al., "Language Models are Few-Shot Learners" (GPT-3), contamination analysis, 2020.
- Dodge et al., "Documenting the English Colossal Clean Crawled Corpus (C4)", 2021.
- Sainz et al., "NLP Evaluation in Trouble: Data Contamination", 2023.
- lm-evaluation-harness decontamination utilities; commit-style ref: gjallarhorn-bench@decontam/ngram-scan
