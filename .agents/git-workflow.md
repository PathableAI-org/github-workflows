# Git workflow for github-workflows

## Branches and commits

- Branch from the current `main`. Every change lands on `main` through a pull request; `main` allows squash merges
  only and keeps a linear history.
- Commit messages and pull request titles follow Conventional Commits: `feat:` for a new workflow, action, input or
  output, `fix:` for a behaviour fix, `chore:`, `docs:`, `ci:` or `test:` otherwise, and `feat!:` or a
  `BREAKING CHANGE:` footer for a breaking change. The squash commit takes the pull request title with its number.
- Never force-push a branch with an open pull request, and never rewrite `main`.

## Releases

Callers pin a semantic version tag (`v1.2.3`), the floating major tag (`v1`) or a full commit SHA, never a branch.

- After a merge that changes a workflow or action, the release is the next tag on that merge commit: patch for `fix:`,
  minor for `feat:`, major for a breaking change. Changes only to `docs/`, `test/`, self-tests, `.agents/`, `.claude/`
  or `scripts/` need no release.
- A person pushes release tags and moves the major tag. An agent proposes the tag and the commit in its wrap-up and
  never pushes or moves a tag itself.
- A breaking change starts a new major tag (`v2`) and leaves the old major tag where it is.

## Plugin pin

`.claude/settings.json` pins the `pathable` marketplace's `ref` to the full 40-character SHA of one agent-plugins
commit on its `main`. To bump it, in a task that asks for it:

1. Change the `ref` to the full SHA of the new commit.
2. Read the new release's `orchestrate` skill `profile.md` and the role skills, and update `.agents/orchestration.yml`
   and the role addenda for any key, field or reply line that was renamed, deprecated or added as required.
3. Update the SHA and plugin versions in the `README.md` section "Working with agents".
4. Run `bash scripts/check.sh --base <base>`.

## Pull request body

Open with the attribution lines the session gives, then these headings:

```markdown
## Why

What prompted the change and what the person accepted, in a short paragraph. Link the issue with `Closes #<n>`.

## What changes

A numbered list, one item per workflow, action or file group, each saying what a caller or an agent now sees.

## Evidence

The orchestrate Evidence section, with this repository's evidence extras.

## Release

The tag to push after the merge (patch, minor or major, and why), or "none" with the reason.

## For the reviewer

Anything new that the reviewer should judge, and any caller-facing change.

## Caller follow-ups

Each change a calling repository must make, or none.
```

## Merge

The profile sets `merge: person`. `main` requires a code-owner review from `@PathableAI-org/developers`, and agents
open pull requests under the person's account, so the agent can neither approve nor merge them. A person reviews and
merges. Never enable auto-merge.
