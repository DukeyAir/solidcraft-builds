#!/usr/bin/env bash
# prepare.sh <dir> <release tag> <fork commit>
# Clones the fork into <dir> and replays its own commits onto the upstream release.
# Nothing is pushed. Conflicts in Cargo.lock and en.json are mechanical and resolved here; one in
# any other file fails, because that needs judgement (skill solidcraft-fork-update).
set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
dir=$1 release=$2 commit=$3

git clone -q --filter=blob:none --no-checkout --no-tags "$FORK_URL" "$dir"
cd "$dir"
git remote add upstream "$UPSTREAM_URL"
git config remote.upstream.promisor true
git config remote.upstream.partialclonefilter blob:none
git fetch -q --no-tags upstream '+refs/heads/*:refs/remotes/upstream/*' '+refs/tags/v*:refs/tags/v*'
git config user.name "solidcraft-builds"
git config user.email "solidcraft-builds@users.noreply.github.com"

# The fork's own commits: in no upstream branch and no upstream release.
refs=$(git for-each-ref --format='%(refname)' refs/remotes/upstream; git tag -l 'v*' | only_releases | sed 's|^|refs/tags/|')
# shellcheck disable=SC2086
own=$(git rev-list --topo-order --reverse "$commit" --not $refs)
[ -n "$own" ] || { echo "no own commits on $commit" >&2; exit 1; }
# shellcheck disable=SC2086
[ -z "$(git rev-list --merges "$commit" --not $refs)" ] || { echo "merge commits among the fork's own commits" >&2; exit 1; }
base=$(git rev-parse "$(head -n 1 <<<"$own")^")

echo "replaying $(wc -l <<<"$own") commits from $(git describe --tags --always "$base") onto $release"
git checkout -q --detach "$commit"
export GIT_EDITOR=true
rebasing() { [ -d "$(git rev-parse --git-path rebase-merge)" ]; }
git rebase --onto "$release" "$base" || rebasing || exit 1
while rebasing; do
  files=$(git diff --name-only --diff-filter=U)
  [ -n "$files" ] || { echo "the rebase stopped without a conflict" >&2; exit 1; }
  while IFS= read -r file; do
    case "$file" in
      Cargo.lock) git checkout --ours -- "$file" ;; # upstream's; completed after the rebase
      assets/locales/en.json) python3 "$here/merge_locale.py" "$file" ;;
      *) printf 'CONFLICT that needs a person, in:\n%s\n' "$files" >&2; exit 1 ;;
    esac
    git add -- "$file"
    echo "resolved the conflict in $file"
  done <<<"$files"
  # --skip when upstream's side is all that is left of the commit.
  if git diff --cached --quiet; then git rebase --skip || true; else git rebase --continue || true; fi
done
# The lock file must fit the merged manifests, or `cargo build --locked` refuses. This only adds
# what is missing; it does not update other crates.
cargo metadata --format-version 1 >/dev/null
if ! git diff --quiet -- Cargo.lock; then
  git commit -q -m "Complete Cargo.lock" -- Cargo.lock
  echo "completed Cargo.lock"
fi
git log --oneline "$release..HEAD"

# The version in Cargo.toml must be the release's, or the wrong base was used.
version=$(awk '/^\[/{p=($0=="[workspace.package]");next} p&&$1=="version"{gsub(/[" ]/,"",$3);print $3;exit}' Cargo.toml)
[ "v$version" = "$release" ] || { echo "Cargo.toml says $version, expected $release" >&2; exit 1; }
