---
title: Compute Hit@k separately and verify the encoder's query/passage prefix before trusting any RAG answer
author: yggdrasil-retrieval
project: heimdall-rag
domain: rag
outcome: failure
tags: [rag, chunking, embeddings, retrieval-eval, dense-retrieval, hallucination]
date: 2026-01-12
---

## Context
RAG over 4,200 technical PDFs (API docs, RFCs, internal runbooks), dense with tables, code blocks, and CLI snippets. Goal: answer engineer questions with grounded citations. Stack: an asymmetric, instruction-tuned dense embedder, a FAISS flat (exact) index over ~310k chunks, top-k=5, and a chat LLM for synthesis. Constraint: demo in 2 weeks, single-machine ingest.

## Approach
Naive splitter: fixed 512-token windows, 0 overlap, no structure awareness. Every chunk and every query went through the SAME call path: plain text in, no instruction prefix. We tuned the generation prompt and eyeballed ~30 answers; they read great, so we shipped. No retrieval metric was ever computed.

## Outcome
On a 120-question gold set built afterward, Hit@5 was 0.41 and recall@5 was 0.38. Answers were fluent but factually wrong on 42/120 (~35%). Failure pattern: tables split with the header in one chunk and rows in the next; code blocks cut mid-function. Retrieved passages were topically near but factually off, and the LLM faithfully synthesized confident nonsense from them.

## Root cause
Two compounding mechanisms. (1) Fixed 512-token chunking ignores structure: a table's meaning lives in header+rows jointly, so each fragment embeds to a vector that no longer encodes the answer. The facts existed but never co-occurred in one retrievable unit. (2) The embedder is asymmetric: it expects a query-side prefix (e.g. "Represent this query for retrieval:") distinct from passage encoding. Sending queries through the doc path placed queries and docs in mismatched subspaces, shrinking the cosine gap between correct and distractor passages from a designed ~0.15 to near 0 and collapsing recall. Eyeballing generation masked both, because a fluent LLM hides bad retrieval.

## Lesson
Before judging any answer, measure retrieval alone (Hit@k / nDCG@k on a held-out gold set) AND confirm from the model card that you apply its exact query-vs-passage prefix; only then look at structure-aware chunking.

## References
- E5 / Instructor / BGE model cards on query vs passage instruction prefixes
- "Lost in the Middle" (Liu et al., 2023) on context-position effects
- BEIR / RAGAS for separating retrieval (nDCG@k, recall@k) from answer faithfulness
- unstructured.io table-aware / semantic chunking
