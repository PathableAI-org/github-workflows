# Rules for workflows and actions

These rules hold for everything under `.github/workflows/`, `actions/` and `test/`.

## Callers

- A reusable workflow's `on: workflow_call` inputs, outputs and secrets, and a composite action's `inputs` and
  `outputs`, are its contract with every calling repository. Removing or renaming one, changing its type or default,
  or changing what an output means is breaking: it needs a new major version tag, as
  [Releases](git-workflow.md#releases) says, and the person's approval.
- Adding an optional input with a default that keeps today's behaviour is not breaking.
- Each workflow's header comment says what permissions a caller must grant. Keep it in step with the jobs.

## Security

- Declare only the `permissions:` each job needs, at the job or workflow level. Never use `write-all`.
- Never interpolate an expression into a `run:` script (`run: echo ${{ inputs.x }}`). Pass it through `env:` and quote
  the variable. This holds for inputs, `github.event.*`, step outputs and matrix values alike.
- Pin every third-party action by full commit SHA with its version in a comment (`@<sha> # v7`). Actions from this
  repository are called by relative path (`./actions/<name>`) inside it.
- `actions/checkout` sets `persist-credentials: false` unless a later step pushes with that token.
- Never print a secret or a token, and never write one to `$GITHUB_OUTPUT`, `$GITHUB_ENV` or an artifact.

## Scripts

- Shell lives in `actions/<name>/*.sh` or `test/**/*.sh` when it is longer than a few lines, so ShellCheck sees it
  whole. Scripts start with `set -euo pipefail` and take their inputs as arguments or environment variables.
- Bash only; no other interpreter or package install at run time unless the action's guide documents it.

## Self-tests

- An action or workflow with logic worth testing gets a self-test workflow here, named `self-test-<name>.yml`, that runs
  on this repository's pull requests, path-filtered to what it tests. It is the durable evidence for that action.
- Never add a job that fails on purpose: a red check blocks the person's merge. Test a "job did not succeed" case with a
  job that is skipped.
- Self-test workflows are the only workflows here that are not `workflow_call`; list each in the `README.md` layout row.

## Docs

A new workflow or action gets `docs/<name>.md`, a row in `docs/README.md` and a row in the `README.md` catalog. A change
to its inputs, outputs, permissions or behaviour updates its guide in the same pull request.
