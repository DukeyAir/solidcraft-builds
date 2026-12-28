#!/usr/bin/env bash
# Run once: makes the key that signs the pacman packages, keeps it in KEY_DIR (readable by you
# only) and stores the secret part as the GitHub Actions secret SIGNING_KEY. Prints no key.
set -euo pipefail
REPO="${REPO:-DukeyAir/solidcraft-builds}"
KEY_DIR="${KEY_DIR:-$HOME/.local/share/solidcraft-builds}"
export GNUPGHOME="$KEY_DIR/gnupg"

mkdir -p "$GNUPGHOME"
chmod 700 "$KEY_DIR" "$GNUPGHOME"
fingerprint() { gpg --batch --with-colons --list-secret-keys 2>/dev/null | awk -F: '$1=="fpr"{print $10; exit}'; }
if [ -z "$(fingerprint)" ]; then
  gpg --batch --quiet --passphrase '' --quick-generate-key 'solidcraft-builds package signing' ed25519 sign never
fi
key=$(fingerprint)
gpg --batch --armor --export "$key" >"$KEY_DIR/signing-key.pub.asc"
gpg --batch --armor --export-secret-keys "$key" | gh secret set SIGNING_KEY -R "$REPO"
gpgconf --kill gpg-agent
echo "Key $key is set up. Public part: $KEY_DIR/signing-key.pub.asc"
