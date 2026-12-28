#!/usr/bin/env bash
# package.sh <release tag of this repository> <solidcraft-linux-x86_64.tar.gz> <out dir>
# Makes a signed pacman package and a signed pacman database that lists it. Needs Arch's tools,
# a user other than root, and the signing key in the gpg keyring (GPGKEY = its fingerprint).
set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
here=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
tag=$1 tarball=$(realpath "$2") out=$(realpath -m "$3")
: "${GPGKEY:?}"
export GPGKEY
release=${tag%%-*}
[[ $release =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "unexpected tag $tag" >&2; exit 1; }

work=$(mktemp -d "${WORK_ROOT:-${TMPDIR:-/tmp}}/package.XXXXXX")
trap 'rm -rf "$work"' EXIT
cp "$here/arch/PKGBUILD" "$work/"
mkdir -p "$work/bin" "$out"
tar -C "$work/bin" -xzf "$tarball"
# Icons, menu entries and file types of exactly this release.
git clone -q --depth 1 --filter=blob:none --sparse --branch "$release" -c advice.detachedHead=false "$UPSTREAM_URL" "$work/src-assets"
git -C "$work/src-assets" sparse-checkout set assets/platforms/linux assets/icons/app/linux assets/icons/documents/linux

# The time as package release: a rebuild of the same version still counts as newer.
SC_VERSION=${release#v} SC_PKGREL=$(date -u +%Y%m%d.%H%M)
export SC_VERSION SC_PKGREL
(cd "$work" && PKGDEST="$out" PKGEXT=.pkg.tar.zst makepkg --nodeps --sign --key "$GPGKEY")

cd "$out"
repo-add --sign --key "$GPGKEY" "$PACMAN_REPO.db.tar.gz" ./*.pkg.tar.zst
# Release files cannot be symlinks: real copies under the names pacman asks for.
for f in db files; do
  for s in '' .sig; do
    rm -f "$PACMAN_REPO.$f$s"
    mv "$PACMAN_REPO.$f.tar.gz$s" "$PACMAN_REPO.$f$s"
  done
done
rm -f ./*.old ./*.old.sig
ls -l
