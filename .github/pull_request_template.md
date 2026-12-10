## What changed

<!-- One paragraph: the problem and the change. Link the issue if there is one. -->

## Which line

- [ ] `26.x` (26.3 / 26.2 / 26.1.2)
- [ ] `1.21.x` (1.21 - 1.21.11)
- [ ] `1.20.6` / `main`
- [ ] Documentation or tooling only

## How it was verified

<!--
Say what you actually ran. "Built" is not "tested": the gates in this repository are the docs gate, the silent-catch
lint, the support-table cross-check and `gradlew build`. In-game verification needs the Minecraft version, the
OptiFine build and the log lines (for example `Prepared N patched classes`, `Loaded shaderpack`).
-->

- [ ] `./tools/check-docs.ps1` passes
- [ ] `./tools/check-silent-catches.ps1` passes
- [ ] `./gradlew build` passes (state the Minecraft target if it is not the branch default)
- [ ] In-game, on: <!-- version + OptiFine build + what you did -->

## Release notes

- [ ] No user-visible change, nothing to add to CHANGELOG
- [ ] Added to CHANGELOG (and to `release/notes/mc<mc>.md` if it changes a released artifact)
