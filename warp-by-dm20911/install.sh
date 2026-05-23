#!/bin/sh
# Installer: wires ai-pick into your zshrc so it runs on every new Warp tab.
set -e

ROOT="$(cd "$(dirname "$0")" && pwd)"
RC="$HOME/.zshrc"
MARK_BEGIN="# >>> warp-by-dm20911 >>>"
MARK_END="# <<< warp-by-dm20911 <<<"

if grep -q "$MARK_BEGIN" "$RC" 2>/dev/null; then
  echo "Already installed in $RC — remove the marked block to reinstall."
  exit 0
fi

cat >> "$RC" <<EOF

$MARK_BEGIN
# Auto-launch AI picker on Warp shell start (skip nested / non-interactive).
export WBD_ROOT="$ROOT"
alias ai-pick="\$WBD_ROOT/bin/ai-pick"
if [ -z "\$WBD_LAUNCHED" ] && [ -t 1 ] && [ "\$TERM_PROGRAM" = "WarpTerminal" ]; then
  export WBD_LAUNCHED=1
  "\$WBD_ROOT/bin/ai-pick"
fi
$MARK_END
EOF

echo "Installed. Open a new Warp tab to trigger the picker."
echo "Or run manually: ai-pick"
