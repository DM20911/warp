#!/bin/sh
# Cost meter — SQLite-backed.
# Schema:
#   usage(ts TEXT, provider TEXT, model TEXT, project TEXT,
#         input_tokens INT, output_tokens INT, cache_read_tokens INT,
#         cache_write_tokens INT, cost_usd REAL)
#
# Pricing (USD per 1M tokens) — update freely.
DB="$HOME/.config/warp-by-dm20911/usage.db"
mkdir -p "$(dirname "$DB")"

cost_init() {
  command -v sqlite3 >/dev/null 2>&1 || return 1
  sqlite3 "$DB" "CREATE TABLE IF NOT EXISTS usage(
    ts TEXT, provider TEXT, model TEXT, project TEXT,
    input_tokens INT, output_tokens INT,
    cache_read_tokens INT, cache_write_tokens INT,
    cost_usd REAL
  );"
}

# price_per_1m <model> -> "in out cache_read cache_write"
price_per_1m() {
  case "$1" in
    opus|claude-opus*)        echo "15 75 1.5 18.75" ;;
    sonnet|claude-sonnet*)    echo "3  15 0.3 3.75"  ;;
    haiku|claude-haiku*)      echo "0.8 4 0.08 1"    ;;
    gpt-5)                    echo "5 15 0.5 0"      ;;
    gpt-5-mini)               echo "0.4 1.6 0.04 0"  ;;
    o3)                       echo "15 60 0 0"       ;;
    gemini-2.5-pro)           echo "2.5 10 0 0"      ;;
    gemini-2.5-flash)         echo "0.3 2.5 0 0"     ;;
    ollama:*|lan*)            echo "0 0 0 0"         ;;
    *)                        echo "0 0 0 0"         ;;
  esac
}

# cost_record provider model in out cache_r cache_w
cost_record() {
  cost_init || return 1
  prov="$1"; model="$2"; in_t="${3:-0}"; out_t="${4:-0}"; cr="${5:-0}"; cw="${6:-0}"
  read p_in p_out p_cr p_cw <<EOF
$(price_per_1m "$model")
EOF
  cost=$(awk "BEGIN { printf \"%.6f\", ($in_t*$p_in + $out_t*$p_out + $cr*$p_cr + $cw*$p_cw)/1000000 }")
  proj=$(basename "$(pwd)")
  sqlite3 "$DB" "INSERT INTO usage VALUES(datetime('now'),'$prov','$model','$proj',$in_t,$out_t,$cr,$cw,$cost);"
  echo "$cost"
}

cost_today() {
  cost_init || return 1
  sqlite3 "$DB" "SELECT printf('%.3f', COALESCE(SUM(cost_usd),0)) FROM usage WHERE date(ts)=date('now');"
}

cost_report() {
  cost_init || return 1
  echo "── Cost report (last 7 days) ──"
  sqlite3 -column -header "$DB" "
    SELECT date(ts) AS day, provider, model, project,
           SUM(input_tokens) AS in_t, SUM(output_tokens) AS out_t,
           printf('%.3f', SUM(cost_usd)) AS usd
    FROM usage
    WHERE ts >= datetime('now','-7 day')
    GROUP BY day, provider, model, project
    ORDER BY day DESC, usd DESC;"
}
