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

## CodeQL (Java/Kotlin)

File: `.github/workflows/codeql-java-kotlin.yml`

Runs CodeQL code scanning in two jobs. `Analyze` builds a Java or Kotlin project with autobuild and runs the `security-extended` and `security-and-quality` queries. `Analyze Actions` scans the repository's GitHub Actions workflow files with the `security-extended` queries.

To use it, add `.github/workflows/codeql.yml` to the repository:

```yaml
name: CodeQL
on:
    push:
        branches: [ "main" ]
    pull_request:
        branches: [ "main" ]
        types: [ opened, synchronize, reopened ]
        paths-ignore:
            - '**/*.md'
            - '**/*.txt'
    schedule:
        - cron: '19 23 * * 3'  # choose a different time in each repository
    workflow_dispatch:
jobs:
    codeql:
        permissions:
            actions: read
            contents: read
            security-events: write
        uses: kiwiproject/github-workflows/.github/workflows/codeql-java-kotlin.yml@<full-commit-SHA> # vX.Y.Z
```

Inputs, all optional:

| Input | Default | Description |
|---|---|---|
| `java-version` | `17` | Java version used to build the project |
| `category` | `/language:java` | Code scanning category for the Java/Kotlin analysis. Keep the repository's current value, so that its alert history stays together. |

Notes:

- The caller must grant all three permissions, because a called workflow cannot have more permissions than its caller.
- The check names are `<caller job> / Analyze` and `<caller job> / Analyze Actions`, for example `codeql / Analyze`. Update any required status checks to match.
- CodeQL default setup must be turned off, or GitHub rejects the results.
- Make sure the repository has a `github-actions` entry in `dependabot.yml`.

## Releasing

Run `scripts/release.sh X.Y.Z` from an up-to-date `main` with a clean working tree. It checks that the checks on `main` have passed and that the tag does not exist, shows the commit it is about to release, and asks for confirmation. Then it creates an annotated tag `vX.Y.Z`, pushes it, and creates a GitHub release with generated release notes. At the end it prints the `uses:` line for each reusable workflow, pinned to the commit SHA. Use `--dry-run` to run the checks without creating anything.

The script requires the GitHub CLI (`gh`) to be installed and authenticated.
