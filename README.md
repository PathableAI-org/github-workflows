# github-workflows

Organization-shared [GitHub Actions](https://docs.github.com/en/actions) library for **reusable workflows** and **composite actions**.

This is callable platform automation—not the org special [`.github`](https://docs.github.com/en/organizations/collaborating-with-groups-in-organizations/creating-a-default-community-health-file) repository. Product repos call workflows from here; they keep their own `schedule` / `workflow_dispatch` wrappers.

## Layout

| Path | Purpose |
|------|---------|
| [`.github/workflows/`](.github/workflows/) | Reusable workflows (`on: workflow_call`); the one exception is [`self-test-job-reuse.yml`](.github/workflows/self-test-job-reuse.yml), which tests the job-reuse actions on this repository's pull requests |
| [`actions/<name>/`](actions/) | Composite actions (`action.yml`) when step sequences are shared |
| [`docs/`](docs/) | Short usage docs per workflow and action |
| [`test/`](test/) | Fixtures and helpers for the self-test workflow |
| [`scripts/check.sh`](scripts/check.sh) | Local checks: actionlint and ShellCheck |
| [`AGENTS.md`](AGENTS.md), [`.agents/`](.agents/), [`.claude/`](.claude/) | Rules and settings for coding agents |

Do **not** put product-repo schedule/dispatch wrappers here as the primary artifact. Those stay in consuming repos (or later in org `.github/workflow-templates/`).

## Versioning

- Publish semantic version tags (`v1.0.0`, `v1.0.1`, …).
- After a reviewed release, move the floating major tag (`v1`) to the same commit.
- Callers should pin `@v1` or a full commit SHA—not a branch name.

Example:

```yaml
jobs:
  example:
    uses: PathableAI-org/github-workflows/.github/workflows/<workflow>.yml@v1
```

## Conventions

- **Least privilege:** reusable workflows declare only the `permissions:` they need; callers grant what each workflow documents.
- **Pin third-party actions** by full commit SHA, with a version comment (e.g. `# v7`).
- Prefer composite actions under `actions/` when the same step sequence is reused across workflows.

## Catalog

### Workflows

| Workflow | Description | Docs |
|----------|-------------|------|
| [`speckit-upgrade`](.github/workflows/speckit-upgrade.yml) | Refresh Spec Kit project files and open a PR | [docs/speckit-upgrade.md](docs/speckit-upgrade.md) |

### Actions

| Action | Description | Docs |
|--------|-------------|------|
| [`reuse-decide`](actions/reuse-decide/action.yml) | Decide per paths-filter filter whether a job must run or can reuse an earlier pass | [docs/reuse-decide.md](docs/reuse-decide.md) |
| [`reuse-record`](actions/reuse-record/action.yml) | Record that a job passed, for `reuse-decide` to find | [docs/reuse-decide.md](docs/reuse-decide.md) |

## Checks

Run `bash scripts/check.sh` before you push. It runs [actionlint](https://github.com/rhysd/actionlint) on every
workflow, with [ShellCheck](https://www.shellcheck.net/) on their `run:` scripts, and ShellCheck on every `*.sh` file.
If either tool is not installed it downloads a pinned release into `.cache/tools/` and checks its SHA-256 first.

## Working with agents

Claude Code sessions in this repository load [`AGENTS.md`](AGENTS.md) (through [`CLAUDE.md`](CLAUDE.md)) and
[`.claude/settings.json`](.claude/settings.json). The settings enable the `pathable-engineering` and
`pathable-context` plugins from PathAble's [agent-plugins](https://github.com/PathableAI-org/agent-plugins)
marketplace, and deny force pushes, hard resets, auto-merge and environment dumps.

The marketplace `ref` is pinned to the full SHA of one agent-plugins commit, so every session resolves the same plugin
versions: currently `60f8e1b9c0633bdec0cee684eb7e74edc58be58f`, which carries `pathable-engineering` 1.1.0 and
`pathable-context` 0.3.0. [`.agents/git-workflow.md`](.agents/git-workflow.md#plugin-pin) has the bump steps.

Changes can be led through the plugin's orchestration loop: plan with `/pathable-engineering:grill-me`, file the plan
with `/pathable-engineering:to-epic`, then run `/pathable-engineering:orchestrate <issue URL>`. The loop's settings
for this repository are in [`.agents/orchestration.yml`](.agents/orchestration.yml). Agents open pull requests but a
person reviews, merges and pushes release tags.

## License

[Unlicense](LICENSE) — public domain dedication.
