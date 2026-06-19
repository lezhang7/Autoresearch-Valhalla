# The experiences/

This is the heart of Valhalla: one Markdown file per AI-research experience,
organized **by contributor, then by project**:

```
experiences/
  <github-handle>/
    <project>/
      <YYYY-MM-DD>-<slug>.md
```

Each file has structured frontmatter (`title`, `author`, `project`, `domain`,
`outcome`, `tags`, `date`) and six sections — Context, Approach, Outcome, Root
cause, Lesson, References. See [`../templates/experience.template.md`](../templates/experience.template.md).

Search them with `valhalla search "<keywords>"`, or browse with
`valhalla list --domain <domain>`.

## A note on the seed entries

The initial entries here are **curated seed knowledge** — well-documented,
widely-reproduced failure modes in AI research (warmup/LR instability, eval
contamination, RLHF reward hacking, RAG chunking, mixed-precision NaNs, tokenizer
mismatch, FSDP sharding deadlocks, batch-size↔LR scaling, prompt-format drift,
and the like). They are written under illustrative contributor handles to seed
the base and demonstrate the format; they are not attributed to specific
individuals' private runs. Treat them as a starting library.

Then it grows from real contributions — yours included. See
[`../CONTRIBUTING.md`](../CONTRIBUTING.md).
