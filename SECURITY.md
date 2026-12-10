# Security policy

## Scope

This repository ships a Fabric mod that **patches OptiFine at runtime**; it never bundles or redistributes OptiFine.
Reports that are in scope are about this mod's own code and release pipeline:

- the transformer/patch pipeline (class rewriting, the patched-class cache under `.optifine/`),
- the downloader that fetches OptiFine from `optifine.net` (integrity check, resumed downloads),
- the release artifacts published from this repository (wrong jar, tampered asset, a tag pointing somewhere else).

Out of scope: bugs in OptiFine itself (report those to OptiFine), bugs in Fabric Loader or the Fabric API, and
Minecraft crashes caused by other mods.

## Supported versions

Only the newest release of each maintained line gets fixes: the `1.21.x` line (`2.2.16`) and the `26.x` line (see
`OptiFineSupport.java`) and the `1.21.x` line (`2.2.16`). Older tags stay online for reproducibility but are not
patched.

## Reporting

Please **do not open a public issue** for a security problem. Use GitHub's private reporting:

1. Open the **Security** tab of this repository.
2. **Report a vulnerability** (private advisory).

Include the Minecraft version, the OptiFabric version, the OptiFine build file name, and either a reproducer or the
precise code path. If private advisories are unavailable, open a normal issue that only asks for a private channel,
without the details.

There is no bug bounty and no response-time SLA; the maintainer answers on a best-effort basis and will publish an
advisory with the fix once one exists.
