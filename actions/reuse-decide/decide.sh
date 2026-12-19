#!/usr/bin/env bash
# Decide, for each filter, whether its job has to run or can reuse an earlier passing result.
# Configuration mistakes fail loudly; every detection or lookup failure degrades to "run".
#
# Env (set by action.yml): JOB_KEY, FILTERS, FINGERPRINT_COMMANDS, FORCE, LOOKUP_TOKEN, PF_OUTCOME, PF_CHANGES,
# ACTION_PATH, SCHEME. The runner supplies GITHUB_OUTPUT, GITHUB_STEP_SUMMARY and the GITHUB_* context.
set -euo pipefail

fail() {
  echo "::error title=reuse-decide::$*"
  exit 1
}

: "${SCHEME:?}" "${ACTION_PATH:?}"
# Only lookup.sh gets the token in its environment, so fingerprint commands and tools they start do not inherit it.
# This is hardening, not isolation: fingerprint commands run in the caller's job and must be trusted code.
lookup_token=${LOOKUP_TOKEN:-}
unset LOOKUP_TOKEN GH_TOKEN GITHUB_TOKEN
job_key=${JOB_KEY:-}
[[ $job_key =~ ^[A-Za-z0-9._-]+$ ]] || fail "job-key '$job_key' must match [A-Za-z0-9._-]+"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# Commands in the filters can run repository code: refuse a checkout that left credentials in git's config.
if git config --get-regexp '^http\..*\.extraheader$' >/dev/null 2>&1; then
  fail "the checkout persisted credentials; set 'persist-credentials: false' on actions/checkout"
fi

printf '%s\n' "${FILTERS:-}" >"$work/filters.yml"
yq -o=json 'explode(.)' "$work/filters.yml" >"$work/filters.json" 2>/dev/null || fail "filters is not valid YAML"
jq -e 'type == "object" and length > 0' "$work/filters.json" >/dev/null || fail "filters must be a non-empty map of filter name to glob list"

mapfile -t names < <(jq -r 'keys_unsorted[]' "$work/filters.json")

for f in "${names[@]}"; do
  bad=$(jq -r --arg f "$f" '[.[$f]] | flatten | map(select(type != "string")) | length' "$work/filters.json")
  [ "$bad" = 0 ] || fail "filter '$f' has an entry that is not a glob string; change-type predicates (such as 'added: ...') are not supported"
  # Under some-with-excludes a filter with only `!` globs never matches a change, so its job would always be skipped.
  positive=$(jq -r --arg f "$f" '[.[$f]] | flatten | map(select(startswith("!") | not)) | length' "$work/filters.json")
  [ "$positive" != 0 ] || fail "filter '$f' needs at least one glob that is not negated; list what it includes (for example '**') before any '!' glob"
  while IFS= read -r glob; do
    case $glob in
      *'{'* | *'}'* | *'?('* | *'*('* | *'+('* | *'@('* | *'!('*)
        fail "filter '$f': glob '$glob' uses braces or an extglob, which git's :(glob) pathspecs cannot express the same way"
        ;;
    esac
  done < <(jq -r --arg f "$f" '[.[$f]] | flatten | .[]' "$work/filters.json")
done

# Fingerprint commands: a map of filter name to command; unknown names are typos.
echo '{}' >"$work/commands.json"
commands_input=${FINGERPRINT_COMMANDS:-}
if [ -n "${commands_input//[[:space:]]/}" ]; then
  printf '%s\n' "$commands_input" | yq -o=json '.' >"$work/commands.json" 2>/dev/null || fail "fingerprint-commands is not valid YAML"
  jq -e 'type == "object" and all(.[]; type == "string")' "$work/commands.json" >/dev/null ||
    fail "fingerprint-commands must be a map of filter name to shell command"
  while IFS= read -r c; do
    jq -e --arg c "$c" 'has($c)' "$work/filters.json" >/dev/null || fail "fingerprint-commands names '$c', which is not a filter"
  done < <(jq -r 'keys_unsorted[]' "$work/commands.json")
fi

# Detection state; any trouble means every filter runs.
global_note=""
have_changes=1
if [ "${PF_OUTCOME:-}" != "success" ] && [ "${FORCE:-}" != "true" ]; then
  have_changes=0
  global_note="paths-filter did not succeed"
elif [ "${FORCE:-}" != "true" ] && ! jq -e 'type == "array"' <<<"${PF_CHANGES:-}" >/dev/null 2>&1; then
  have_changes=0
  global_note="paths-filter output was unreadable"
fi
have_head=1
if ! git rev-parse --verify -q HEAD >/dev/null 2>&1; then
  have_head=0
  global_note="${global_note:+$global_note; }no checkout found"
fi

run_json='{}'
reason_json='{}'
url_json='{}'
fp_json='{}'
: >"$work/lines"

for f in "${names[@]}"; do
  run=true
  reason=changed
  url=""
  fp=""
  note=$global_note

  if [ "$have_head" = 1 ]; then
    cmd=$(jq -r --arg f "$f" '.[$f] // ""' "$work/commands.json")
    if fp_out=$("$ACTION_PATH/fingerprint.sh" "$SCHEME" "$job_key" "$f" "$work/filters.yml" "$cmd" 2>"$work/fp.err"); then
      fp=$fp_out
    else
      fp=""
      note="${note:+$note; }fingerprint failed: $(tr '\n' ' ' <"$work/fp.err" | cut -c1-200)"
    fi
  fi

  if [ "${FORCE:-}" = "true" ]; then
    reason=forced
  elif [ "$have_head" = 0 ] || [ "$have_changes" = 0 ] || [ -z "$fp" ]; then
    reason=changed
  elif ! jq -e --arg f "$f" 'index($f) != null' <<<"$PF_CHANGES" >/dev/null; then
    run=false
    reason=unchanged
  elif url=$(GH_TOKEN="$lookup_token" "$ACTION_PATH/lookup.sh" "$job_key" "$fp" "$SCHEME") && [ -n "$url" ]; then
    run=false
    reason=reused
  else
    url=""
  fi

  if [ "$run" = true ]; then verdict=run; else verdict=skip; fi
  line="reuse-decide $job_key/$f: $verdict | $reason | ${url:--} | ${fp:--}"
  [ -z "$note" ] || line="$line | note: $note"
  printf '%s\n' "$line" >>"$work/lines"
  echo "$line"

  run_json=$(jq -c --arg f "$f" --argjson v "$run" '. + {($f): $v}' <<<"$run_json")
  reason_json=$(jq -c --arg f "$f" --arg v "$reason" '. + {($f): $v}' <<<"$reason_json")
  url_json=$(jq -c --arg f "$f" --arg v "$url" '. + {($f): $v}' <<<"$url_json")
  fp_json=$(jq -c --arg f "$f" --arg v "$fp" '. + {($f): $v}' <<<"$fp_json")
done

if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
  # Blank lines keep each decision on its own line when GitHub renders the summary.
  while IFS= read -r line; do printf '%s\n\n' "$line"; done <"$work/lines" >>"$GITHUB_STEP_SUMMARY"
fi

{
  echo "run=$run_json"
  echo "reason=$reason_json"
  echo "reused-run-url=$url_json"
  echo "fingerprint=$fp_json"
  echo "summary<<REUSE_DECIDE_EOF"
  cat "$work/lines"
  echo "REUSE_DECIDE_EOF"
} >>"${GITHUB_OUTPUT:?}"
