# Verification harness

What counts as evidence for a claim about a workflow or action here, and how to observe it.

## Evidence channels

| Channel | What it shows | How to observe it |
| --- | --- | --- |
| Local script run | What an action's shell scripts do for given inputs | Run the script with `bash` at the task's head, in a scratch directory, with the inputs and environment the action would pass. Record the command and its output |
| Self-test run | That the action behaves as its self-test asserts inside GitHub Actions | The self-test workflow's run on the pull request's head: `gh api repos/PathableAI-org/github-workflows/actions/runs?head_sha=<sha>`, then the run's jobs and their logs and job summaries. Cite the run URL and the job names |
| Static check | That workflows parse, expressions type-check and scripts pass ShellCheck | `bash scripts/check.sh --base <base>` at the head |
| Workflow file reading | Permissions, pinning, inputs and outputs, and env passing | Read the YAML at the head. Static, so it never shows runtime behaviour on its own |

A claim about runtime behaviour needs a local script run or a self-test run; reading the YAML alone does not show it. A
self-test run exists only once the branch is pushed, so a claim whose only channel is a self-test run is verified
beside CI, after the push.

A run in a calling repository is never this task's evidence, because this task does not write there. When only a caller
can show a claim, record it as a caller follow-up.

## Failing paths

Never push a job that fails on purpose to show a failure path. Show it with a local script run, or with a self-test job
that is skipped, as [Self-tests](actions-rules.md#self-tests) says.
