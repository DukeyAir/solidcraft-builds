# shellcheck shell=bash
# Shared by the scripts here. Source it.
FORK_URL="${FORK_URL:-https://github.com/DukeyAir/solidcraft}"
UPSTREAM_URL="${UPSTREAM_URL:-https://github.com/tangency-labs/solidcraft}"
BRANCH="${BRANCH:-partshelf}"

# Release tags only (vX.Y.Z), oldest first; reads tag names on stdin. Nightlies are ignored.
only_releases() { grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | sort -V; }

# Name of the pacman repository; its files live in the release with the tag `pacman`.
# shellcheck disable=SC2034
PACMAN_REPO=solidcraft-partshelf
