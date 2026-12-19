#!/usr/bin/env bash
# Assert one reuse-decide result and its summary line.
#
# Usage: assert.sh <job-key> <filter> <run|skip> <reason> <expected-url-or-empty>
# Env: RESULT_RUN, RESULT_REASON, RESULT_URL, RESULT_FINGERPRINT (the action's JSON outputs), SUMMARY (its summary output)
set -euo pipefail

key=$1 filter=$2 verdict=$3 reason=$4 expected_url=$5
fail() { echo "::error title=self-test $filter::$*"; exit 1; }

want_run=true
[ "$verdict" = skip ] && want_run=false
got_run=$(jq -r --arg f "$filter" '.[$f]' <<<"$RESULT_RUN")
got_reason=$(jq -r --arg f "$filter" '.[$f]' <<<"$RESULT_REASON")
got_url=$(jq -r --arg f "$filter" '.[$f]' <<<"$RESULT_URL")
got_fp=$(jq -r --arg f "$filter" '.[$f]' <<<"$RESULT_FINGERPRINT")

[ "$got_run" = "$want_run" ] || fail "run was '$got_run', expected '$want_run'"
[ "$got_reason" = "$reason" ] || fail "reason was '$got_reason', expected '$reason'"
[ "$got_url" = "$expected_url" ] || fail "reused-run-url was '$got_url', expected '$expected_url'"
[[ $got_fp =~ ^[0-9a-f]{64}$ ]] || fail "fingerprint was '$got_fp', expected 64 hex characters"

prefix="reuse-decide $key/$filter: "
count=$(grep -cF -- "$prefix" <<<"$SUMMARY" || true)
[ "$count" = 1 ] || fail "expected exactly one summary line starting '$prefix', found $count"
want_line="${prefix}${verdict} | ${reason} | ${expected_url:--} | ${got_fp}"
grep -qxF -- "$want_line" <<<"$SUMMARY" || fail "summary line differs; expected '$want_line', summary was: $SUMMARY"
echo "ok: $want_line"
