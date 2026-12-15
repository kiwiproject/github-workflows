# github-workflows

A repository containing shared GitHub workflows. Each one is a reusable workflow (`on: workflow_call`) that other repositories call from a small workflow of their own.

Callers should pin to the full commit SHA of a release, with the version in a comment, so that Dependabot (github-actions ecosystem) can update it. Releases use repository-wide semantic version tags (`v1.0.0`, ...). One tag covers every workflow in the repository.

## Dependabot milestone

File: `.github/workflows/dependabot-milestone.yml`

Sets a milestone on pull requests opened by Dependabot. It picks the open milestone with the lowest semantic version, comparing the numeric parts (so 1.12.4 is lower than 2.0.0 and 1.9.0 is lower than 1.10.0). Milestones whose titles are not versions, such as `NEXT` or `BACKLOG`, are ignored. If there is no open version milestone, nothing happens. The job only runs for pull requests authored by `dependabot[bot]`.

To use it, add `.github/workflows/dependabot-milestone.yml` to the repository on its default branch:

```yaml
name: Dependabot milestone
on:
    pull_request:
        types: [ opened, reopened ]
permissions:
    issues: write
    pull-requests: write
jobs:
    milestone:
        uses: kiwiproject/github-workflows/.github/workflows/dependabot-milestone.yml@<full-commit-SHA> # v1.0.0
```

Notes:

- The caller must grant `issues: write` and `pull-requests: write`, because a called workflow cannot have more permissions than its caller.
- Use the plain `pull_request` trigger, not `pull_request_target`.
- Make sure the repository has a `github-actions` entry in `dependabot.yml`, so that Dependabot keeps the pinned SHA up to date.
