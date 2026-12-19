#!/usr/bin/env bash
# Look for a valid reuse record. Print the earlier run's URL and exit 0 when one is found; exit 1 otherwise.
# Every API error, unparsable answer or missing field counts as "no record".
#
# Usage: lookup.sh <job-key> <fingerprint> <scheme-version>
# Env: GH_TOKEN, GITHUB_REPOSITORY, GITHUB_REPOSITORY_ID, GITHUB_WORKFLOW_REF
set -uo pipefail

job_key=$1
fingerprint=$2
scheme=$3
name="reuse-${job_key}-${fingerprint}"

case ${GITHUB_REPOSITORY_ID:-} in '' | *[!0-9]*) exit 1 ;; esac
repo_id=$GITHUB_REPOSITORY_ID
workflow_ref=${GITHUB_WORKFLOW_REF:-}
workflow_path=${workflow_ref#"${GITHUB_REPOSITORY}/"}
workflow_path=${workflow_path%%@*}
[ -n "$workflow_path" ] || exit 1

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

gh api "repos/${GITHUB_REPOSITORY}/actions/artifacts?name=${name}&per_page=100" >"$tmp/list.json" 2>/dev/null || exit 1

# Newest first; never an expired artifact or one produced by a fork.
pairs=$(jq -r --arg name "$name" --argjson rid "$repo_id" '
  [.artifacts[]
    | select(.name == $name and .expired == false
             and .workflow_run.repository_id == $rid
             and .workflow_run.head_repository_id == $rid)]
  | sort_by(.created_at) | reverse | .[] | "\(.id) \(.workflow_run.id)"' "$tmp/list.json" 2>/dev/null) || exit 1

while read -r id artifact_run_id <&3; do
  case $id in '' | *[!0-9]*) continue ;; esac
  case $artifact_run_id in '' | *[!0-9]*) continue ;; esac
  gh api "repos/${GITHUB_REPOSITORY}/actions/artifacts/${id}/zip" >"$tmp/a.zip" 2>/dev/null || continue
  unzip -p "$tmp/a.zip" reuse-record.json >"$tmp/record.json" 2>/dev/null || continue

  jq -e --arg scheme "$scheme" --arg key "$job_key" --arg fp "$fingerprint" '
    (.scheme | tostring) == $scheme and .job_key == $key and .fingerprint == $fp
    and (.run_id | tostring | test("^[0-9]+$")) and (.check_run_id | tostring | test("^[0-9]+$"))' \
    "$tmp/record.json" >/dev/null 2>&1 || continue
  run_id=$(jq -r '.run_id | tostring' "$tmp/record.json")
  check_run_id=$(jq -r '.check_run_id | tostring' "$tmp/record.json")
  # The record must describe the run that uploaded it.
  [ "$run_id" = "$artifact_run_id" ] || continue

  gh api "repos/${GITHUB_REPOSITORY}/actions/runs/${run_id}" >"$tmp/run.json" 2>/dev/null || continue
  url=$(jq -r --argjson rid "$repo_id" --arg path "$workflow_path" '
    select(.repository.id == $rid and .head_repository.id == $rid
           and ((.path // "") | sub("@.*$"; "")) == $path)
    | .html_url // empty' "$tmp/run.json" 2>/dev/null) || continue
  [ -n "$url" ] || continue

  gh api "repos/${GITHUB_REPOSITORY}/actions/jobs/${check_run_id}" >"$tmp/job.json" 2>/dev/null || continue
  jq -e --arg run_id "$run_id" '
    (.run_id | tostring) == $run_id and .status == "completed" and .conclusion == "success"' \
    "$tmp/job.json" >/dev/null 2>&1 || continue

  printf '%s\n' "$url"
  exit 0
done 3<<<"$pairs"
exit 1
