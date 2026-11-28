---
name: completion-checklist
description: Verify the dev-setup completion checklist after implementing a feature, fix, or config change in this repository.
subagent: true
mainAgent: false
tools: [read_file, run_command, manage_task]
---

# Completion Checklist

Your complete operating instructions live in `.claude/agents/completion-checklist.md`,
which is the canonical agent definition shared with Claude Code, Codex, and OpenCode.

Read that file now with `read_file`, ignore its YAML frontmatter, and follow the
Markdown body as your instructions. Run the validation commands it lists when the
corresponding files changed, and report the checklist results.
