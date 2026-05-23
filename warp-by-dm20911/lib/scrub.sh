#!/bin/sh
# Reads stdin, replaces likely secrets with [REDACTED], writes stdout.
# Conservative on false positives.
sed -E \
  -e 's/(AKIA[0-9A-Z]{16})/[REDACTED-AWS-KEY]/g' \
  -e 's/(ASIA[0-9A-Z]{16})/[REDACTED-AWS-TEMP]/g' \
  -e 's/(ghp_[A-Za-z0-9]{30,})/[REDACTED-GITHUB-PAT]/g' \
  -e 's/(gho_[A-Za-z0-9]{30,})/[REDACTED-GITHUB-OAUTH]/g' \
  -e 's/(github_pat_[A-Za-z0-9_]{40,})/[REDACTED-GITHUB-PAT]/g' \
  -e 's/(sk-ant-[A-Za-z0-9_-]{20,})/[REDACTED-ANTHROPIC-KEY]/g' \
  -e 's/(sk-[A-Za-z0-9_-]{20,})/[REDACTED-OPENAI-KEY]/g' \
  -e 's/(AIza[0-9A-Za-z_-]{30,})/[REDACTED-GOOGLE-KEY]/g' \
  -e 's/(xox[abprs]-[A-Za-z0-9-]{10,})/[REDACTED-SLACK-TOKEN]/g' \
  -e 's/(eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,})/[REDACTED-JWT]/g' \
  -e 's/(-----BEGIN[A-Z ]+PRIVATE KEY-----)/[REDACTED-PRIVATE-KEY-BEGIN]/g'
