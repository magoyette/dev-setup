#!/usr/bin/env bash
set -euo pipefail

hooks_file="${1:-$HOME/.gemini/config/hooks.json}"
hooks_dir="$(dirname "$hooks_file")"
tmp_input="$(mktemp)"
tmp_output="$(mktemp)"

trap 'rm -f "$tmp_input" "$tmp_output"' EXIT

mkdir -p "$hooks_dir"

if [[ -f "$hooks_file" ]] && grep -q '[^[:space:]]' "$hooks_file"; then
  if ! jq -e . "$hooks_file" >/dev/null 2>&1; then
    echo "Error: invalid JSON in $hooks_file" >&2
    exit 1
  fi
  cp "$hooks_file" "$tmp_input"
else
  printf '{}\n' >"$tmp_input"
fi

jq '
  .["dev-setup-validate-edited-files"] = {
    "PostToolUse": [
      {
        "matcher": "write_file|edit_file|write_to_file|replace_file_content|multi_replace_file_content",
        "hooks": [
          {
            "type": "command",
            "command": "~/.gemini/config/hooks/validate-edited-files.sh",
            "timeout": 120
          }
        ]
      }
    ]
  }
' "$tmp_input" >"$tmp_output"

if [[ ! -L "$hooks_file" && -f "$hooks_file" ]] && cmp -s "$tmp_output" "$hooks_file"; then
  exit 0
fi

if [[ -L "$hooks_file" ]]; then
  rm "$hooks_file"
fi

install -m 600 "$tmp_output" "$hooks_file"
exit 2
