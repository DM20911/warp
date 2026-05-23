#!/bin/sh
# Curated model lists per provider. Update freely.

models_claude() {
  cat <<EOF
opus|Claude Opus 4.7 (deep work)
sonnet|Claude Sonnet 4.6 (balanced)
haiku|Claude Haiku 4.5 (fast/cheap)
EOF
}

models_gemini() {
  cat <<EOF
gemini-2.5-pro|Gemini 2.5 Pro
gemini-2.5-flash|Gemini 2.5 Flash
gemini-2.0-flash|Gemini 2.0 Flash
EOF
}

models_openai() {
  cat <<EOF
gpt-5|GPT-5
gpt-5-mini|GPT-5 mini
o3|o3 (reasoning)
gpt-4.1|GPT-4.1
EOF
}

models_lan() {
  # populated dynamically from `ollama list`
  if command -v ollama >/dev/null 2>&1; then
    ollama list 2>/dev/null | awk 'NR>1 {print $1"|"$1}'
  fi
}
