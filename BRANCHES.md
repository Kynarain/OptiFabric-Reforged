# Branches: one per Minecraft version

This repository keeps the source of truth for each release line on its line branch, plus one pinned branch per
Minecraft version. A pinned branch is the line branch with `minecraft_version` in `gradle.properties` and the release
config in `release/publish.ps1` narrowed to that version, plus a README banner saying so.

## 1.21.x line (obfuscated, yarn/intermediary, Java 21)

| Branch | Minecraft | Notes |
|---|---|---|
| `1.21.x` | 1.21 – 1.21.11 (ten releases) | **Source of truth** — `./gradlew build -Pmc=<version>` |
| `1.21`, `1.21.1`, `1.21.3`, `1.21.4`, `1.21.6`, `1.21.7`, `1.21.8`, `1.21.9`, `1.21.10`, `1.21.11` | that one release | pinned branches; `./gradlew build` builds it |

Tags carry the version (`v<version>+mc<mc>`), so all ten share the same `mod_version_base` without fighting over one tag.

## 26.x line and 1.20.6 lines

Those live on the same repository: `26.x` (26.1.2 / 26.2 / 26.3, with pinned `26.1.2`, `26.2`, `26.3`), `main` and
`wip/1.20.6-reforged` (with pinned `1.20.6`, `1.20.6-reforged`). `store/*` and `convenience/*` are release snapshots
kept on purpose.

## CI

The checks workflow runs its gates on **pushes to the line branches only** (26.x, 1.21.x). A pinned branch is a build snapshot: its content is verified locally (see the build results in the release notes) and pushing to it does not spend CI minutes on the line's whole version matrix.
