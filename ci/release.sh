#!/bin/sh
# Tag and publish a GitHub release from Conventional Commits. DRY_RUN=1 only prints.
set -eu
cliff() { ${GIT_CLIFF:-npx -y git-cliff@2.14.2} "$@"; }

last=$(git describe --tags --abbrev=0 --match 'v[0-9]*' 2>/dev/null || true)
range=${last:+$last..}HEAD
if ! git log "$range" --format=%B |
  grep -qE '^(feat|fix|perf)(\([^)]*\))?!?:|^[a-z]+(\([^)]*\))?!:|^BREAKING[ -]CHANGE:'; then
  echo "No releasable commits in $range."; exit 0
fi

version=$(cliff --bumped-version)
cliff --unreleased --tag "$version" --output release-notes.md
echo "Releasing $version"; cat release-notes.md
[ "${DRY_RUN:-0}" = 1 ] && exit 0
gh release create "$version" --target "$GITHUB_SHA" --title "$version" --notes-file release-notes.md
