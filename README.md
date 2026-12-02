# dev-setup

My personal developer setup for WSL2 (Windows Subsystem for Linux v2).

See the [CHANGELOG](CHANGELOG.md) for the release notes.

## WSL Installation

Install Ubuntu in WSL: `wsl --install`.

Enable the mirrored networking mode. Create a file named `.wslconfig` in your Windows home directory (`$HOME`).

```conf
[wsl2]
networkingMode=mirrored
```

Shutdown WSL.

```sh
wsl --shutdown
```

## Nerd Font

- Install a [Nerd Font](https://www.nerdfonts.com/font-downloads) in Windows
  - ccstatusline and Starship both requires a Nerd Font
  - My Emacs configuration is configured to use `DejaVuSansM Nerd Font Mono`

## Windows Terminal

Refer to [Windows Terminal setup](docs/windows-terminal-setup.md) for details on how to configure
Windows Terminal to work correctly with Emacs and other terminal UIs.

## Dev Setup

Login to WSL. Clone this repository:

```sh
wsl --shutdown
mkdir -p ~/repos && cd ~/repos
git clone https://github.com/magoyette/dev-setup.git
cd dev-setup
```

Copy `ansible/vars.yml.example` into `vars.yml` and set your personal values:

- `git_user_name`
  Git identity name. Default: `"Your Name"`.
- `git_user_email`
  Git identity email. Default: `"you@example.com"`.
- `git_core_editor`
  Optional Git `core.editor` override. Default: `"emacsclient -nw"`.
- `shell_editor`
  Optional editor command that sets both `$EDITOR` and `$VISUAL` in `~/.bashrc`. Default: `"emacsclient -nw"`, which also exports `ALTERNATE_EDITOR=""` so the Emacs daemon starts on demand.
- `bat_theme`
  bat syntax-highlighting theme. Default: `"OneHalfDark"`.
- `herdr_theme`
  Herdr theme name. Default: `"one-dark"`.
- `delta_syntax_theme`
  delta syntax-highlighting theme. Default: `"OneHalfDark"`; accepts syntax
  theme names supported by bat/Delta, including names with spaces.
- `hunk_theme`
  Hunk review theme. Default: `"one-dark-pro"`; accepts a built-in or custom
  Hunk theme identifier.
- `ccstatusline_theme`
  ccstatusline powerline theme. Default: `"onedark"`.
- `install_git_aliases`
  Install and manage this repo's Git aliases. Default: `true`. Set to `false` to skip Git alias management.
- `ai_assistants_sandbox_writable_roots`
  Extra writable roots for the sandboxes of Codex (`writable_roots`), Claude Code (`sandbox.filesystem.allowWrite`), and Antigravity (`write_file(...)` rules in `~/.gemini/antigravity-cli/settings.json`). Defaults to `[~/.crit]` (`{{ ansible_env.HOME }}/.crit` in `ansible/vars.yml.example`) so Crit can write review data and session locks inside sandboxed sessions.
- `ai_assistants_sandbox_allowed_hosts`
  Hosts allowed outbound network access in the Claude Code sandbox (`sandbox.network.allowedDomains`) and Antigravity terminal sandbox (`read_url(...)` rules in `~/.gemini/antigravity-cli/settings.json`). Default to hosts needed by the agent skills.
- `antigravity_sandbox_denied_paths`
  Paths permanently denied to Antigravity's file tools via `permissions.deny` `read_file(...)` rules (which implicitly also deny writes) in `~/.gemini/antigravity-cli/settings.json`. Defaults to `/mnt`, `/run/WSL`, `/tmp/.X11-unix`, `~/.ssh`, `~/.gnupg`, and `~/.config/gh/hosts.yml` to block Windows mounts, cross-distro WSL mounts/sockets, WSL interop sockets, and host credentials.
- `antigravity_sandbox_denied_commands`
  Commands permanently denied to Antigravity across all execution modes via `permissions.deny` `command(...)` rules. Defaults to `wsl`, `wsl.exe`, `cmd.exe`, `powershell.exe`, and `pwsh.exe`.
- `ai_assistants_mcps`
  MCP servers enabled globally in Claude Code, Codex, OpenCode, and Antigravity. Supported value: `context7`. Default: `[context7]`. Removing a value removes that managed MCP from all four assistants without affecting user-managed MCP servers.
- OpenCode is launched through a managed `nono.sh` sandbox profile by
  default. Each sandbox launch gets a private `TMPDIR` under `/tmp`; tools must
  respect `TMPDIR` because the profile does not grant general `/tmp` access.
  The profile grants read-only access to the user's Git configuration so Git
  repo detection works inside the sandbox; the gh token and other Git
  credentials stay outside the grants, so authenticated GitHub operations
  fail inside the sandbox by design. The profile also grants the pyenv tree,
  the pipx venv behind the `ansible-lint` shim, the Bun runtime tree, the
  user cache directory `~/.cache` (home of the Playwright-managed Chromium
  builds used for browser automation), and `/dev/shm`, so `python3`, `bun`,
  the advisory `ansible-lint`, and browser automation run inside
  sandboxed sessions, and it grants Crit's data root and global config, the
  dev-setup nono profile directory, and Hunk's managed install and app state
  directories, so the Crit and Hunk review skills and `nono why` policy
  checks work inside sandboxed sessions. The launcher
  passes `--allow-cwd`
  so the working directory is granted at the profile workdir level
  (`readwrite`) without an interactive sharing prompt; set
  `ai_assistants_nono_allow_cwd` to `false` to restore that prompt. The
  launcher pre-flights every sandbox start with a `nono` dry run and, when
  the resolved policy conflicts (for example launching from `$HOME`, which
  contains credential paths the profile denies), explains the conflicting
  grants and their fix instead of surfacing nono's raw refusal. The
  launcher process stays the pane's foreground process so Herdr can read its
  `HERDR_AGENT` hint and show the sandboxed session's agent status (see
  [docs/agent-integrations.md](docs/agent-integrations.md)). See the
  `ai_assistants_nono_*` values in `ansible/defaults.yml` for the launcher and
  profile defaults.
