---
name: release
description: Release Teleport - version bump, changelog, notarized DMG, GitHub release and Homebrew cask. Use when asked to prepare, cut or publish a release.
---

# Release Teleport

Start from a clean, up-to-date `main`. Agree on the version and release notes with the user first. `X.Y.Z` is the version below.

## Prepare (local)

1. Add a `## vX.Y.Z - YYYY-MM-DD` section to `CHANGELOG.md`. Credit outside contributors.
2. Set `MARKETING_VERSION` in `project.pbxproj` (both configurations). Leave `CURRENT_PROJECT_VERSION` unless asked.
3. `make format && make build`, then commit as `Release vX.Y.Z`.
4. `NOTARY_PROFILE=tidemark-notary make dmg` builds, signs and notarizes `build/release/Teleport.X.Y.Z.dmg`.
5. `git tag -a vX.Y.Z -m "Teleport vX.Y.Z"`.

Stop here. Ask the user to try `build/release/export/Teleport.app`, and publish only on their go-ahead.

## Publish

1. `git push origin main vX.Y.Z`
2. `gh release create vX.Y.Z build/release/Teleport.X.Y.Z.dmg --verify-tag --title vX.Y.Z --notes-file <changelog section>`
3. In `samuelhe52/homebrew-teleport`, set `version` and `sha256` (from the `.dmg.sha256` file) in `Casks/teleport-location.rb`, commit as `teleport-location X.Y.Z` and push.
4. Check the tap's CI run, then `brew update && brew fetch --cask --force samuelhe52/teleport/teleport-location`.

Keep the DMG name: the cask URL depends on it.
