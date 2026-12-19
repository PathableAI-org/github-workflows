#!/usr/bin/env bash
# Print the fingerprint (64 hex chars) of one filter's selected content.
#
# Usage: fingerprint.sh <scheme-version> <job-key> <filter> <filters-yaml-file> [<fingerprint-command>]
#
# Exit codes: 0 fingerprint printed, 3 the fingerprint command failed, 1 any other error.
# Run it from the root of the checked-out repository.
set -euo pipefail

if [ "$#" -lt 4 ] || [ "$#" -gt 5 ]; then
  echo "usage: fingerprint.sh <scheme-version> <job-key> <filter> <filters-yaml-file> [<fingerprint-command>]" >&2
  exit 1
fi
scheme=$1
job_key=$2
filter=$3
filters_file=$4
command=${5:-}

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

definition=$(yq -o=json 'explode(.)' "$filters_file" | jq -cS --arg f "$filter" '.[$f]')
if [ "$definition" = "null" ]; then
  echo "filter '$filter' is not defined" >&2
  exit 1
fi

# Flatten the definition (anchors may nest lists) into git pathspecs.
specs=()
while IFS= read -r glob; do
  case $glob in
    '!'*) specs+=(":(glob,exclude)${glob#!}") ;;
    *) specs+=(":(glob)$glob") ;;
  esac
done < <(jq -r '[.] | flatten | .[] | if type == "string" then . else error("entry is not a glob string") end' <<<"$definition")

# Files selected by the filter's pathspecs, one per line, as git ls-files prints them.
: >"$tmp/files"
if [ "${#specs[@]}" -gt 0 ]; then
  git -c core.quotepath=off ls-files -- "${specs[@]}" >"$tmp/files"
fi

{
  printf 'scheme:%s\n' "$scheme"
  printf 'job-key:%s\n' "$job_key"
  printf 'filter:%s\n' "$filter"
  printf 'definition:%s\n' "$definition"
} >"$tmp/input"

if [ -n "$command" ]; then
  if ! REUSE_FILES="$tmp/files" REUSE_FILTER="$filter" bash -eo pipefail -c "$command" >>"$tmp/input"; then
    echo "fingerprint command for filter '$filter' failed" >&2
    exit 3
  fi
else
  # Mode, type, blob id and path of each selected file at the checked-out commit.
  git -c core.quotepath=off ls-tree -r --full-tree HEAD |
    awk -F'\t' 'NR == FNR { want[$0] = 1; next } ($2 in want)' "$tmp/files" - >>"$tmp/input"
fi

sha256sum "$tmp/input" | cut -d' ' -f1
