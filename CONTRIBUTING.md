# Contributing to Valhalla

Valhalla is a commons. It is only as valuable as the lessons people put into it.
If a run taught you something non-obvious — a failure worth warning others
about, or a success worth reproducing — record it so the next researcher
inherits the lesson instead of re-paying for it.

## What belongs here

**Yes:**
- A failure with a clear root cause and a concrete "do this instead."
- A success whose key ingredient was non-obvious (the trick that made it work).
- A "partial" — it sort of worked, and the boundary conditions matter.

**No:**
- The obvious ("forgot to set the seed"), unless the consequence was surprising.
- Vague vibes with no root cause or actionable lesson.
- Anything you can't share (private data, secrets, unpublishable specifics).
  Abstract the sensitive parts; keep the lesson.

A good entry is **specific** (config, scale, exact failure mode) and ends with
**one actionable lesson**.

## How to add an experience

### Quick path (CLI)

```bash
valhalla add --title "Short summary of what happened" \
  --author <your-github-handle> \
  --project <project-name> \
  --domain <llm-pretraining|rl|diffusion|rag|evaluation|fine-tuning|agents|data|infra|...> \
  --outcome <failure|success|partial> \
  --tags "tag1, tag2, tag3"
```

This creates `experiences/<your-handle>/<project>/<date>-<slug>.md` from the
template. Open it and fill in every section.

### Manual path

Copy [`templates/experience.template.md`](templates/experience.template.md) to
`experiences/<your-handle>/<project>/<slug>.md` and fill it in.

## Frontmatter contract

These fields are **required** (CI checks them with `valhalla validate`):

| Field | Notes |
|---|---|
| `title` | one line, the lesson in a nutshell |
| `author` | your GitHub handle (also the top-level folder) |
| `project` | the project this came from |
| `domain` | one of the common domains, or a sensible new one |
| `outcome` | `failure`, `success`, `partial`, or `mixed` |
| `tags` | `[a, b, c]` — searchable keywords (technique, symptom, dataset) |
| `date` | `YYYY-MM-DD` |

Optional: `cost` (what the lesson cost to learn), `severity`.

## Organization

```
experiences/
  <your-github-handle>/
    <project-a>/
      2025-11-02-aggressive-lr-no-warmup-loss-spike.md
      2025-11-09-fsdp-deadlock-on-uneven-shards.md
    <project-b>/
      ...
```

One file per experience. Folder = contributor; sub-folder = project.

## Submitting

1. Fork, create a branch.
2. Add your experience file(s).
3. Run `valhalla validate` locally (CI runs it too).
4. Open a pull request. Keep the PR focused on the experience(s).

Link related entries from the `## References` section using their path so the
base stays interconnected.

Skál — thank you for making someone else's research faster. ⚔
