# Branches: one per Minecraft version

This repository keeps the **source of truth** for each release line on its line branch, and one **pinned branch per
Minecraft version** for people who just want to build (or read) that one version. Nothing is duplicated by hand: a
per-version branch is the line branch with `minecraft_version` in `gradle.properties` and the release config in
`release/publish.ps1` pinned to that version, plus a README banner saying so.

## 26.x line (unobfuscated, Java 25)

| Branch | Minecraft | Latest release on it | Notes |
|---|---|---|---|
| `26.x` | 26.1.2 / 26.2 / 26.3 | 2.3.5 (`+mc26.3`) | **Source of truth** — builds all three, `release/publish.ps1 -Version <mc>` |
| `26.3` | 26.3 | 2.3.5 | pinned branch |
| `26.2` | 26.2 | 2.2.13 | pinned branch |
| `26.1.2` | 26.1.2 | 2.2.13 | pinned branch |

A pinned branch builds with a plain `./gradlew build`; the tag it would publish is the same one the line branch
already used for that version (`v2.3.5` for 26.3, `v2.2.13` for 26.2, `v2.2.13+mc26.1.2` for 26.1.2).

## 1.21.x line (obfuscated, yarn/intermediary, Java 21)

| Branch | Minecraft | Notes |
|---|---|---|
| `1.21.x` | 1.21 – 1.21.11 (ten releases) | **Source of truth** — `./gradlew build -Pmc=<version>` |
| `1.21`, `1.21.1`, `1.21.3`, `1.21.4`, `1.21.6`, `1.21.7`, `1.21.8`, `1.21.9`, `1.21.10`, `1.21.11` | that one release | pinned branches; `./gradlew build` builds it |

Tags on this line carry the version in the tag (`v<version>+mc<mc>`), so all ten share the same `mod_version_base`
without fighting over one tag.

## 1.20.6 lines

| Branch | Minecraft | Notes |
|---|---|---|
| `main` | 1.20.6 | the original `optifabric` project |
| `wip/1.20.6-reforged` | 1.20.6 | the Reforged variant |
| `1.20.6` | 1.20.6 | pinned copy of `main` |
| `1.20.6-reforged` | 1.20.6 | pinned copy of `wip/1.20.6-reforged` |

## Release snapshots

`store/*` and `convenience/*` are the per-release snapshots the release checklist pushes (see
`release/MANUAL_RELEASE.md` and `docs/DOWNLOAD_INTEGRITY.md`); they are deliberately kept, not branches to work on.

## CI

The checks workflow runs its gates on **pushes to the line branches only** (26.x, 1.21.x). A pinned branch is a build snapshot: its content is verified locally (see the build results in the release notes) and pushing to it does not spend CI minutes on the line's whole version matrix.

## Building a branch

| Branch | JDK | Command | Artifact |
|---|---|---|---|
| `26.x` | 25 or newer (verified with 27) | `./gradlew build` | `OptiFabric-Reforged-2.3.7+mc26.3.jar` |
| `26.3`, `26.2`, `26.1.2` | 25 or newer (verified with 27) | `./gradlew build` | `OptiFabric-Reforged-<version>+mc<mc>.jar` |

`gradle.properties` already carries the target, so nothing else has to be passed. The first build downloads Minecraft,
Fabric Loader and the mod's dependencies through Loom (network); after that `./gradlew build --offline` works. The jar
lands in `build/libs/`.

**Verified from a clean clone on 2026-12-10** (`git clone --depth 1 -b <branch>` into an empty directory, then
`gradlew build`, JDK 27 with `options.release = 25`):

| Branch | Result |
|---|---|
| `26.3` | `OptiFabric-Reforged-2.3.7+mc26.3.jar`, 190,289 B |
| `26.2` | `OptiFabric-Reforged-2.2.13+mc26.2.jar`, 190,288 B |
| `26.1.2` | `OptiFabric-Reforged-2.2.13+mc26.1.2.jar`, 190,291 B |

The `jar` tasks set `preserveFileTimestamps = false` and `reproducibleFileOrder = true`, so the same tree really does
produce the same bytes: `tools/check-reproducible.ps1` builds twice and compares the SHA-256, and CI runs it on every
push to a line branch. The SHA-256 of the released jar can therefore be reproduced locally.