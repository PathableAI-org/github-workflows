# Code reviewer: github-workflows rules

These rules add to the `role-common` and `role-code-reviewer` skills of the `pathable-engineering` plugin. Where they
seem to loosen a core rule, the core rule wins.

## What to read

Besides the diff, read `.agents/actions-rules.md`. For a changed action, read its whole `action.yml` and every script
it calls; for a changed reusable workflow, read the whole file and its guide in `docs/`.

## Extra categories

Review these as well as the core categories.

- `injection`: an expression (`${{ ... }}`) interpolated into a `run:` script instead of passed through `env:`, or an
  unquoted variable built from an input, event field or step output.
  How to look: search each changed `run:` block for `${{`.
- `permissions`: a job or workflow with more `permissions:` than its steps use, a missing `permissions:` block, or a
  header comment whose caller permissions no longer match the jobs.
  How to look: list what each changed job's steps do with the token and compare it with its `permissions:`.
- `pinning`: a third-party action not pinned by full commit SHA with a version comment, or `persist-credentials` left
  on where no step pushes.
  How to look: read every changed `uses:` line.
- `caller-break`: a removed or renamed input, output or secret, a changed type, default or output meaning, or a new
  required input, on a `workflow_call` workflow or a composite action, without a major release in the pull request's
  Release section.
  How to look: diff each `on.workflow_call` and `inputs`/`outputs` block against the base.
- `red-check`: a job or step that fails on purpose, or a self-test that can only pass by failing.
  How to look: read each changed self-test job's expected result.
- `docs-drift`: a changed input, output, permission or behaviour whose guide in `docs/` or `README.md` catalog row was
  not updated.
  How to look: compare each changed contract line with its guide.
- `suppression`: a new `# shellcheck disable`, actionlint ignore, or change to `scripts/check.sh` that loosens a check.

An `injection`, `caller-break`, `red-check` or `suppression` finding is blocking. A `permissions` finding that widens
access is blocking; one that only leaves access unused is advisory.

## Findings

Use IDs `CR-<n>`.
