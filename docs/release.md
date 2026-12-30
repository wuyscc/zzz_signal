# Releases

Automatic SemVer releases with git-cliff, run by the `release` job in `.github/workflows/validate.yml` on `main`.

- Conventional Commits. With squash merge, the PR title is the commit message.
- `fix`/`perf` bump PATCH, `feat` MINOR; breaking changes bump MINOR while 0.x. Others do not release.
- Tags `vX.Y.Z` are created by CI only.
- Releasing does not deploy. Users run the scripts from `main`.
- Preview: `DRY_RUN=1 sh ci/release.sh`.
