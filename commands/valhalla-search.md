---
description: Search Valhalla for AI-research experiences (failures & successes) relevant to a query
argument-hint: <keywords>  e.g. "learning rate warmup loss spike"
allowed-tools: Bash(python3 *), Bash(valhalla *), Read
---

Search the Valhalla experience base for prior AI-research experiences relevant to: **$ARGUMENTS**

Run the bundled CLI (try the plugin path first, then fall back to PATH):

```bash
python3 "${CLAUDE_PLUGIN_ROOT}/bin/valhalla" search $ARGUMENTS --limit 8 || valhalla search $ARGUMENTS --limit 8
```

Then:
1. Summarize the most relevant hits, **failures first**, each with its lesson and its `experiences/...` path.
2. If the user is mid-task, state which pitfalls apply to what they're doing and how to avoid them.
3. If a strong hit is worth reading in full, run `valhalla show <path>`.
4. If nothing matches, say so plainly — and suggest recording a new experience with `/valhalla-add` once the current work resolves.
