#!/usr/bin/env bash
# Run one read-only query on a Databricks SQL warehouse and save the result
# to a local file.
#
#   run-query.sh --file query.sql
#
# Prints exactly one status line. It never prints result rows or raw warehouse
# error text: the full error goes to a local log, because error messages can
# contain data values.
#
# Configure with environment variables:
#   KDS_RESULTS_DIR   default ~/kevel-query-results
#   KDS_MAX_ROWS      default 10000
#   KDS_DATABRICKS_WAREHOUSE_ID   the SQL warehouse to run on (required)
#
# Authentication is handled by the Databricks CLI. For an agent, sign the CLI in
# as a service principal with read-only access to the Data Shipping tables.
set -uo pipefail

FILE=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --file) FILE="$2"; shift 2 ;;
    *) echo "status=error category=usage"; exit 2 ;;
  esac
done
[[ -f "$FILE" ]] || { echo "status=error category=usage"; exit 2; }

[[ -n "${KDS_DATABRICKS_WAREHOUSE_ID:-}" ]] || { echo "status=error category=usage"; exit 2; }
OUT_DIR="${KDS_RESULTS_DIR:-$HOME/kevel-query-results}"
MAX_ROWS="${KDS_MAX_ROWS:-10000}"
mkdir -p "$OUT_DIR"; chmod 700 "$OUT_DIR"
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
OUT="$OUT_DIR/result-$STAMP.csv"
LOG="$OUT_DIR/error-$STAMP.log"
SQL="$(cat "$FILE")"

# Refuse anything that is not a single SELECT / WITH statement. This is a
# convenience check. The real control is a read-only warehouse role.
python3 - "$FILE" <<'PY' || { echo "status=error category=not_a_select"; exit 3; }
import re, sys
s = open(sys.argv[1]).read()
s = re.sub(r'--[^\n]*', ' ', s); s = re.sub(r'/\*.*?\*/', ' ', s, flags=re.S)
body = s.strip().rstrip(';').strip()
ok = re.match(r'(?is)^(select|with)\b', body) and ';' not in body
bad = re.search(r'(?i)\b(insert|update|delete|merge|drop|alter|create|truncate|grant|revoke|copy|call|put|unload|export)\b', body)
sys.exit(0 if ok and not bad else 1)
PY

classify() {  # map raw error text to a coarse category, never echo the text
  local t; t="$(tr '[:upper:]' '[:lower:]' < "$LOG")"
  case "$t" in
    *"syntax"*|*"parse"*)                              echo syntax ;;
    *"not found"*|*"does not exist"*|*"unresolved"*|*"unrecognized name"*|*"invalid identifier"*) echo unknown_table_or_column ;;
    *"permission"*|*"denied"*|*"not authorized"*|*"insufficient privileges"*) echo permission ;;
    *"bytes billed"*|*"quota"*|*"limit exceeded"*)     echo cost_limit ;;
    *"timeout"*|*"timed out"*|*"cancel"*)              echo timeout ;;
    *"auth"*|*"login"*|*"token"*|*"credential"*)       echo authentication ;;
    *)                                                 echo other ;;
  esac
}

run_databricks() {
  local req resp
  req="$(python3 -c 'import json,sys,os; print(json.dumps({"statement": sys.argv[1], "warehouse_id": os.environ["KDS_DATABRICKS_WAREHOUSE_ID"], "wait_timeout": "50s", "on_wait_timeout": "CANCEL", "row_limit": int(sys.argv[2]), "format": "JSON_ARRAY", "disposition": "INLINE"}))' "$SQL" "$MAX_ROWS")" || return 1
  resp="$(databricks api post /api/2.0/sql/statements --json "$req" 2>"$LOG")" || return 1
  python3 -c '
import csv, json, sys
r = json.loads(sys.argv[1])
if r.get("status", {}).get("state") != "SUCCEEDED":
    open(sys.argv[3], "w").write(json.dumps(r.get("status", {}))); sys.exit(1)
cols = [c["name"] for c in r["manifest"]["schema"]["columns"]]
w = csv.writer(open(sys.argv[2], "w", newline="")); w.writerow(cols); w.writerows(r.get("result", {}).get("data_array") or [])
' "$resp" "$OUT" "$LOG"
}

run_databricks
RC=$?

if [[ $RC -ne 0 ]]; then
  rm -f "$OUT"
  chmod 600 "$LOG" 2>/dev/null
  echo "status=error category=$(classify) log=$LOG"
  exit 1
fi
rm -f "$LOG"
chmod 600 "$OUT"
ROWS=$(( $(wc -l < "$OUT") > 0 ? $(wc -l < "$OUT") - 1 : 0 ))
echo "status=ok rows=$ROWS file=$OUT"
