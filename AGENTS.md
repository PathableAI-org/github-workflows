# Agent instructions

This repository is PathAble's library of shared GitHub Actions: reusable workflows under `.github/workflows/`
(`on: workflow_call`) and composite actions under `actions/<name>/`. Other PathAble repositories call them by tag
(`@v1`) or full commit SHA, so a merged change reaches them when a person moves the tag. Nothing here is built or
deployed.

Read the owning file for the task in front of you, only when it is relevant.

| When you are… | Read |
| --- | --- |
| Writing or changing a workflow, an action, its scripts or its self-test | `.agents/actions-rules.md` |
| Branching, committing, tagging a release, writing a pull request body or merging | `.agents/git-workflow.md` |
| Planning a change by interview, or turning a plan into an issue | `.agents/planning.md`, then `/pathable-engineering:to-epic` |
| Leading a change through the `pathable-engineering:orchestrate` loop | `.agents/orchestration.yml` and `.agents/orchestrate.md` |
| Playing a core role in that loop | your role's addendum under `.agents/roles/` |
| Verifying a claim, or choosing evidence for one | `.agents/verification-harness.md` |

`README.md` and `docs/` are for people; read them only when you are changing them or a task asks. Every workflow and
action has a usage guide in `docs/` and a row in the `README.md` catalog, and a change to its inputs, outputs or
behaviour updates both.

## Plugins

`.claude/settings.json` enables the `pathable-engineering` and `pathable-context` plugins from the `pathable`
marketplace, pinned to one agent-plugins commit. Change the pin only in a task that asks for it, as
`.agents/git-workflow.md#plugin-pin` says.

## Before committing

Run `bash scripts/check.sh --base <base>`. It runs actionlint on every workflow, with ShellCheck on their `run:`
scripts, and ShellCheck on every `*.sh` file. When either tool is missing it downloads a pinned, checksum-verified
release into `.cache/tools/`. Fix the code to satisfy a finding; never add a `# shellcheck disable` directive, an
actionlint ignore or a change to the script to get a green run. A person approves any change to the checks.
