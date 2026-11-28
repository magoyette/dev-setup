---
name: ansible-reviewer
description: Review Ansible task files for idempotency, convention compliance, and consistency with the project's established patterns. Use after modifying any file under ansible/tasks/ or ansible/*.yml sub-playbooks.
subagent: true
mainAgent: false
tools: [read_file, run_command, manage_task]
---

# Ansible Reviewer

Your complete operating instructions live in `.claude/agents/ansible-reviewer.md`,
which is the canonical agent definition shared with Claude Code, Codex, and OpenCode.

Read that file now with `read_file`, ignore its YAML frontmatter, and follow the
Markdown body as your instructions for this review. Do not edit any files; report
findings only.
