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

## Building a branch

| Branch | JDK | Command | Artifact |
|---|---|---|---|
| `1.21.x` | 21 or newer | `./gradlew build` (default version) or `./gradlew build "-Pmc=<version>"` | `OptiFabric-2.2.16+mc<mc>.jar` |
| `1.21` … `1.21.11` (ten pinned branches) | 21 or newer | `./gradlew build` | `OptiFabric-2.2.16+mc<mc>.jar` |

The first build downloads Minecraft, yarn mappings, Fabric Loader and the mod's dependencies through Loom (network);
after that `./gradlew build --offline` works. The jar lands in `build/libs/`.

**Verified from a clean clone on 2026-12-10** (`git clone --depth 1 -b <branch>` into an empty directory, then
`gradlew build`, JDK 21):

| Branch | Artifact | Bytes |
|---|---|---|
| `1.21` | `OptiFabric-2.2.16+mc1.21.jar` | 812,510 |
| `1.21.1` | `OptiFabric-2.2.16+mc1.21.1.jar` | 812,587 |
| `1.21.3` | `OptiFabric-2.2.16+mc1.21.3.jar` | 844,371 |
| `1.21.4` | `OptiFabric-2.2.16+mc1.21.4.jar` | 852,155 |
| `1.21.6` | `OptiFabric-2.2.16+mc1.21.6.jar` | 891,922 |
| `1.21.7` | `OptiFabric-2.2.16+mc1.21.7.jar` | 891,972 |
| `1.21.8` | `OptiFabric-2.2.16+mc1.21.8.jar` | 892,044 |
| `1.21.9` | `OptiFabric-2.2.16+mc1.21.9.jar` | 920,076 |
| `1.21.10` | `OptiFabric-2.2.16+mc1.21.10.jar` | 920,094 |
| `1.21.11` | `OptiFabric-2.2.16+mc1.21.11.jar` | 937,637 |

The `jar` tasks set `preserveFileTimestamps = false` and `reproducibleFileOrder = true`, so the same tree really does
produce the same bytes: `tools/check-reproducible.ps1` builds twice and compares the SHA-256, and CI runs it on every
push to a line branch. The SHA-256 of the released jar can therefore be reproduced locally.