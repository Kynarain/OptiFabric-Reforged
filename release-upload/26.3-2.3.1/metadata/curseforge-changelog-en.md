# OptiFabric Reforged 2.2.14+mc26.3 — known limitations on Minecraft 26.3

Two things do not work on **26.3** with `preview_OptiFine_26.3_HD_U_K3_pre1.jar`. Both are limitations of that
OptiFine build on that Minecraft version, not regressions in this mod.

**Shaders do not load.** OptiFine's own changelog for K3 pre1 says `not working: shaders`: selecting a shader
pack in OptiFine has no effect and the game keeps rendering without it. This mod does not force the load —
on 26.2, forcing it left only particles with transparent blocks.

**Antialiasing or anisotropic filtering flickers the whole screen.** With **either** Antialiasing above 0 or
Anisotropic Filtering above 1, the screen flickers at high frequency. Measured by the reporter on 2026-11-29:
`AA 0 + AF 1` plays normally; `AA 16 + AF 1`, `AA 0 + AF 16` and `AA 2 + AF 16` flicker fast; `AA 4 + AF 16`
flickers partly. Fullscreen and frame rate made no difference. Both switches are OptiFine's own texture path
(`TextureUtils.applyAnisotropicLevel` through `EXTTextureFilterAnisotropic`, and its `fxaa_of_*` post chain,
which on 26.3 also logs `Resource not found: minecraft:shaders/post/fxaa_of_2x.json`); this mod does not patch
that path.

**Workaround: leave both off** — Antialiasing 0 and Anisotropic Filtering 1.
