# Development Workflow

This document contains the completion, versioning, changelog, and release
workflow for repository changes.

## Completion Checklist

Every behavior, feature, fix, or configuration change must complete the
applicable items:

- Update `README.md` for user-facing setup, variables, installed tools, or
  behavior.
- Update the relevant regular documentation under `docs/` when architecture or
  operational details change.
- Update `AGENTS.md` only when a durable always-applicable agent rule or routing
  instruction changes.
- Add a concise entry to a concrete versioned section in `CHANGELOG.md`.
- Run `ansible-playbook ansible/playbook.yml --syntax-check` when a file under
  `ansible/` changes.
- Run `shellcheck <script>` for every changed `.sh` file.
- Run `./run-markdownlint.sh` when Markdown changes.
- Run other file-specific validators required by `AGENTS.md`.

Documentation-only changes to `README.md`, `AGENTS.md`, or `docs/` do not
require a changelog entry.

Use the project-scoped completion-checklist agent after a completed feature,
fix, or configuration change. Use the Ansible reviewer when provisioning or
idempotency-sensitive behavior changes.

## Versioning

The project uses Semantic Versioning and Keep a Changelog.

| Change type | Version bump |
| --- | --- |
| Breaking provisioning change or required manual migration | Major |
| New tool or significant new behavior | Minor |
| Bug fix or small configuration adjustment | Patch |

Keep `playbook_version` in `ansible/defaults.yml` matched to the newest
`CHANGELOG.md` version at all times: the change that adds a versioned changelog
section sets `playbook_version` to that version, so the release step only
verifies the match.

Before creating a new version section, verify via git tags (`git tag -l`)
whether the newest version in `CHANGELOG.md` has already been released. If no
matching `vX.Y.Z` tag exists yet (the version is unreleased), ask the user
whether the new changes should be added to that existing section (updating its
date to today) rather than bumping to another version.

Every user-facing changelog entry belongs under a concrete section formatted:

```text
## [X.Y.Z] - YYYY-MM-DD
```

Do not leave user-facing changes only under `[Unreleased]`. Changelog entries
should describe what changed, not implementation details. Include only the
applicable Keep a Changelog categories: Added, Changed, Deprecated, Removed,
Fixed, or Security.

## Release Process

Before running `./release.sh`:

1. Ensure the appropriate versioned changelog section exists with today's
   date.
2. Verify `playbook_version` in `ansible/defaults.yml` already matches the
   release version (it is kept in sync with the newest changelog section) and
   review `min_previously_applied_version` when cleanup tasks change; see
   [Playbook Version Tracking](provisioning-reference.md#playbook-version-tracking).
   `release.sh` refuses to tag when `playbook_version` does not match the
   prompted version.
3. Do not add per-version comparison links. Use the compare URL template near
   the top of `CHANGELOG.md` when a version diff is needed.
4. Commit the changelog and release changes.

Then run `./release.sh`. It displays the beginning of the changelog, prompts for
the version, creates an annotated tag, pushes commits, and pushes the tag.
