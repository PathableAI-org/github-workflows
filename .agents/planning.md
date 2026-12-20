# Planning

This is the planning file the `pathable-engineering` planning skills read (`grilling`, `grill-me`, `grill-with-docs`,
`domain-modeling`, `to-epic`, `to-tickets`, `to-milestone` and `epic-milestone`). The skills hold the method; this file
holds what is specific to github-workflows. Links are relative to `.agents/`.

## Plans

### Delivery

A new or changed reusable workflow or composite action.

1. **Outcome**: what a calling repository can do once it pins the release, and which repository needs it first.
2. **Contract**: the inputs, outputs, secrets and caller permissions, and whether the change breaks
   [a caller](actions-rules.md#callers). Read the current `action.yml` or workflow and its guide before recommending.
3. **Callers**: who calls it today ([Callers](orchestrate.md#callers)) and the follow-up each needs.
4. **Release**: patch, minor or major, as [Releases](git-workflow.md#releases) says.
5. **Verification**: the [evidence channels](verification-harness.md#evidence-channels) that show each criterion, and
   whether a self-test is added or changed (durable) or the evidence is one-off.

## After grilling

- Delivery: run `/pathable-engineering:to-epic`, then `/pathable-engineering:orchestrate <issue URL>`.

## Vocabulary

- Terms come from GitHub Actions' own documentation (reusable workflow, composite action, caller, job, step, matrix)
  and from each action's guide in `docs/`, which owns its own terms, such as `reuse-decide`'s fingerprint and record.
- Example: "`reuse-decide` calls the hashed content of a filter its fingerprint, but you seem to mean the job key."

## Decisions

- How a workflow or action behaves: its guide in `docs/` and its self-test, changed through a task.
- How this repository is developed (its checks, profile, rules): the file under `.agents/` that owns it, changed
  through a task. A new check needs the repository owner's approval.
- A company-wide engineering practice: the `pathable-context` skill says where it goes.
- One change's choice: that change's issue.

## Glossary writes

propose

## Issues

- Labels: none.
- Risk tiers: none. The lead numbers the verifier's claims at intake from the acceptance criteria, as
  [Intake](orchestrate.md#intake) says, so issues carry no claims.
- Slice layers: the workflow or action, its self-test, its guide in `docs/`. A caller's adoption is a separate issue in
  the calling repository.
- Template additions:
  - Epic template: `## Release` after `## Verification`, with the comment
    `<!-- The expected tag bump (patch, minor, major or none) and why, as .agents/git-workflow.md#releases says. -->`
  - Child issue template: `## Release` after `## Acceptance criteria`, with the same comment.
