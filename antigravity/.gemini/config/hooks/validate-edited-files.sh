#!/usr/bin/env bash
set -uo pipefail

# Antigravity PostToolUse hook for file write/edit tools.
# Extracts changed paths and runs syntax checks matching the Claude/Codex hooks.

input=$(cat)
cwd=$(echo "$input" | jq -r '.cwd // empty')

resolve_path() {
    case "$1" in
        /*) printf '%s\n' "$1" ;;
        *) printf '%s/%s\n' "${cwd:-$PWD}" "$1" ;;
    esac
}

extract_paths() {
    echo "$input" | jq -r '
        [
            .toolCall.args.Path?,
            .toolCall.args.TargetFile?,
            .toolCall.args.path?,
            .toolCall.args.file_path?
        ] | .[]? | strings
    '
}

run_check() {
    label=$1
    shift

    if ! "$@"; then
        printf 'Antigravity hook validation failed: %s\n' "$label" >&2
        return 1
    fi

    return 0
}

yaml_valid_file() {
    yaml valid < "$1"
}

markdownlint_file() {
    file_dir=$(dirname -- "$1")

    repo_root=$(git -C "$file_dir" rev-parse --show-toplevel 2>/dev/null || true)
    config_file="${repo_root}/.markdownlint.jsonc"

    if [ -n "$repo_root" ] && [ -f "$config_file" ]; then
        markdownlint-cli2 --config "$config_file" "$1"
    else
        markdownlint-cli2 "$1"
    fi
}

failures=0
mapfile -t changed_paths < <(extract_paths | sed '/^$/d' | sort -u)

for changed_path in "${changed_paths[@]}"; do
    file=$(resolve_path "$changed_path")

    if [ ! -f "$file" ]; then
        continue
    fi

    case "$file" in
        *.sh)
            run_check "shellcheck $changed_path" shellcheck "$file" || failures=1
            ;;
        *.md)
            case "$file" in
                */.claude/*|*/external-skills*|*/skills*) ;;
                *) run_check "markdownlint-cli2 $changed_path" markdownlint_file "$file" || failures=1 ;;
            esac
            ;;
        *.json)
            run_check "JSON syntax $changed_path" node -e "JSON.parse(require('fs').readFileSync(process.argv[1], 'utf8'))" -- "$file" || failures=1
            ;;
        *.yaml|*.yml)
            run_check "YAML syntax $changed_path" yaml_valid_file "$file" || failures=1
            ;;
    esac
done

printf '{}\n'

if [ "$failures" -ne 0 ]; then
    exit 2
fi
