---
description: Record a new AI-research experience (failure or success) into Valhalla
argument-hint: [short title of what happened]
allowed-tools: Bash(python3 *), Bash(valhalla *), Bash(git *), Read, Edit, Write
---

Help me record a new Valhalla experience$ARGUMENTS.

1. Interview me briefly to capture: title, my handle, the project, the domain
   (e.g. `llm-pretraining`, `rl`, `diffusion`, `rag`, `evaluation`,
   `fine-tuning`, `agents`), the outcome (`failure` / `success` / `partial`),
   tags, and — most important — the **root cause** and the **one actionable
   lesson**. Be specific about config and scale.
2. Scaffold the file:

   ```bash
   python3 "${CLAUDE_PLUGIN_ROOT}/bin/valhalla" add --title "..." --author <handle> \
     --project <name> --domain <domain> --outcome <outcome> --tags "..." || \
   valhalla add --title "..." --author <handle> --project <name> \
     --domain <domain> --outcome <outcome> --tags "..."
   ```
3. Open the created file and fill in the Context / Approach / Outcome /
   Root cause / Lesson / References sections with what I tell you.
4. Remind me to commit and push (or open a PR) so others inherit the lesson —
   see CONTRIBUTING.md.

Keep it to lessons that actually cost something to learn; skip the obvious.
