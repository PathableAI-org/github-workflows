# Scope reviewer: github-workflows rules

These rules add to the `role-common` and `role-scope-reviewer` skills of the `pathable-engineering` plugin. Where they
seem to loosen a core rule, the core rule wins.

## The task

- The task is the issue URL or the task file the request names. Read an issue with
  `gh api repos/PathableAI-org/github-workflows/issues/<n>`; a task file under `.git/orchestrate/` wins where they
  differ.
- Updates to `docs/<name>.md`, `docs/README.md` and the `README.md` catalog that a changed workflow or action needs are
  in scope even when the task does not name them.
- A change to another workflow or action the task does not name, or repository-wide rewording or reformatting, is
  `out of scope`.

## Findings

Use IDs `SR-<n>`.
