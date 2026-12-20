# Verifier: github-workflows rules

These rules add to the `role-common` and `role-verifier` skills of the `pathable-engineering` plugin. Where they seem
to loosen a core rule, the core rule wins.

## Channels

- Use only the channels in `.agents/verification-harness.md#evidence-channels`. A claim about runtime behaviour needs a
  local script run or a self-test run; reading the YAML alone leaves it `not verified`.
- Run scripts in a scratch directory outside the repository, from a worktree of the head, never in the lead's working
  tree.
- For a self-test run, cite the run URL, the head SHA it ran on and each job's conclusion. A run on another SHA is not
  evidence for this head.
- Never trigger a workflow run, push or dispatch a workflow yourself. When the self-test has not yet run on the head,
  say which claims wait for it.
