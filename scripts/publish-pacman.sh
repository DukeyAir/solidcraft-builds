#!/usr/bin/env bash
# publish-pacman.sh <dir>: puts the package and the database into the release `pacman`.
# The package goes first, so the database never lists a file that is not there. Keeps the three
# newest packages. Needs GH_TOKEN and GH_REPO.
set -euo pipefail
cd "$1"
gh release view pacman >/dev/null 2>&1 || gh release create pacman --latest=false \
  --title "pacman repository" --notes "Files for pacman, replaced with every build. See the README."
gh release upload pacman --clobber ./*.pkg.tar.zst ./*.pkg.tar.zst.sig
gh release upload pacman --clobber ./*.db ./*.db.sig ./*.files ./*.files.sig
gh release view pacman --json assets \
  -q '[.assets[] | select(.name | endswith(".pkg.tar.zst"))] | sort_by(.createdAt) | reverse | .[3:][].name' |
  while IFS= read -r old; do
    gh release delete-asset pacman "$old" --yes
    gh release delete-asset pacman "$old.sig" --yes
  done
