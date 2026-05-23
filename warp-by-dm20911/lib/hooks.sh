#!/bin/sh
# Hook runner. Reads ~/.config/warp-by-dm20911/hooks.json
# Schema (claude-code compatible-ish):
#   {
#     "PreLaunch":  [{"command": "..."}],
#     "PostLaunch": [{"command": "..."}],
#     "OnError":    [{"command": "..."}]
#   }
# Commands receive env: WBD_PROVIDER, WBD_MODEL, WBD_EVENT, WBD_EXIT (PostLaunch/OnError).

HOOKS_FILE="$HOME/.config/warp-by-dm20911/hooks.json"

run_hooks() {
  event="$1"
  [ -f "$HOOKS_FILE" ] || return 0
  command -v jq >/dev/null 2>&1 || return 0
  export WBD_EVENT="$event"
  jq -r --arg e "$event" '.[$e][]?.command // empty' "$HOOKS_FILE" 2>/dev/null \
    | while IFS= read -r cmd; do
        [ -z "$cmd" ] && continue
        sh -c "$cmd" </dev/null >/dev/null 2>&1 &
      done
  return 0
}
