# Job reuse: `reuse-decide` and `reuse-record`

Skip a job when the content it depends on already passed that job in an earlier run of the same workflow. Two composite
actions work together:

- [`actions/reuse-decide`](../actions/reuse-decide/action.yml) decides, per `dorny/paths-filter` filter, whether the job
  has to run, and says why.
- [`actions/reuse-record`](../actions/reuse-record/action.yml) records a pass, as the last step of a passing job.

A record carries the verdict only. Reusing a job does not restore its outputs or artifacts.

## How a decision is made

For each filter, in this order:

1. `force: 'true'`: run, reason `forced`.
2. The fingerprint could not be computed, or `dorny/paths-filter` failed: run, reason `changed`.
3. paths-filter reports no change for the filter: skip, reason `unchanged`.
4. A valid record exists for the filter's fingerprint: skip, reason `reused`, with the earlier run's URL.
5. Otherwise: run, reason `changed`.

Every detection or lookup failure (no checkout, API error, unreadable data) leads to the job running, never to a skip.
A misconfiguration fails the step with an error: a bad `job-key`, a change-type predicate, a filter of negations only or an unsupported glob in
`filters`, a `fingerprint-commands` name that is not a filter, or persisted checkout credentials.

`unchanged` means "no change since `base`". On a `push` event paths-filter's default base is the previous push, so a
job that failed on one push would be skipped as `unchanged` on the next push that leaves its filter alone. Wire
`force` to the events that must always run (for example pushes to the default branch), or pass a `base` that makes
`unchanged` mean what the job needs.

paths-filter runs with `predicate-quantifier: some-with-excludes`, so a `!glob` removes files from the filter's other
globs, the same selection the fingerprint makes. A filter needs at least one glob that is not negated (write
`['**', '!docs/**']` for "everything but docs"); a filter of negations only is refused. Braces and extglobs are refused because git pathspecs cannot match
them the same way; a filter must list each glob instead.

### The fingerprint

A SHA-256 over the scheme version (`1`), the job key, the filter name, the filter's definition and either the output of
the filter's fingerprint command or the mode, blob id and path of every selected file at the checked-out commit
(`git ls-tree`). The selected files are those matched by the filter's globs read as git `:(glob)` pathspecs, with
`!glob` as `:(glob,exclude)`. A touch that rewrites identical bytes therefore changes nothing. A change to the scheme
version, the key or the filter definition changes every fingerprint.

### The record

An artifact named `reuse-<job-key>-<fingerprint>` holding `reuse-record.json` (scheme, job key, fingerprint, check run
id, run id and attempt, workflow path, commit). A record is accepted only when all hold: the artifact is unexpired and
came from this repository (never a fork); the record names the run that uploaded it; its scheme, job key and fingerprint equal the current ones; its run is in
this repository and has this run's workflow path; and its job completed with conclusion `success`.

## Usage

```yaml
permissions:
  contents: read
  actions: read

jobs:
  decide:
    runs-on: ubuntu-latest
    outputs:
      run: ${{ steps.reuse.outputs.run }}
      fingerprint: ${{ steps.reuse.outputs.fingerprint }}
    steps:
      - uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7
        with:
          fetch-depth: 0
          persist-credentials: false
      - id: reuse
        uses: PathableAI-org/github-workflows/actions/reuse-decide@v1
        with:
          job-key: spec
          filters: |
            spec:
              - 'specs/**'
              - '!specs/**/*.md'

  spec:
    needs: decide
    if: fromJSON(needs.decide.outputs.run).spec
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7
        with:
          persist-credentials: false
      - run: ./run-spec-checks.sh
      # Last step, so it runs only when everything before it passed.
      - uses: PathableAI-org/github-workflows/actions/reuse-record@v1
        with:
          job-key: spec
          fingerprint: ${{ fromJSON(needs.decide.outputs.fingerprint).spec }}
```

If a later job needs the result of a skipped job, test `needs.<job>.result` for `success` or `skipped`.

### `reuse-decide` inputs

| Input | Required | Description |
|-------|----------|-------------|
| `job-key` | yes | Names the job, `[A-Za-z0-9._-]+`. Records only match the same key. |
| `filters` | yes | paths-filter YAML, inline. Each filter is a list of globs; anchors may nest lists. Refused: change-type predicates (`added: ...`), braces `{}` and extglobs `?(` `*(` `+(` `@(` `!(`. |
| `base` | no | Passed to paths-filter `base`. |
| `paths-filter-token` | no | Passed to paths-filter `token`. Default `github.token`; `''` diffs with git against `base` on pull request events. |
| `token` | no | Token for the record lookup. Default `github.token`. |
| `fingerprint-commands` | no | YAML map of filter name to a bash command run in the workspace with `REUSE_FILES` (file listing the selected files, one per line) and `REUSE_FILTER` set. Its stdout is hashed instead of the blob listing, so edits it ignores, such as comments, do not change the fingerprint. A command that exits non-zero makes that filter run. |
| `force` | no | `'true'` makes every filter run with reason `forced`. The action knows no events; the caller decides when to force. |

### Outputs

Composite outputs are static, so each per-filter value is a JSON object keyed by filter name; read one with
`fromJSON(steps.<id>.outputs.run).<filter>`.

| Output | Value |
|--------|-------|
| `run` | filter to boolean |
| `reason` | filter to `unchanged`, `reused`, `changed` or `forced` |
| `reused-run-url` | filter to the earlier run's URL, or `""` |
| `fingerprint` | filter to its 64-hex fingerprint, or `""` when none could be computed |
| `summary` | the decision lines below |

The job summary gets one line per filter, in a fixed format:

```text
reuse-decide <job-key>/<filter>: <run|skip> | <reason> | <url or -> | <fingerprint or -> [| note: ...]
```

### `reuse-record` inputs

| Input | Required | Description |
|-------|----------|-------------|
| `job-key` | yes | The key given to `reuse-decide`. |
| `fingerprint` | yes | The filter's 64-hex fingerprint from `reuse-decide`; anything else fails the step. |
| `retention-days` | no | Days to keep the record; default is the repository's. |

It fails when `job.check_run_id` is empty.

## Requirements

- **Runner:** GitHub-hosted Ubuntu, which provides bash, git, jq, yq v4, gh, unzip and sha256sum.
- **`reuse-decide` permissions:** `actions: read` (artifacts, runs, jobs) and `contents: read`.
- **`reuse-record` permissions:** nothing beyond what `actions/upload-artifact` needs.
- **Checkout:** `actions/checkout` with `persist-credentials: false`, because a fingerprint command runs repository
  code; the action fails if it finds persisted credentials. Use `fetch-depth: 0`, or enough history, where the base or
  merge-group diff needs it.
- **Trusted code only:** fingerprint commands, and the checkout they read, run in your job like any other step. The
  action keeps the lookup token out of their environment, but that is not isolation: never use the action on a checkout
  of untrusted code, such as a fork's pull request under `pull_request_target`.
- **Third-party actions** are pinned by SHA: `dorny/paths-filter` and `actions/upload-artifact`.

## Self-test

[`self-test-job-reuse.yml`](../.github/workflows/self-test-job-reuse.yml) runs on pull requests that touch these
actions. It seeds records, makes later commits with [`test/job-reuse/scenario.sh`](../test/job-reuse/scenario.sh) and
asserts the outputs and the summary line for: unchanged, identical-content touch, comment-only edit under a fingerprint
command, real edit, a record from a job that has not concluded `success` (made inside the still-running check job,
so no check is left red), other job key, older scheme version, unreadable API and `force`.
