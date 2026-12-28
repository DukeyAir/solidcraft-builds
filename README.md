# solidcraft-builds

Unofficial Linux builds of [SolidCraft](https://github.com/tangency-labs/solidcraft) with the
Partshelf panel from [DukeyAir/solidcraft](https://github.com/DukeyAir/solidcraft) (branch `partshelf`).

- `.github/workflows/build.yml` looks every three hours for a new upstream release or a changed
  `partshelf` branch, replays the fork's commits onto the release, builds and publishes a release
  here. It never pushes to the fork.
- If that fails, it opens an issue and leaves that version alone until the issue is closed or
  `partshelf` changes. Installed programs stay as they are.
- Conflicts in `Cargo.lock` and `assets/locales/en.json` are resolved automatically; any other
  conflict counts as a failure.
- `.github/workflows/package.yml` turns each build into a signed pacman package
  (`solidcraft-partshelf`) and updates the pacman repository in the release `pacman`.

## Installing through pacman

Once, on Daniel's computer:

1. `local/make-signing-key.sh` makes the signing key and stores it as the secret `SIGNING_KEY`.
2. Run the workflow "Pacman package" for the newest release.
3. `local/setup-pacman.sh` trusts the key, adds the repository to `/etc/pacman.conf`, installs the
   package with a full system update and links `~/.local/bin/solidcraft*` to it.
   `local/setup-pacman.sh remove` undoes it.

After that every system update brings the newest build. To go back one version:
`sudo pacman -U /var/cache/pacman/pkg/solidcraft-partshelf-<version>.pkg.tar.zst`.
Do not use `solidcraft-fork install` with it: that puts programs into `~/.local/bin`, which hide
the packaged ones.
