#!/usr/bin/env bash
#
# Release the workflows in this repository: tag a commit on main as vX.Y.Z with an annotated tag
# and create a GitHub release with generated release notes. Prints the line that callers should use
# to pin the release, which uses the commit SHA and not the SHA of the tag object.
#
# Usage: scripts/release.sh [--dry-run] X.Y.Z
#
# The script checks that main is clean, up to date, and has passing checks, shows what it is about
# to release, and asks for confirmation before it creates anything. With --dry-run it stops after
# the checks and creates nothing.

set -euo pipefail

usage() {
    echo "Usage: $0 [--dry-run] X.Y.Z" >&2
    exit 2
}

fail() {
    echo "error: $*" >&2
    exit 1
}

dry_run=false
version=""
for arg in "$@"; do
    case "$arg" in
        --dry-run) dry_run=true ;;
        -*) usage ;;
        *) [ -z "$version" ] || usage; version="$arg" ;;
    esac
done
[ -n "$version" ] || usage

[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "version must look like 1.2.3, not '$version'"
tag="v$version"

command -v gh > /dev/null || fail "the GitHub CLI (gh) is required"

cd "$(git rev-parse --show-toplevel)"

[ "$(git branch --show-current)" = "main" ] || fail "run this from the main branch"
[ -z "$(git status --porcelain)" ] || fail "the working tree has uncommitted changes"

git fetch --quiet origin main --tags
sha="$(git rev-parse HEAD)"
[ "$sha" = "$(git rev-parse origin/main)" ] || fail "local main is not the same as origin/main"

if git rev-parse --quiet --verify "refs/tags/$tag" > /dev/null; then
    fail "tag $tag already exists locally"
fi
if [ -n "$(git ls-remote --tags origin "refs/tags/$tag")" ]; then
    fail "tag $tag already exists on origin"
fi

repo="$(gh repo view --json nameWithOwner --jq .nameWithOwner)"

# Every check run on the commit must have finished with success, skipped, or neutral, and there
# must be at least one. A check that is still running has no conclusion, so it counts as not passed.
checks="$(gh api "repos/$repo/commits/$sha/check-runs" --jq '[.total_count, ([.check_runs[] | select(.conclusion != "success" and .conclusion != "skipped" and .conclusion != "neutral")] | length)] | @tsv')"
total="${checks%%$'\t'*}"
not_passed="${checks##*$'\t'}"
[ "$total" -gt 0 ] || fail "no checks found for $sha"
[ "$not_passed" -eq 0 ] || fail "$not_passed of $total checks on $sha have not passed"

echo "Release $tag of $repo"
echo "  commit: $sha"
git log -1 --format='  subject: %s' "$sha"
echo "  checks: $total passed"

if $dry_run; then
    echo "Dry run: nothing was created."
    exit 0
fi

read -r -p "Create tag and release $tag at this commit? Type y to continue: " answer
[ "$answer" = "y" ] || fail "cancelled, nothing was created"

git tag --annotate --message "Release $tag" "$tag" "$sha"
git push origin "refs/tags/$tag"
gh release create "$tag" --verify-tag --title "$tag" --generate-notes

echo
echo "Released $tag. Callers should use:"
for file in .github/workflows/*.yml; do
    if grep -q "workflow_call" "$file"; then
        echo "    uses: $repo/$file@$sha # $tag"
    fi
done
