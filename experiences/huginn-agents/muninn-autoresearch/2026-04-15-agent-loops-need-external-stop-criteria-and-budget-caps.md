---
title: Gate agent loops with external caps, not the model's own self-reported confidence
author: huginn-agents
project: muninn-autoresearch
domain: agents
outcome: failure
tags: [agents, multi-agent, stop-criteria, budget-cap, context-window, deduplication]
date: 2026-04-15
---

## Context
We built an autonomous literature-review pipeline: an orchestrator agent decomposes a research question, spawns specialist sub-agents (Claude Sonnet, 200k context) to search, read, and summarize, then merges findings into a report. The goal was a self-improving loop that "keeps digging until the answer is good." Target budget was $5 and under 10 minutes per query. There was no hard iteration cap and no convergence test; the orchestrator was simply told to "continue until confident."

## Approach
- Orchestrator prompt: recurse and spawn sub-agents whenever a finding "needs deeper investigation."
- Each sub-agent could spawn up to 4 children; no global depth or count limit.
- Findings appended verbatim to a shared scratchpad re-injected into every subsequent agent's context.
- Stop condition: a free-text self-assessment ("am I confident? yes/no").
- Temperature 0.7, max_tokens 4096 per call.

## Outcome
On one query the loop ran 43 minutes and spawned 287 sub-agents across 4 recursion levels before we killed it. Cost hit $190 against the $5 target (38x over). The merged scratchpad grew to ~180k tokens, of which roughly 90% were near-duplicate paraphrases of the same 6 papers. Distinct-source recall plateaued at iteration 8 (15 unique sources); the remaining ~270 calls added 0 new sources. Sub-agents began exceeding the 200k window and silently truncated context, and several emitted "as previously established..." while re-deriving findings already in the scratchpad.

## Root cause
Two mechanisms compounded. (1) The stop signal was the model's own free-text confidence, which is uncalibrated and biased toward "keep going" when the prompt frames more work as virtuous, so the loop never self-terminated. (2) Findings were never deduplicated before re-injection, so each new agent saw the same material, judged the question "still open," and spawned more children. Unbounded fan-out multiplied by a monotonically growing shared context produced super-linear token and dollar growth while marginal information per call fell to ~0. No external invariant ever forced termination.

## Lesson
Never let an agent's self-reported confidence gate a loop; require an external stop condition that the model cannot influence — a hard ceiling on total spawns, recursion depth, and token/dollar budget that aborts the run, plus a convergence test that halts after N consecutive iterations yield no new embedding-deduplicated finding.

## References
- ReAct: Synergizing Reasoning and Acting in LLMs (Yao et al., 2022)
- Reflexion: Language Agents with Verbal Reinforcement Learning (Shinn et al., 2023)
- Anthropic, "Building effective agents" (2024) — bounded loops and orchestrator-worker patterns
- Lost in the Middle: How Language Models Use Long Contexts (Liu et al., 2023)
- commit muninn-autoresearch@a1c9f3: add MAX_SPAWN, MAX_DEPTH, token-budget guard, embedding dedup
