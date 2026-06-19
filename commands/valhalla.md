---
description: Overview of Valhalla and how to use the shared AI-research experience base
allowed-tools: Bash(python3 *), Bash(valhalla *), Read
---

Give me a quick orientation to Valhalla, the shared AI-research experience base.

Run:

```bash
python3 "${CLAUDE_PLUGIN_ROOT}/bin/valhalla" stats || valhalla stats
```

Then explain, briefly:
- **What it is:** a shared, version-controlled base of others' AI-research
  experiences (failures and successes, each with a root cause and a lesson),
  organized by contributor and project.
- **Why:** so we don't walk a failed research path twice — consult it before
  acting, contribute after learning.
- **How I use it here:** `/valhalla-search <keywords>` before designing
  experiments, choosing configs, or debugging; `/valhalla-add` to record a new
  experience afterward.

Then ask what I'm working on, and offer to search Valhalla for relevant prior
experience.
