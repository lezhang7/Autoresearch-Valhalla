---
name: valhalla
description: Use BEFORE committing to an AI/ML research direction, experimental design, training-run config, or autoresearch agent's next step — and when debugging a failing run (loss spikes/NaNs, eval that looks too good, RL reward hacking, RAG/retrieval quality, fine-tuning regressions, distributed-training hangs). Searches Valhalla, a shared knowledge base of others' AI-research experiences (failures and successes with root cause + lesson), so you avoid repeating known dead ends. Also use to record a new experience after a run resolves. Triggers on "design this experiment", "what learning rate/batch size", "why is my training diverging", "plan the research", "ablation", "is this eval contaminated", "should we try X approach", autoresearch / agentic-research loops.
---

# Valhalla — stand on the shoulders of failed research

Valhalla is a shared, version-controlled knowledge base of AI-research
**experiences**: what someone tried, whether it failed or worked, the root
cause, and the lesson — organized by contributor and project. Its purpose is
simple: **in the age of large-scale agent-driven research, do not walk a failed
path twice.** Before you spend GPU-hours (or the user's patience) on a
direction, check whether someone already learned the lesson the hard way.

## When to consult Valhalla (do this proactively)

Query Valhalla *before*, not after, you would otherwise act — at these moments:

- **Designing an experiment or research plan** — before proposing an approach,
  search for the technique, the dataset, and the failure mode.
- **Choosing a config** — learning rate, batch size, optimizer, precision,
  warmup, context length, parallelism strategy.
- **Debugging** — loss spikes / NaNs, divergence, OOM, eval scores that look
  too good (contamination?), RL reward hacking, retrieval quality, fine-tuning
  regressions, distributed deadlocks.
- **Each step of an autoresearch / agentic-research loop** — before the agent
  picks its next action, consult prior experiences in the same domain.
- **Before an expensive or hard-to-reverse run** — a 30-second search can save
  a multi-day run.

## How to query

The CLI is bundled with this skill. Prefer the plugin-relative path; fall back
to PATH or a direct `python3` invocation.

```bash
# When installed as a Claude Code plugin:
python3 "${CLAUDE_PLUGIN_ROOT}/bin/valhalla" search "<keywords>"

# When installed via install.sh (on PATH):
valhalla search "<keywords>"
```

Useful forms:

```bash
valhalla search "learning rate warmup loss spike" --outcome failure
valhalla search "rlhf reward hacking" --domain rl
valhalla search "eval contamination" --limit 8
valhalla show <path-from-results>          # read one in full
valhalla list --domain llm-pretraining     # browse a domain
valhalla stats                             # what knowledge exists
```

**Search smart:** issue 2–4 short, varied queries (the technique, the symptom,
the dataset, the domain) rather than one long sentence — keyword overlap is what
ranks. Read the `lesson →` line of each hit; open the most relevant with
`valhalla show`.

## How to use what you find

1. Read the relevant experiences, **failures first**.
2. State explicitly in your plan which pitfalls you are avoiding and how, and
   **cite the experience path** (e.g. `experiences/<user>/<project>/<file>.md`)
   so the user can trace the reasoning.
3. If an experience contradicts your intended approach, surface it to the user
   before proceeding rather than silently overriding it.
4. If nothing matches, say so briefly and proceed — absence of a record is not
   evidence the path is safe.

## Contribute back (close the loop)

When a run resolves with a **non-obvious** lesson — a failure worth warning
others about, or a success worth reproducing — record it so the next researcher
inherits it:

```bash
valhalla add --title "..." --author <handle> --project <name> \
  --domain <domain> --outcome failure --tags "tag1, tag2"
# then fill in the sections, and: git commit && git push  (or open a PR)
```

Good entries are specific (config, scale, exact failure mode) and end with one
actionable lesson. Skip the trivial and the obvious — Valhalla is for the
lessons that cost something to learn.

## The philosophy

Every failed run that goes unrecorded is a lesson the field has to re-learn.
Valhalla turns one researcher's dead end into everyone's shortcut. Consult it
before you act; contribute to it after you learn.