- `wsl_disable_interop`
  Set to `true` to disable Windows interop for this distribution. The core
  playbook writes `[interop] enabled=false` and `appendWindowsPath=false` to
  `/etc/wsl.conf` and switches Git credentials from the Windows Git
  Credential Manager to `gh`. The change applies after `wsl --shutdown`.
  Default: `false`. See [docs/wsl-interop.md](docs/wsl-interop.md) for the
  impact analysis.
- `pyenv_version`
  pyenv version installed for the Python sub-playbook. Default: `"v2.5.3"`.
- `uv_version`
  uv version installed for the Python sub-playbook. Default: `"0.9.21"`.
- `python_version`
  Python version installed and selected globally with pyenv. Default: `"3.13.12"`.
- `playwright_browsers`
  Browsers to install for Playwright. Default: `["chrome"]`. Accepts any combination of `chrome`, `chromium`, `firefox`, and `webkit`.
- `playbooks_in_main_playbook`
  Sub-playbooks to run when invoking the main playbook. Default: `[core, python, starship, node, ai-assistants, emacs]`.

Some sub-playbooks depend on others:

| Sub-playbook    | Dependency on another sub-playbook |
| --------------- | ---------------------------------- |
| `core`          | None                               |
| `python`        | `core`                             |
| `starship`      | `core`                             |
| `node`          | `core`                             |
| `ai-assistants` | `core`, `node`                     |
| `emacs`         | `core`, `node`, `python`           |

Run the bootstrap script:

```sh
./install.sh
```

This installs Ansible via apt, then runs the Ansible playbook. The playbook is idempotent (safe to re-run after changes). Re-running it should normally report no changes unless a managed setting or pinned version/checksum actually differs.

## Sandboxed OpenCode sessions

OpenCode runs inside the managed `nono.sh` profile, which grants only the paths
listed in `nono/.config/nono/profiles/opencode.jsonc`. To give a single session
access to another directory, set `NONO_ALLOW` when launching it:

```sh
NONO_ALLOW="$HOME/.emacs.d" opencode
```

