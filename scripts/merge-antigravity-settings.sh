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

prev_managed_allow='[]'
prev_managed_deny='[]'
if [[ -f "$state_file" ]]; then
  if jq -e 'type == "array"' "$state_file" >/dev/null 2>&1; then
    # Migrate legacy array state files (which tracked only managed allow rules).
    prev_managed_allow="$(cat "$state_file")"
  elif jq -e 'type == "object" and ((.allow // []) | type == "array") and ((.deny // []) | type == "array")' "$state_file" >/dev/null 2>&1; then
    prev_managed_allow="$(jq -c '.allow // []' "$state_file")"
    prev_managed_deny="$(jq -c '.deny // []' "$state_file")"
  else
    echo "Error: invalid JSON state in $state_file" >&2
    exit 1
  fi
fi

sandbox_enabled="${ANTIGRAVITY_SANDBOX_ENABLED:-true}"
allow_write="${ANTIGRAVITY_ALLOW_WRITE:-[]}"
allowed_hosts="${ANTIGRAVITY_ALLOWED_HOSTS:-[]}"
deny_read="${ANTIGRAVITY_DENY_READ:-[]}"
deny_commands="${ANTIGRAVITY_DENY_COMMANDS:-[]}"

desired_managed_allow="$(
  jq -cn --argjson allow_write "$allow_write" --argjson allowed_hosts "$allowed_hosts" '
    (($allow_write | map("write_file(\(.))")) + ($allowed_hosts | map("read_url(\(.))")))
    | reduce .[] as $item ([]; if index($item) then . else . + [$item] end)
  '
)"

desired_managed_deny="$(
  jq -cn --argjson deny_read "$deny_read" --argjson deny_commands "$deny_commands" '
    (($deny_read | map("read_file(\(.))")) + ($deny_commands | map("command(\(.))")))
    | reduce .[] as $item ([]; if index($item) then . else . + [$item] end)
  '
)"

jq \
  --argjson sandbox_enabled "$sandbox_enabled" \
  --argjson prev_allow "$prev_managed_allow" \
  --argjson desired_allow "$desired_managed_allow" \
  --argjson prev_deny "$prev_managed_deny" \
  --argjson desired_deny "$desired_managed_deny" '
  .enableTerminalSandbox = $sandbox_enabled
  | .toolPermission = (if $sandbox_enabled then "proceed-in-sandbox" else "request-review" end)
  | (if $sandbox_enabled then .allowNonWorkspaceAccess = false else . end)
  | .permissions = ((.permissions // {}) * {
      "allow": (
        ((.permissions.allow // [])
          | map(select(. as $item | ($prev_allow | index($item) | not) and ($desired_allow | index($item) | not))))
        + $desired_allow
      ),
      "deny": (
        ((.permissions.deny // [])
          | map(select(. as $item | ($prev_deny | index($item) | not) and ($desired_deny | index($item) | not))))
        + $desired_deny
      )
    })
' "$tmp_input" >"$tmp_output"

jq -n \
  --argjson allow "$desired_managed_allow" \
  --argjson deny "$desired_managed_deny" \
  '{allow: $allow, deny: $deny}' >"$tmp_state"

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
