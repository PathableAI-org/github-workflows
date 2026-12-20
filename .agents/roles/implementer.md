# Implementer: github-workflows rules

These rules add to the `role-common` and `role-implementer` skills of the `pathable-engineering` plugin. Where they
seem to loosen a core rule, the core rule wins.

## What to read

Read `.agents/actions-rules.md` before you change anything under `.github/workflows/`, `actions/` or `test/`, and
follow it.

## Work

- Update the workflow's or action's guide in `docs/`, its row in `docs/README.md` and the `README.md` catalog when its
  inputs, outputs, permissions or behaviour change. These count as files the brief names.
- Never add a `# shellcheck disable` directive or an actionlint ignore. Report a finding you cannot fix under Conflicts.
- Run `bash scripts/check.sh --base <base>` only when the brief lists it under `quick checks`.