`nono` reads `NONO_ALLOW` itself, so the grant passes through the managed
launcher and applies to that session only. It grants read and write access
recursively, and there is no environment variable for a read-only grant: invoke
`nono run` directly with `--read` or `--read-file` when the grant must stay
read-only. See [nono sandbox](docs/nono-sandbox.md) for the direct invocation
and overlay profile alternatives.

## Useful commands

```sh
# List all available Git aliases
git alias
```

## Shell aliases

- `e` : open Emacs with the daemon, initial buffer is `*scratch*`
- `eg` : open Emacs with the daemon, initial buffer is Magit status
- `er` : restart the Emacs daemon, saving open file buffers first
- `emacs` : open Emacs without the daemon
- `ccstatusline` : configure the Claude Code status line
- `fd` : alias to Ubuntu's `fdfind` binary

## AGENTS.md

`AGENTS.md` is the concise context file for coding agents in this repository.
Codex and OpenCode read it natively, and Claude Code v2.1.277 and later reads it
as a fallback when no `CLAUDE.md` exists in the project or a parent directory.
Detailed provisioning, integration, and workflow notes live under `docs/` and
are referenced from `AGENTS.md` so agents load them only when relevant.

Reference documents:

- [Provisioning reference](docs/provisioning-reference.md)
- [Agent integrations](docs/agent-integrations.md)
- [nono sandbox](docs/nono-sandbox.md)
- [Development workflow](docs/development-workflow.md)
- [Software update strategies](docs/software-update-strategies.md)
- [Socket CLI usage](docs/socket.md)
- [VS Code setup](docs/vs-code.md)
- [Claude Code tips](docs/claude-code-tips.md)
- [Claude WSL notification hooks](docs/claude-wsl-notif-hooks.md)
- [Herdr alternatives](docs/herdr-alternatives.md)
- [WSL terminal title issues](docs/wsl-terminal-title-issues.md)
- [Windows Terminal setup](docs/windows-terminal-setup.md)

Codex `project_doc_max_bytes` is set to a very high value (1GiB) to remove in practice its size limit to be consistent with Claude Code. Ansible also deploys global Codex hooks for WSL-to-Windows notifications and post-edit validation.

For global user-level context, Ansible combines
[`global-agent-context.md`](global-agent-context.md) with the optional,
gitignored `global-agent-context.local.md`, extends it with a sandbox section
for each assistant, and deploys one generated file per assistant to
`~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md`, `~/.config/opencode/AGENTS.md`, and
`~/.gemini/config/AGENTS.md`. The shared file is a concise list of the CLI
tools installed by this setup that are useful for an AI agent and don't have an
Agent Skill. It also carries runtime guidance for the pyenv-managed `python3`
and `uv` workflow and hallucination reduction guidelines. Each assistant's
section tells it whether its sandbox is active and what it restricts: Claude
Code reports the state of its managed sandbox (from `claude_sandbox_enabled`,
`ai_assistants_sandbox_writable_roots`, and
`ai_assistants_sandbox_allowed_hosts`), Codex reports the limits of its
always-on native sandbox, OpenCode summarizes the managed `nono.sh`
sandbox, and Antigravity reports its managed terminal sandbox settings
(`antigravity_sandbox_enabled`, `ai_assistants_sandbox_writable_roots`,
`ai_assistants_sandbox_allowed_hosts`, `antigravity_sandbox_denied_paths`, and
`antigravity_sandbox_denied_commands`) plus command-approval formatting guidance.

The AI assistants playbook creates `global-agent-context.local.md` when it is
absent. Add personal agent instructions there and rerun the playbook to append
them after the shared instructions without committing them to the repository.

