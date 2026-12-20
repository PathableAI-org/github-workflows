# Leading a task in github-workflows

These are this repository's rules for the lead of the `orchestrate` loop. They add to the
`pathable-engineering:orchestrate` skill and the profile in `.agents/orchestration.yml`.

## Intake

The argument is an issue in this repository, a person's prose, or an existing branch.

1. An issue filed by `/pathable-engineering:to-epic` or `to-tickets` is confirmed scope: use its Outcome, scope,
   exclusions and acceptance criteria as the task. Read it with `gh api repos/PathableAI-org/github-workflows/issues/<n>`.
2. For prose, or an issue without those sections, write the task with the headings Outcome, Scope, Out of scope,
   Acceptance criteria, Callers and Release, send it to the person and wait for their confirmation before building.
   Then keep it in `.git/orchestrate/<branch>.md` in the main clone, never committed.
3. When the selection will run the verifier (any change under `actions/` or `.github/workflows/`), number the claims,
   each with its expected observation and the channel from
   [the verification harness](verification-harness.md#evidence-channels) that will show it.
4. Mark each criterion's evidence one-off unless the task adds or changes a self-test. A self-test is durable evidence;
   a local run of an action's scripts and a single CI run are one-off.

Pass the issue URL, or the task file's absolute path, as `task` to the scope reviewer and the verifier.

## Red on base

- A task that adds or changes a self-test: show the new assertion fails against the base behaviour. Run the self-test's
  script locally in a scratch worktree of the base (`git worktree add --detach`) with the new test files copied in, and
  expect the new assertion to fail. When the assertion only runs inside GitHub Actions, record
  `red on base: not run: assertion needs a GitHub Actions run` and say so under Decided without asking.
- A change to `scripts/check.sh`: plant the break each new or changed check should catch in a scratch worktree and
  expect it to fail.
- Any other task records `red on base: not applicable: no behaviour test changed`.

## Callers

Calling repositories pin a tag or SHA, so a merge reaches none of them until a person pushes a tag. Before a change to a
workflow or action, search for its callers with
`gh api -X GET search/code -f q='org:PathableAI-org "github-workflows/<path>"'` and list them in the task. A change
that breaks a caller's inputs, outputs, secrets or permissions follows [Callers](actions-rules.md#callers). Never write
to a calling repository from this task; list the follow-up in the pull request.

## Stop points

Besides the skill's stop points, stop for the person when:

- the change breaks a caller contract, as [Callers](actions-rules.md#callers) says;
- the change widens a workflow's or job's `permissions:`, or adds a secret;
- the change adds or changes a check in `scripts/check.sh`, adds a workflow that is not a reusable workflow or a
  self-test, or makes a check required on `main` (a person approves new checks);
- the change edits `CODEOWNERS` or `.claude/settings.json`, except a plugin pin bump the task asks for.

## After the merge

1. Remove any worktree you or your subagents left.
2. When the change needs a release, tell the person the tag to push, its commit and why (patch, minor or major), and
   whether to move the major tag. Do not push it.
3. Tell the person each caller follow-up the pull request listed, so it can become its own task in that repository.
