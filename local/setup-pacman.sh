#!/usr/bin/env bash
# Run once, as yourself (it calls sudo): makes pacman trust the signing key, adds the repository
# to pacman.conf, runs a full system update that installs solidcraft-partshelf, and turns the
# programs in ~/.local/bin into links to it, so that menu entries and MCP settings keep working.
#   setup-pacman.sh          set up
#   setup-pacman.sh remove   undo: package, repository, key; the old programs come back
set -euo pipefail
NAME=solidcraft-partshelf
URL="${URL:-https://github.com/DukeyAir/solidcraft-builds/releases/download/pacman}"
KEY="${KEY:-$HOME/.local/share/solidcraft-builds/signing-key.pub.asc}"
CONF="${CONF:-/etc/pacman.conf}"
BIN_DIR="${BIN_DIR:-$HOME/.local/bin}"
die() { echo "ERROR: $*" >&2; exit 1; }

[ "$(id -u)" != 0 ] || die "run this as yourself, not with sudo"
if pgrep -u "$(id -u)" -x solidcraft >/dev/null; then die "close SolidCraft first"; fi
[ -f "$KEY" ] || die "no $KEY: run make-signing-key.sh first"
fpr=$(gpg --batch --with-colons --show-keys "$KEY" | awk -F: '$1=="fpr"{print $10; exit}')
[ -n "$fpr" ] || die "no key in $KEY"

if [ "${1:-}" = remove ]; then
  if pacman -Q "$NAME" >/dev/null 2>&1; then sudo pacman -Rns "$NAME"; fi
  sudo sed -i "/^# $NAME: begin\$/,/^# $NAME: end\$/d" "$CONF"
  sudo pacman-key --delete "$fpr" || true
  for p in solidcraft solidcraft-cli; do
    if [ -L "$BIN_DIR/$p" ]; then rm "$BIN_DIR/$p"; fi
    if [ -e "$BIN_DIR/$p.before-pacman" ] && [ ! -e "$BIN_DIR/$p" ]; then mv "$BIN_DIR/$p.before-pacman" "$BIN_DIR/$p"; fi
  done
  echo "removed"
  exit 0
fi

curl -fsSL -o /dev/null "$URL/$NAME.db" || die "the repository has no package yet ($URL)"
sudo pacman-key --add "$KEY"
sudo pacman-key --lsign-key "$fpr"
if ! grep -qxF "[$NAME]" "$CONF"; then
  sudo cp -p "$CONF" "$CONF.before-$NAME"
  printf '\n# %s: begin\n[%s]\nSigLevel = Required\nServer = %s\n# %s: end\n' "$NAME" "$NAME" "$URL" "$NAME" | sudo tee -a "$CONF" >/dev/null
fi
# A full update, as Arch wants it: never a new package on an old system.
sudo pacman -Syu "$NAME"

for p in solidcraft solidcraft-cli; do
  [ -x "${SYS_BIN:-/usr/bin}/$p" ] || die "$p was not installed; $BIN_DIR is unchanged"
done
for p in solidcraft solidcraft-cli; do
  if [ -e "$BIN_DIR/$p" ] && [ ! -L "$BIN_DIR/$p" ]; then mv -f "$BIN_DIR/$p" "$BIN_DIR/$p.before-pacman"; fi
  ln -sfn "${SYS_BIN:-/usr/bin}/$p" "$BIN_DIR/$p"
done
echo "done: $("$BIN_DIR/solidcraft-cli" --version), updated by pacman from now on"