OpenCode 2 shell permissions are managed in `scripts/merge-opencode-config.sh`.
The AI assistants playbook upgrades a managed V1 installation to V2 and saves
its binary and configuration in `~/.opencode/v1-backup/`. The launcher uses a
private server for interactive sessions and server-backed commands, keeping
tool execution inside nono. Web search requires a search provider connected
through `/connect` or its API-key environment variable. The launcher presets
`OPENCODE_DISABLE_FREE_MODELS=1`, so the zero-cost OpenCode and OpenCode Go
models disappear from catalogs, defaults, and fallbacks; preset the variable
to `false` before a launch to keep them. See
[OpenCode integration details](docs/agent-integrations.md#opencode).

## Agent skills

This repository supports shared agent skills and agent-specific skills.

- Shared skills for Claude Code, Codex, OpenCode, and Antigravity: `skills/` and
  `external-skills/`
- Claude-only skills: `skills-claude/` and `external-skills-claude/`
- Codex-targeted skills: `skills-codex/` and `external-skills-codex/`
- Antigravity-only skills: `skills-antigravity/` and
  `external-skills-antigravity/`

Skills are symlinked into `~/.claude/skills/`, `~/.agents/skills/`, and
`~/.gemini/config/skills/`, and provisioning removes broken symlinks left by
deleted skills. The managed OpenCode sandbox profile grants read-only access to
the symlink targets, so deployed skills resolve for OpenCode regardless of the
launch directory.

See [Front-end agent hooks](docs/front-end-agent-hooks.md) for the project-local
Impeccable installation and design-hook workflow.

## Pre-commit hook

The pre-commit hook runs `ansible-playbook ansible/playbook.yml --syntax-check` when staged files include `ansible/*.yml`.

`ansible-lint ansible/` can also be used, but there's too many pre-existing lint violations to add it to the pre-commit hook.

Markdown linting is manual for now. Run `./run-markdownlint.sh`; it lints repo Markdown files from this repository and ignores irrelevant files, including
bundled skills and external skill directories.

## Releasing a new version

Add the new version section to `CHANGELOG.md` and set `playbook_version` in
`ansible/defaults.yml` to that version in the same change, then commit.

After the commit, run the release script from the repo root:

```sh
./release.sh
```

It will prompt for the version in `X.Y.Z` format (e.g. `1.2.0`), create an annotated git tag, push the commits, and push the tag.

## Installed tools

Ansible is installed to run the playbooks. Stow is used by Ansible to manage the dotfiles.

### core sub-playbook

- [bat](https://github.com/sharkdp/bat) : cat with syntax highlight
- build-essential: C & C++ compilers, make and other tools to build from source
- [delta](https://github.com/dandavison/delta) : diff tool (primary pager for git commands)
- [eza](https://github.com/eza-community/eza) : modern alternative to `ls`
- [git](https://git-scm.com/) : installed from `ppa:git-core/ppa`
- Difftastic : structural diff tool (secondary diff tool for git commands, invoked via `git dt*` aliases)
- [Hunk](https://www.hunk.dev/) : terminal-native diff review tool with watch mode and optional live agent annotations
- [fd](https://github.com/sharkdp/fd) : fast alternative to `find`
- [fzf](https://github.com/junegunn/fzf) : interactive fuzzy finder for shell workflows
- [gh](https://cli.github.com/) : GitHub CLI; also the Git credential helper for GitHub when Windows interop is disabled (see [docs/wsl-interop.md](docs/wsl-interop.md))
- [hadolint](https://github.com/hadolint/hadolint) : Dockerfile linter installed from the upstream Linux release binary
- [jq](https://jqlang.org/) : for JSON manipulation
- [pandoc](https://pandoc.org/) : for Markdown support
- [ripgrep](https://github.com/BurntSushi/ripgrep) : for file search
- [shellcheck](https://github.com/koalaman/shellcheck) : linter for Bash
- [tokei](https://github.com/XAMPPRocky/tokei) : count files, lines, code, comments, and blanks by language
- unzip: to unzip .zip files
- [Zoxide](https://github.com/ajeetdsouza/zoxide) : alternative to cd

### python sub-playbook

- [Python](https://www.python.org/) : CPython runtime installed and selected globally via pyenv
- [pyenv](https://github.com/pyenv/pyenv) : Python version manager
- [uv](https://github.com/astral-sh/uv) : Python project, package, tool, and script runner
- [pipx](https://pipx.pypa.io/) : Python CLI app installer backed by the pyenv-managed Python
- [ansible-lint](https://docs.ansible.com/projects/lint/) : linter for Ansible playbooks and task files, installed via `pipx`

### starship sub-playbook

- [Starship](https://starship.rs/) : cross-shell prompt configured for Bash in WSL2

### node sub-playbook

- [bun](https://bun.com/) : JavaScript and TypeScript toolkit
- [fnm](https://github.com/Schniz/fnm) : Node version manager
- [markdownlint-cli2](https://github.com/DavidAnson/markdownlint-cli2) : Markdown linter CLI installed globally via npm, using the upstream markdownlint rules
- [yaml](https://github.com/eemeli/yaml) : YAML parser and validator installed globally via npm, used by Claude Code and Codex hooks for YAML syntax validation
- [Socket](https://socket.dev/) : security CLI installed globally via npm; `socket login` and `socket wrapper on` remain manual. See [Socket CLI usage](docs/socket.md)
- [Node](https://nodejs.org) : JavaScript and Typescript runtime

### ai-assistants sub-playbook

- [Antigravity CLI (`agy`)](https://antigravity.google/) : coding agent with sandboxing
- [claude-code](https://github.com/anthropics/claude-code) : coding agent (with [sandboxing](https://code.claude.com/docs/en/sandboxing) enabled by default)
- [ccstatusline](https://github.com/sirmalloc/ccstatusline) : Status line for Claude Code
- [ccusage](https://ccusage.com/) : usage and cost reporting for Claude Code, Codex, and OpenCode; upgraded to the latest release on each playbook run; the `ocusage` alias runs `ccusage opencode` for quick OpenCode cost tracking with third-party subscriptions
- [codex](https://github.com/openai/codex) : coding agent
- [Crit](https://crit.md/) : browser-based review UI for AI agent output,
  integrated with Claude Code, Codex, and OpenCode; sharing is disabled
- [Herdr](https://github.com/ogulcancelik/herdr) : terminal-native agent multiplexer with Claude Code, Codex, OpenCode, and Antigravity CLI integrations; native agent session restore, the One Dark theme, and the `F12` prefix key (avoids Emacs's `C-b`) are enabled; upgraded to the latest release on each playbook run with a live handoff for running sessions
- [nono](https://nono.sh/) : OS-level sandbox used by the managed OpenCode launcher, with a strict managed profile
- [OpenCode 2](https://opencode.ai/v2/docs/) : coding agent; authenticate once with `/connect`
- [ast-grep](https://ast-grep.github.io/) : AST-based structural code search and rewrite
- [agent-browser](https://github.com/vercel-labs/agent-browser) : browser automation CLI for AI agents with Chrome for Testing provisioning
- [playwright-cli](https://github.com/microsoft/playwright/tree/main/packages/playwright-core/src/tools/cli-client) : browser automation for testing front-end changes

Many agent skills and Claude Code plugins are installed by the sub-playbook, see the dedicated sections below.

### emacs sub-playbook

- [Emacs](https://www.gnu.org/software/emacs/) : terminal text editor configured with [my personal configuration](https://github.com/magoyette/.emacs.d)
- [Prettier](https://prettier.io/) and Node-based language servers : formatting and language support installed globally for the fnm-managed Node runtime
- [libtree-sitter](https://github.com/tree-sitter/tree-sitter) : built from source into `/usr/local` so Emacs supports current (ABI 15) tree-sitter grammars, since Ubuntu's apt package is stuck on an older ABI
- [emacs-lsp-booster](https://github.com/blahgeek/emacs-lsp-booster) : better performance in lsp-mode
- [LTeX+ LS](https://github.com/ltex-plus/ltex-ls-plus) 18.7.0 : pinned local grammar and spelling server with its bundled Java runtime, installed under `~/.local/opt` and linked from `~/.local/bin`
- [dictd](https://en.wikipedia.org/wiki/DICT) with GCIDE, WordNet, English/French FreeDict, and Remède databases : local offline dictionary server for `dictionary.el` in Emacs, avoiding the unencrypted `dict.org` network fallback
- `remede` : native Remède 1.4.0 French DICT database, installed from the upstream release assets
- [WordNet](https://wordnet.princeton.edu/) : offline thesaurus backend providing the `wn` CLI used by `synosaurus` in Emacs

The Emacs sub-playbook keeps all dictionary data local, so dictionary lookups
continue to work offline and `dictd` remains bound to localhost. Remède is
licensed under CeCILL v2.1; its upstream credits identify French Wiktionnaire
definitions, examples, and etymologies under CC BY-SA 3.0.

## Agent skills for AI Assistants

Skills can be shared between Claude Code, Codex, OpenCode, and Antigravity, or
specific to one of the AI assistants.

### magoyette/dev-setup skills

- `codex-review` : Claude Code skill that delegates review to Codex. Reviews uncommitted changes by default. Pass a base branch as the first argument to do a PR-style review.
- `claude-review` : Codex skill that delegates review to Claude Code. Reviews uncommitted changes by default. Pass a base branch as the first argument to do a PR-style review.
- `manage-npm-upgrades` : shared skill for inspecting and upgrading dependencies
  in npm repositories while preserving cooldowns, version styles, workspaces,
  peer compatibility, and security policy.
- `nono-sandbox-review` : shared skill that reviews a session and documents what
  the nono.sh sandbox denied: blocked commands and file accesses, why each
  was attempted, and the impact on the task. Assistant permission prompts are
  excluded.

### External skills

External skills are provided by other projects.

- [agent-browser](https://github.com/vercel-labs/agent-browser/tree/main/skills/agent-browser) : default browser automation skill for generic website interaction, form filling, screenshots, scraping, and login flows
- [playwright](https://github.com/microsoft/playwright/tree/main/packages/playwright-core/src/tools/cli-client/skill) : browser automation skill (bundled with Playwright npm package)
- [ast-grep](https://github.com/ast-grep/agent-skill) : AST-based structural code search skill
- [herdr](https://raw.githubusercontent.com/ogulcancelik/herdr/master/SKILL.md) : control Herdr workspaces, tabs, panes, and agent state from inside a Herdr-managed pane
- [hunk-review](https://www.hunk.dev/docs/agents/review-skill/) : inspect and annotate an already-running Hunk review session from an AI assistant
- [humanizer](https://github.com/blader/humanizer) : remove signs of AI-generated writing from text

When both browser skills are installed, prefer `agent-browser` for general browser automation. Use `playwright-cli` when the user explicitly asks for Playwright or needs Playwright-specific features such as cross-browser testing, routing/mocking, tracing, or storage-state workflows.

## Claude Code Plugins

[Claude Code plugins](https://claude.com/plugins) that are installed with Ansible.

- [skill-creator](https://claude.com/plugins/skill-creator) : toolkit for Claude Code skills development.
- [claude-md-management](https://claude.com/plugins/claude-md-management) : audits `CLAUDE.md` quality, trigger with `audit my CLAUDE.md files`. `/revise-claude-md` command capture learnings after a session in `CLAUDE.md`
- [claude-code-setup](https://claude.com/plugins/claude-code-setup) : plugin that recommends improvements for Claude Code. Trigger with "recommend automations for this project", "setup Claude Code", "which MCPs should I use", etc.
- [frontend-design](https://claude.com/plugins/frontend-design) : generates production-grade frontend interfaces with distinctive design direction (typography, motion, spatial composition, visual effects)
- [feature-dev](https://claude.com/plugins/feature-dev) : systematic 7-phase feature development workflow (discovery → exploration → clarifying questions → architecture → implementation → review → summary) via `/feature-dev`
- [codex](https://github.com/openai/codex-plugin-cc) (from `openai-codex` marketplace) : integrates the Codex CLI into Claude Code; run `/codex:setup` after install to verify and authenticate
- [crit](https://github.com/tomasz-tomczyk/crit) (from the `crit` marketplace) : integrates Crit review commands and skills with Claude Code

## Shared MCP Servers

The `ai_assistants_mcps` variable enables managed HTTP MCP servers globally in
Claude Code, Codex, OpenCode, and Antigravity:

- [Context7](https://context7.com/) (`context7`) provides current,
  version-specific library documentation and code examples.

The supported names and URLs are defined in `ansible/defaults.yml`. Removing a
name from `ai_assistants_mcps` removes that managed MCP from all four
assistants on the next AI assistants playbook run. MCP servers added separately
by the user are preserved.
