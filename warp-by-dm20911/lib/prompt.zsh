# warp-by-dm20911 — zsh prompt augmentation.
# Sourced by ai-pick before launching non-Claude providers.
# Style mirrors ~/.claude/statusline-command.sh.

autoload -U colors && colors

_wbd_git_info() {
  git rev-parse --git-dir >/dev/null 2>&1 || return
  local b d=""
  b=$(git symbolic-ref --short HEAD 2>/dev/null) || b=$(git rev-parse --short HEAD 2>/dev/null)
  [ -n "$(git status --porcelain 2>/dev/null)" ] && d="*"
  printf '%%F{yellow}(%s%s)%%f' "$b" "$d"
}

_wbd_cost_info() {
  local db="$HOME/.config/warp-by-dm20911/usage.db"
  [ -f "$db" ] || return
  command -v sqlite3 >/dev/null 2>&1 || return
  local cost
  cost=$(sqlite3 "$db" "SELECT printf('%.3f', COALESCE(SUM(cost_usd),0)) FROM usage WHERE date(ts)=date('now');" 2>/dev/null)
  [ -n "$cost" ] && [ "$cost" != "0.000" ] && printf '%%F{magenta}$%s%%f' "$cost"
}

PROMPT='%F{magenta}[${WBD_PROVIDER:-?}]%f %F{blue}%1~%f $(_wbd_git_info) %F{cyan}${WBD_MODEL}%f $(_wbd_cost_info)
%F{green}➜%f '

RPROMPT=''
