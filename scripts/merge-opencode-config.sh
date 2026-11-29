#!/usr/bin/env bash
set -euo pipefail

config_file="${1:-$HOME/.config/opencode/opencode.json}"
config_dir="$(dirname "$config_file")"
tmp_input="$(mktemp)"
tmp_output="$(mktemp)"

trap 'rm -f "$tmp_input" "$tmp_output"' EXIT

mkdir -p "$config_dir"

if [[ -f "$config_file" ]]; then
  if ! jq -e . "$config_file" >/dev/null 2>&1; then
    echo "Error: invalid JSON in $config_file" >&2
    exit 1
  fi
  cp "$config_file" "$tmp_input"
else
  printf '{}\n' >"$tmp_input"
fi

mcp_catalog="${AI_ASSISTANTS_MCP_CATALOG:-}"
enabled_mcps="${AI_ASSISTANTS_MCPS:-[]}"
retired_mcps="${AI_ASSISTANTS_RETIRED_MCPS:-}"

if [[ -z "$mcp_catalog" ]]; then
  mcp_catalog='{}'
fi
if [[ -z "$retired_mcps" ]]; then
  retired_mcps='[]'
fi

jq --argjson catalog "$mcp_catalog" --argjson enabled "$enabled_mcps" --argjson retired "$retired_mcps" '
  def managed_names: (($catalog | keys) + $retired) | unique;
  def ensure_plugin($plugin):
    (((.plugins // []) + (.plugin // []))
      | map(if type == "array" then {package: .[0], options: .[1]} else . end)
      | map(select((if type == "object" then .package else . end) != "./plugins/crit.ts"))
      | reduce .[] as $entry ([]; if index($entry) then . else . + [$entry] end)
      | if index($plugin) then . else . + [$plugin] end);
  def enabled_servers:
    reduce $enabled[] as $name ({};
      .[$name] = {
        "type": "remote",
        "url": $catalog[$name].url
      }
    );

  ."$schema" = "https://opencode.ai/config.json"
  | .share = "disabled"
  | .snapshots = false
  | .formatter = true
  | .plugins = ensure_plugin("./crit-opencode")
  | del(.snapshot, .plugin)
  | if .lsp == true then del(.lsp) else . end
  | .permission = {
      "read": {
        "*": "allow",
        "*.env": "deny",
        "*.env.*": "deny",
        "*.env.example": "allow"
      },
      "edit": {
        "*": "allow",
        "*.env": "deny",
        "*.env.*": "deny",
        "*.env.example": "allow"
      },
      "bash": {
        "*": "ask",
        "ansible-playbook ansible/playbook.yml --syntax-check": "allow",
        "ansible-playbook ansible/playbook.yml --syntax-check 2>&1": "allow",
        "ast-grep *": "allow",
        "awk *": "allow",
        "cat *": "allow",
        "cd *": "allow",
        "command *": "allow",
        "cut *": "allow",
        "diff *": "allow",
        "du *": "allow",
        "echo *": "allow",
        "env *": "allow",
        "exit 1": "allow",
        "eza *": "allow",
        "fd *": "allow",
        "git *": "ask",
        "git commit *": "deny",
        "git -C * commit *": "deny",
        "git diff *": "allow",
        "git -C * diff *": "allow",
        "git log *": "allow",
        "git -C * log *": "allow",
        "git ls-files *": "allow",
        "git -C * ls-files *": "allow",
        "git ls-tree *": "allow",
        "git -C * ls-tree *": "allow",
        "git show *": "allow",
        "git -C * show *": "allow",
        "git status *": "allow",
        "git -C * status *": "allow",
        "git push *": "deny",
        "git -C * push *": "deny",
        "grep *": "allow",
        "head *": "allow",
        "id *": "allow",
        "jq *": "allow",
        "ls *": "allow",
        "markdownlint-cli2 *": "allow",
        "node --version": "allow",
        "nono why *": "allow",
        "nono profile show *": "allow",
        "npm --version": "allow",
        "npm audit": "allow",
        "npm audit --json": "allow",
        "npm config list --location=project": "allow",
        "npm explain *": "allow",
        "npm ls *": "allow",
        "npm outdated --json": "allow",
        "npm run check": "allow",
        "npm view *": "allow",
        "pgrep *": "allow",
        "ps *": "allow",
        "readlink *": "allow",
        "rg *": "allow",
        "sed *": "allow",
        "shellcheck *": "allow",
        "sort *": "allow",
        "stat *": "allow",
        "tail *": "allow",
        "tokei *": "allow",
        "uniq *": "allow",
        "wc *": "allow"
      },
      "webfetch": "ask",
      "websearch": "ask"
    }
  | .permissions = [
      .permission | to_entries[] | .key as $action | .value
      | (if type == "object" then to_entries else [{key: "*", value: .}] end)[]
      | {action: (if $action == "bash" then "shell" else $action end), resource: .key, effect: .value}
    ]
  | del(.permission)
  | .mcp = (
      ((.mcp // {}) | with_entries(select(.key as $key | managed_names | index($key) | not)))
      | .servers = (
          ((.servers // {}) | with_entries(select(.key as $key | managed_names | index($key) | not)))
          + enabled_servers
        )
    )
' "$tmp_input" >"$tmp_output"

if [[ -f "$config_file" ]] && cmp -s "$tmp_output" "$config_file"; then
  exit 0
fi

install -m 600 "$tmp_output" "$config_file"
exit 2
