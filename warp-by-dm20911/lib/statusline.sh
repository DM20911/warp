#!/bin/sh
# Generic statusline rendered as a one-shot string.
# Inputs (env): WBD_PROVIDER, WBD_MODEL
# Mirrors the visual style of ~/.claude/statusline-command.sh.

cwd="$(pwd)"
folder="$(basename "$cwd")"

git_info=""
if git -C "$cwd" rev-parse --git-dir >/dev/null 2>&1; then
  branch=$(git -C "$cwd" symbolic-ref --short HEAD 2>/dev/null || git -C "$cwd" rev-parse --short HEAD 2>/dev/null)
  dirty=""
  [ -n "$(git -C "$cwd" status --porcelain 2>/dev/null)" ] && dirty="*"
  git_info="${branch}${dirty}"
fi

provider="${WBD_PROVIDER:-?}"
model="${WBD_MODEL:-}"

out=""
out="${out}$(printf '\033[1;35m[%s]\033[0m' "$provider")"
out="${out} $(printf '\033[1;34m%s\033[0m' "$folder")"
[ -n "$git_info" ] && out="${out} $(printf '\033[0;33m(%s)\033[0m' "$git_info")"
[ -n "$model" ]    && out="${out} $(printf '\033[0;36m%s\033[0m' "$model")"

printf '%s' "$out"
