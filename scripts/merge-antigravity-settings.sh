#!/usr/bin/env bash
set -euo pipefail

settings_file="${1:-$HOME/.gemini/antigravity-cli/settings.json}"
settings_dir="$(dirname "$settings_file")"
state_file="${ANTIGRAVITY_MANAGED_PERMISSIONS_STATE:-$HOME/.config/dev-setup/antigravity-managed-permissions.json}"
state_dir="$(dirname "$state_file")"
tmp_input="$(mktemp)"
tmp_output="$(mktemp)"
tmp_state="$(mktemp)"

trap 'rm -f "$tmp_input" "$tmp_output" "$tmp_state"' EXIT

mkdir -p "$settings_dir" "$state_dir"

if [[ -f "$settings_file" ]] && grep -q '[^[:space:]]' "$settings_file"; then
  if ! jq -e . "$settings_file" >/dev/null 2>&1; then
    echo "Error: invalid JSON in $settings_file" >&2
    exit 1
  fi
  cp "$settings_file" "$tmp_input"
else
  printf '{}\n' >"$tmp_input"
fi

prev_managed='[]'
if [[ -f "$state_file" ]]; then
  if ! jq -e 'type == "array"' "$state_file" >/dev/null 2>&1; then
    echo "Error: invalid JSON array in $state_file" >&2
    exit 1
  fi
  prev_managed="$(cat "$state_file")"
fi

sandbox_enabled="${ANTIGRAVITY_SANDBOX_ENABLED:-true}"
allow_write="${ANTIGRAVITY_ALLOW_WRITE:-[]}"
allowed_hosts="${ANTIGRAVITY_ALLOWED_HOSTS:-[]}"

desired_managed="$(
  jq -cn --argjson allow_write "$allow_write" --argjson allowed_hosts "$allowed_hosts" '
    (($allow_write | map("write_file(\(.))")) + ($allowed_hosts | map("read_url(\(.))")))
    | reduce .[] as $item ([]; if index($item) then . else . + [$item] end)
  '
)"

jq \
  --argjson sandbox_enabled "$sandbox_enabled" \
  --argjson prev_managed "$prev_managed" \
  --argjson desired_managed "$desired_managed" '
  .enableTerminalSandbox = $sandbox_enabled
  | .toolPermission = (if $sandbox_enabled then "proceed-in-sandbox" else "request-review" end)
  | .permissions = ((.permissions // {}) * {
      "allow": (
        ((.permissions.allow // [])
          | map(select(. as $item | ($prev_managed | index($item) | not) and ($desired_managed | index($item) | not))))
        + $desired_managed
      )
    })
' "$tmp_input" >"$tmp_output"

printf '%s\n' "$desired_managed" | jq . >"$tmp_state"

settings_changed=false
if [[ ! -f "$settings_file" ]] || ! cmp -s "$tmp_output" "$settings_file"; then
  install -m 600 "$tmp_output" "$settings_file"
  settings_changed=true
fi

if [[ ! -f "$state_file" ]] || ! cmp -s "$tmp_state" "$state_file"; then
  install -m 600 "$tmp_state" "$state_file"
fi

if [[ "$settings_changed" == true ]]; then
  exit 2
fi

exit 0
