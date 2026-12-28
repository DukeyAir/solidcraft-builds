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
- `local/solidcraft-update`, run by hand, installs the newest build into `~/.local/bin`.
  `solidcraft-fork rollback` goes back one build.
