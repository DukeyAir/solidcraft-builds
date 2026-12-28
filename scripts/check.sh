#!/usr/bin/env bash
# Is there something to build? Compares the newest upstream release and the tip of the fork's
# branch with what this repository already released. Writes tag/release/commit/build as
# GitHub step outputs (or to stdout). FORCE=true builds even if there is a build or an open issue.
set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

release=$(git ls-remote --tags --refs "$UPSTREAM_URL" 'v*' | sed 's|.*refs/tags/||' | only_releases | tail -n 1)
commit=$(git ls-remote "$FORK_URL" "refs/heads/$BRANCH" | cut -f1)
[ -n "$release" ] && [ -n "$commit" ] || { echo "could not read the release tags or $BRANCH" >&2; exit 1; }
tag="$release-partshelf.${commit:0:7}"

build=true
if [ "${FORCE:-false}" != true ]; then
  tags=$(gh release list -R "$GITHUB_REPOSITORY" -L 100 --json tagName -q '.[].tagName')
  issues=$(gh issue list -R "$GITHUB_REPOSITORY" --state open -L 100 --json title -q '.[].title')
  if grep -qxF "$tag" <<<"$tags"; then
    echo "$tag is already built" >&2; build=false
  elif grep -qxF "Build failed: $tag" <<<"$issues"; then
    echo "$tag failed before and its issue is still open: close it to try again" >&2; build=false
  fi
fi
printf '%s\n' "tag=$tag" "release=$release" "commit=$commit" "build=$build" | tee -a "${GITHUB_OUTPUT:-/dev/null}"
