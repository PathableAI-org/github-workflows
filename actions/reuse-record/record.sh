#!/usr/bin/env bash
# Write the reuse record for the current job and tell action.yml where it is.
# Env: JOB_KEY, FINGERPRINT, CHECK_RUN_ID, SCHEME, plus the runner's GITHUB_* context and RUNNER_TEMP.
set -euo pipefail

fail() {
  echo "::error title=reuse-record::$*"
  exit 1
}

job_key=${JOB_KEY:-}
fingerprint=${FINGERPRINT:-}
check_run_id=${CHECK_RUN_ID:-}
[[ $job_key =~ ^[A-Za-z0-9._-]+$ ]] || fail "job-key '$job_key' must match [A-Za-z0-9._-]+"
[[ $fingerprint =~ ^[0-9a-f]{64}$ ]] || fail "fingerprint must be 64 lowercase hex characters"
[[ $check_run_id =~ ^[0-9]+$ ]] || fail "job.check_run_id is empty or not numeric; run this action in a job on a GitHub-hosted runner"

workflow_path=${GITHUB_WORKFLOW_REF#"${GITHUB_REPOSITORY}/"}
workflow_path=${workflow_path%%@*}

name="reuse-${job_key}-${fingerprint}"
dir="${RUNNER_TEMP:?}/reuse-record/${name}"
mkdir -p "$dir"
jq -n \
  --argjson scheme "${SCHEME:?}" \
  --arg job_key "$job_key" \
  --arg fingerprint "$fingerprint" \
  --arg check_run_id "$check_run_id" \
  --arg run_id "$GITHUB_RUN_ID" \
  --arg run_attempt "$GITHUB_RUN_ATTEMPT" \
  --arg workflow_path "$workflow_path" \
  --arg sha "$GITHUB_SHA" \
  '{scheme: $scheme, job_key: $job_key, fingerprint: $fingerprint, check_run_id: $check_run_id,
    run_id: $run_id, run_attempt: $run_attempt, workflow_path: $workflow_path, sha: $sha}' \
  >"$dir/reuse-record.json"

{
  echo "name=$name"
  echo "path=$dir/reuse-record.json"
} >>"${GITHUB_OUTPUT:?}"
