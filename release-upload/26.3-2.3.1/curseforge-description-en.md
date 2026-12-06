OptiFabric — OptiFine on Fabric
A Fabric mod that brings OptiFine to Fabric. Put OptiFabric and your own OptiFine jar into mods/ and it takes care of the rest — no jar patching by hand, no OptiFine installer to run, no Forge.

ℹ️ OptiFine is not bundled or redistributed. Get the build that matches your Minecraft version from the official site — 1.20.6 and the whole 26.x line (26.1.2 / 26.2 / 26.3) have preview builds only so far.

OptiFabric is developed as one project per release line; the jars are not interchangeable, and each one carries the Minecraft version in its file name:

| Line   | Minecraft                     | Jar                                                                                             | Loader   | Java |
| ------ | ----------------------------- | ----------------------------------------------------------------------------------------------- | -------- | ---- |
| 1.20.6 | 1.20.6                        | OptiFabric-1.1.9+mc1.20.6.jar                                                                   | ≥ 0.19.3 | 21+  |
| 1.21.x | 1.21 – 1.21.11 (ten releases) | OptiFabric-2.2.16+mc&lt;version&gt;.jar                                                         | ≥ 0.19.5 | 21+  |
| 26.x   | 26.1.2 / 26.2 / 26.3          | OptiFabric-Reforged-2.2.11+mc26.1.2.jar / 2.2.13+mc26.2.jar / 2.3.1+mc26.3.jar (one jar each) | ≥ 0.19.5 | 25   |

## Supported OptiFine versions

Click this url to view supported OptiFine versions. [https://github.com/Kynarain/OptiFabric-Reforged/blob/main/docs/OPTIFINE\_VERSIONS.md](https://github.com/Kynarain/OptiFabric-Reforged/blob/main/docs/OPTIFINE_VERSIONS.md)

## Mod compatibility list

Click this url to view mod compatibility list. [https://github.com/Kynarain/OptiFabric-Reforged/blob/main/docs/COMPATIBILITY\_ALL.md](https://github.com/Kynarain/OptiFabric-Reforged/blob/main/docs/COMPATIBILITY_ALL.md) \*\*If you want to use Lithium on 1.20.6,please use OptiLithium Reforged.However for version after 1.20.6,OptiLithium Reforged is not needed. https://www.curseforge.com/minecraft/mc-mods/optilithium-reforged

## Performance

Numbers below come from the third-party **FPS Benchmark** mod([https://www.curseforge.com/minecraft/mc-mods/fps-test-benchmark](https://www.curseforge.com/minecraft/mc-mods/fps-test-benchmark)) (`fpstest-1.0`), one 3-minute scripted run per configuration: 19 cinematic segments (forest, village, combat, redstone, cave, nether, end), deterministic seed `27182`. Every configuration ran on the same machine with a byte-identical `options.txt` — **the mod set is the only variable**.

| Configuration                                                                                    | Mods installed                                                                             | Average FPS           | 1% low                | 0.1% low             | Worst frame             | Lowest FPS |
| ------------------------------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------ | --------------------- | --------------------- | -------------------- | ----------------------- | ---------- |
| Vanilla Fabric (baseline)                                                                        | Fabric API                                                                                 | 3631                  | 774                   | 442                  | 17.2 ms                 | 58         |
| <strong>OptiFabric + OptiFine</strong>                                                           | Fabric API + <strong>OptiFabric 2.2.10</strong> + <strong>OptiFine 1.21.1 HD U J1</strong> | <strong>5040</strong> | <strong>1098</strong> | <strong>713</strong> | <strong>3.3 ms</strong> | 302        |
| <strong>OptiFabric + OptiFine + Lithium + FerriteCore + C2ME</strong> — our usual recommendation | the above + Lithium 0.15.4 + FerriteCore 7.0.3 + C2ME 0.4.0-alpha.0.29 (mc1.21.1)          | 4475                  | 1077                  | 721                  | 3.1 ms                  | 319        |
| Sodium + Lithium (the alternative renderer route)                                                | Fabric API + Sodium 0.8.13 + Lithium 0.15.4                                                | <strong>5680</strong> | 1017                  | 349                  | 12.5 ms                 | 80         |

**What the table says**

*   **OptiFabric + OptiFine averages 38.8% above plain Fabric here**, and its worst frame is 5× better (3.3 ms vs 17.2 ms) — OptiFine's own optimisations do real work, so this mod is not a cost you pay to get OptiFine's features.
*   Against a Sodium stack the average is ~13% behind, but the **tail is better**: 0.1% low 713 vs 349, worst frame 3.1–3.3 ms vs 12.5 ms, lowest FPS 302 vs 80. In other words Sodium is a little faster on average, OptiFabric + OptiFine is steadier.
*   The three "performance" mods measured **neutral-to-negative in this scene** (5040 → 4475). That is expected: this benchmark keeps world generation and ticking deliberately light, which is exactly where C2ME / Lithium / FerriteCore normally earn their keep on a real, long-lived world. Do not read that row as "those mods are useless".

**Test environment (identical in all four runs)**

Minecraft 1.21.1 · Fabric Loader 0.19.5 · Java 22.0.2 · max heap 5836 MB · Intel i5-12600KF · AMD Radeon RX 7800 XT (driver 25.12.1.251128) · Windows 10 · render distance 8 · VSync off · `maxFps:260` (= unlimited) · shaders off · identical `options.txt` · seed 27182.

_Raw reports (per-frame samples included) are published with the source: [https://github.com/Kynarain/OptiFabric-Reforged/tree/1.21.x/benchmarks/2026-10-05-fps-benchmark](https://github.com/Kynarain/OptiFabric-Reforged/tree/1.21.x/benchmarks/2026-10-05-fps-benchmark) — one machine, one run per configuration, one benchmark; treat these numbers as an indication, not a specification._

Why it is needed
OptiFine is built for vanilla (and Forge): its patches are compiled against the official obfuscated names, while Fabric runs in the intermediary namespace. Fabric API also injects into many of the same classes. Put together, the two disagree in ways that are hard to diagnose — different constructor shapes, different synthetic field names, helper methods inlined away, object creation replaced by OptiFine's own subclasses, and so on.

The disagreements are not cosmetic. Remapping without the game on the remapper's classpath silently left 35 methods unmapped in a single class, which showed up as 281 broken abstract contracts and 254 lost virtual overrides. OptiFine's recompiler turns vanilla methods into thin shells that forward to its own overloads — which moves Fabric API's injection points out from under it, and Mixin then fails the whole class at load. OptiFine also replaces classes wholesale (its ChunkOF chunk, its video-settings screen including the superclass) and rewrites the lambda bodies Fabric matches injection points against.

On the 26.x line the problem changes shape: Minecraft 26.1 and newer is unobfuscated — the official names are the runtime names, and there is no yarn and no real intermediary to remap through (26.1.2 publishes only the 0.0.0 placeholder). So that line takes no mappings at all, runs in the official namespace, and carries its own mod id (optifabric\_reforged), because some mods declare "breaks": {"optifabric": "\*"} and Fabric Loader matches that by id — a display-name change would not be enough.

What it does
At the earliest point of startup (the loader's preLaunch), OptiFabric will:

run OptiFine's own installer to extract its patches for the game classes (since 1.21.6 the patches travel as xdelta diffs; optifine.Patcher is used the same way);
drop the volde-ification, and rebuild the lambdas whose targets OptiFine moved (LambdaRebuilder);
remap the patches from official to intermediary — with the game jar in the remapper's classpath and inputs, so members inherited from a supertype keep their mapped names;
repair the known structural conflicts between OptiFine and Fabric API, each one traced down to the bytecode level;
split the result in two: OptiFine's own classes and resources go on the game class path, the patched net/minecraft/\*\* classes go into a ClassCache;
hand the repaired classes to Fabric Loader's own GameTransformer and cache everything under /.optifine//, so later launches reuse it instead of doing the work again (1–2 seconds instead of 5–7).
Steps 2 and 3 are skipped on the 26.x line, which is the whole reason it exists as a separate project.

Replacement happens before Mixin: when a Minecraft class is about to be loaded, Loader asks the game provider's GameTransformer.transform(…) for ready-made bytecode. What OptiFabric hands over is therefore Mixin's input, not its output — which is why other mods' mixins against those same classes keep working. There is one hard constraint that follows from this: before the classes are handed over, nothing may reflect on game classes — a single Class.getMethods() loads every type in those method signatures and pins the class to vanilla for the rest of the session.

The cache directory holds cache-format.txt (currently 26; a mismatch rebuilds everything), Optifine-mapped.jar (OptiFine without MC classes, i.e. what goes on the class path) and Optifine.classes.gz (the patched MC classes).

Installation
Install a client for your Minecraft version with Fabric Loader (≥ 0.19.3 for 1.20.6, ≥ 0.19.5 for 1.21.x and 26.x), on Java 21+ — or Java 25 for the whole 26.x line (26.1.2 / 26.2 / 26.3), which is the game's own requirement.
Put OptiFabric and your own OptiFine jar for that exact version into that instance's mods/ folder. Dropping the OptiFine installer jar in is enough — you do not need to run its installer first (an already-extracted OptiFine with notch/ classes works too). Do not install two OptiFine jars (the game reports DUPLICATED), and do not mix jars from two lines.
Start the game with the Fabric profile — not a launcher-made 1.21.x-OptiFine\_xxx profile, which injects OptiFine itself. The OptiFine version appears in the top left of the title screen when it works, and its options appear in video settings.
Fabric API can be loaded alongside (this port is adapted for it specifically). With version isolation enabled (PCL2 / HMCL), the game directory and mods/ live under versions//, and the .optifine/ cache is created there too.

Requirements

|               | 1.20.6                                                   | 1.21.x                              | 26.x                                                                                                                                                                                                                     |
| ------------- | -------------------------------------------------------- | ----------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Minecraft     | 1.20.6                                                   | 1.21 – 1.21.11 (one jar each)       | 26.1.2 / 26.2 / 26.3 (one jar each)                                                                                                                                                                                       |
| Fabric Loader | 0.19.3 or newer                                          | 0.19.5 or newer                     | 0.19.5 or newer                                                                                                                                                                                                           |
| Java          | 21+ (tested on 25)                                       | 21+ (tested on 25)                  | 25                                                                                                                                                                                                                        |
| Side          | client                                                   | client                              | client                                                                                                                                                                                                                    |
| OptiFine      | preview_OptiFine_1.20.6_HD_U_J1_pre18.jar (preview only) | your own build, exact version match | 26.1.2: preview_OptiFine_26.1.2_HD_U_K1_pre2.jar, 26.2: preview_OptiFine_26.2_HD_U_K2_pre5.jar, 26.3: preview_OptiFine_26.3_HD_U_K3_pre2.jar (preview only, one per release)                                             |
| Optional      | Fabric API (supported)                                   | Fabric API (supported)              | Fabric API (tested 0.155.3+26.1.2, 0.161.0+26.2)                                                                                                                                                                          |

What was verified
Every release is checked by one command, in a single loader, the same way the game loads those classes: the JVM verifier plus an ASM data-flow verifier over every patched class and every OptiFine class, followed by five scanners (mixin member references, [@At](https://github.com/At) injection points, abstract contracts / lost virtual overrides / unresolvable references, invokedynamic handles, local-variable captures).

| Minecraft                                   | Patched game classes (JVM)        | OptiFine classes (JVM)            | ASM verifier | Scanners                                                               |
| ------------------------------------------- | --------------------------------- | --------------------------------- | ------------ | ---------------------------------------------------------------------- |
| 1.20.6                                      | 425 / 425                         | —                                 | 0 problems   | clean                                                                  |
| 1.21.3 / 1.21.4                             | 440 / 440 · 474 / 474             | 816 / 816 · 812 / 812             | 0            | only the disabled-Indigo <a href="https://github.com/At" target="_blank" rel="nofollow">@At</a> misses |
| 1.21.6 / 1.21.7 / 1.21.8                    | 487 / 487 · 500 / 500 · 516 / 516 | 820 / 820 · 823 / 823 · 831 / 831 | 0            | same                                                                   |
| 1.21.9 / 1.21.10 / 1.21.11                  | 519 / 519 · 553 / 553 · 570 / 570 | 832 / 832 · 836 / 836 · 874 / 874 | 0            | same                                                                   |
| 26.1.2                                      | 567 / 567                         | 879 / 879                         | 0            | all columns 0 (this line declares no contains_renderer, so Indigo is live) |
| 26.2                                        | 571 / 571                         | 879 / 879                         | 0            | all 0 (cleaner than the 1.21.x line, which still carries a few disabled-Indigo misses) |
| 26.3                                        | 579 / 579                         | 882 / 888 †                       | 0 (patched)  | 0 problems (836 OptiFine refs resolve only against the patched classes †) |

In game: startup, title screen, single-player, multiplayer servers, block/chunk/item and entity rendering, shaders (verified with ComplementaryReimagined), anti-aliasing on 1.21.3 – 1.21.11, F3 debug screen, with [ERROR]-free sessions and no crash reports. On 26.1.2 Indigo registers its own renderer and mods that generate geometry per block position (LambdaBetterGrass' better grass, connected textures) render correctly with shaders on. On 26.3 the same command reports `Prepared 579 patched classes (0 skipped, 0 failed)`, `verified OK: 579`, `ASM verifier problems: 0`; in game only startup was exercised (title screen, one world, no crash report, no shaders — see below).

† **26.3, why that row is not all green:** four OptiFine classes (`IteratableOptionOF`, `IterableOptionBool`, `IterableOptionInt`, `SliderPercentageOptionOF`) extend `net.minecraft.client.OptionInstance`, which is `final` in the raw 26.3 client. OptiFine patches that class itself (its jar carries a 7,036-byte `OptionInstance.class` xdelta), so the verifier — which links OptiFine's classes against the *unpatched* client jar — cannot define them, and the same cause leaves 836 OptiFine member references pointing at members that only exist in the patched classes. **Measured in game on 2026-11-30: OptiFine's video settings screen opens normally on 26.3** (it shows `OptiFine HD K3_pre1`), the log carries no `IncompatibleClassChangeError`, and no crash report is produced — so those four are a linking artefact of the offline harness, not a defect.

### Compatibility issues that are fixed

All of these were found through real crashes and traced to the bytecode:

Fabric API's ShaderProgramMixin injected before super() → OptiFine's delegating constructor is rewritten, and the inlined identifier creation now copies the game's own Identifier.ofVanilla(…) call (the wrapper targets exactly that call, and new Identifier(…) bypassed it);
fields OptiFine left obfuscated with a mismatching descriptor (e.g. the particle factory table) → realigned by name, type and stored value, following the inheritance hierarchy to find the override;
private helpers OptiFine inlined away while recompiling → the vanilla method body is restored so injections have a target again;
methods OptiFine turned into forwarders to its own overloads (chunk building, model baking, block outline, item models) → vanilla bodies restored — this was behind "every model fails to bake" and invisible blocks;
object creation OptiFine redirects to its own subclass (the ChunkOF chunk object) → an inert marker puts Fabric's NEW injection point back;
a ported fixer that dropped a field initialisation together with the constructor it replaced → the constructor is no longer replaced (this one disconnected multiplayer sessions after two seconds);
lambda bodies recompiled under a different name and signature (lambda$addMainPass$1 grew an argument) → vanilla bodies restored; where OptiFine replaced method references with its own lambdas, LambdaMethodRefFix renames them back to the method name, because that release's Fabric API matches custom injection points by bootstrap handle;
a region constructor that never stored the section position (ChunkCacheOF.renderStart() then NPEs inside a null region) → the fixer calls the six-argument constructor and derives its argument from the packed long the method already has — the 1.21 – 1.21.4 shape takes a ChunkSectionPos object instead, and both shapes are handled;
a Fabric hook whose context OptiFine's render-pass structure never fills in (BEFORE\_BLOCK\_OUTLINE) → StubInjectionTargetFix renames the target and leaves a same-named copy, so the hook injects into code nobody calls: the crash is gone and the block outline is still drawn by OptiFine;
the same trick failing for the moving-blocks renderer hook, whose caller lives in another class and was reaching the injected copy → CallSiteRedirectFix redirects that call site too (without it, multiplayer clients crashed ~30 seconds in);
F3 crashing while nothing was registered as the renderer — declaring contains\_renderer only makes Indigo step aside; Fabric's own debug entries still call Renderer.get() → RendererApiFallback registers an inert placeholder renderer;
the placeholder's first version breaking the whole session — it read the Fabric API interface with Class.getMethods(), which loaded game classes before the patched ones were handed over and pinned them to vanilla forever → the placeholder is now generated with ASM from the interface's class file alone (no type resolution), registered through MethodHandles.findStatic, and only after the classes are in place; on 26.1.2 the renderer API had also moved to api.client.renderer.v1, where the old lookup failed silently;
classes no fixer modifies no longer get their stack frames recomputed — the global override fixer always reports a change, so recomputing every patched class degenerated merged local types to java.lang.Object and the game rejected the class with VerifyError: Bad type on operand stack;
26.x: OptiFine's thin shells leave two same-named methods, while Fabric API names its targets without descriptors → each site is disambiguated (delete the overload nobody calls; rename the one that is still called with CallSiteRedirectFix following its callers). Getting this wrong shows up as LVTGeneratorError: Could not locate method metadata … or as Scanned 0 target(s);
26.x: models that emit their own quads silently vanished — Fabric's terrain hook injects into the BlockPos.betweenClosed loop of the vanilla chunk build, and OptiFine's own compile overload has no such loop, so the hook ran nowhere. FrapiTesselateBridgeFix + OptifineFrapiBridge route that one tessellation call through Fabric's renderer and hand the quads to OptiFine's own BlockQuadOutput, so vertex format, layers, lighting and shader attributes stay OptiFine's; only models whose emitQuads is declared outside net.minecraft. are routed (vanilla models stay on OptiFine's path, or shaders lose OptiFine's extra vertex attributes);
anti-aliasing: the FXAA chain is resolved by the game's post-chain loader from post\_effect/, so an earlier build of this mod that "helpfully" deleted that file made every resource reload log Resource not found: minecraft:post\_effect/fxaa\_of\_2x.json and every anti-aliasing toggle fail with Failed to load post chain. OptiFine's own chain files are now left exactly as they ship, and on 1.21.9 / 1.21.10 — whose post pipeline draws an attribute-less fullscreen triangle from gl\_VertexID while OptiFine's fxaa\_of\_\*.vsh still reads the Position attribute (this was the "antialiasing turns the screen black" bug) — the two vertex shaders are rewritten accordingly.
The full list (symptom / cause / fix) is in the changelog, with the per-round evidence in docs/DEVELOPMENT.md (and docs/PORT\_26.x.md for the unobfuscated line).

### Known issues

*   **26.2 and 26.3: shader packs do not load.** On 26.2 that OptiFine build cancels the shaderpack load outright; on 26.3 its own changelog for `K3 pre1` says `not working: shaders`. Picking a pack has no effect and the game keeps rendering without it — neither is a crash, and neither is something this mod can add back: the OptiFine build has no shader path on those releases. The mod says so once per build in a title-screen notice (on 26.3 with a neutral heading and a `Continue to main menu` button).
*   **26.3: Antialiasing 16x together with Smooth FPS flickers the whole screen.** Measured on 2026-12-01 in a
    loaded world with a still camera (a 64x64 region sampled at ~190 Hz, luminance 0-255): `AA 16 + AF 1 + Smooth
    FPS on` swings by **55.6 / 55.8 / 55.8** across three repeats (about 22% of full range, alternating at roughly
    60 Hz), while `AA 0`, `AA 2`, `AA 4`, `AF 16 + AA 0`, and `AA 16` with **Smooth FPS off** all stay at
    **0.11-0.35**. The flicker therefore needs the antialiasing pass and Smooth FPS together; both are OptiFine's
    own code (its `fxaa_of_*` post chain and its own frame limiter) and this mod patches neither. **Workarounds,
    both verified stable: turn Smooth FPS off (Antialiasing can stay at 16x), or lower Antialiasing to 4x.**
    `K3 pre2` lists `fixed FXAA antialiasing`, and the `Resource not found: minecraft:shaders/post/fxaa_of_2x.json`
    line `pre1` printed with antialiasing on is gone in `pre2`. Reported confirmed on 2026-12-01 that switching Smooth FPS off removes the flicker with Antialiasing kept at 16x.
*   Conflicts with Sodium — both are renderers; do not install them together.
*   Incompatible with RyoamicLights — OptiFine replaces the whole video settings screen (including its superclass), which makes that mod's injection fail and crashes as soon as the screen is opened. OptiFine has built-in dynamic lights (Video Settings → Quality → Dynamic Lights), so it is not needed.
*   Mods that rely on FRAPI/indigo no longer get indigo's custom rendering on 1.20.6 and 1.21.x; terrain is rendered by OptiFine and Renderer.get() returns an inert placeholder (F3 shows OptifineRendererPlaceholder). On 26.1.2 the opposite is true — Indigo registers its own renderer and that geometry renders.
*   Two Fabric API hooks are intentionally inert (the BEFORE\_BLOCK\_OUTLINE event does not fire; the moving-block FRAPI path is bypassed). Both paths still render correctly through vanilla/OptiFine.
*   1.21.6 / 1.21.7 crash as soon as shaders are enabled (NullPointerException … "multiTex" is null in ShadersTex.initDynamicTextureNS). It is not the shader pack (three unrelated packs crash identically, and stripping a pack's custom textures does not help) and not this mod: OptiFine's own preview builds for those two releases inject a call into the first texture creation without the setParentTexture association the later builds perform. All seven OptiFine builds available for them crash the same way. Without shaders both releases start and play.
*   26.1.2 / 26.2 / 26.3 need Java 25 — starting any of them on Java 21 fails before the window appears. That is the game's requirement, not this mod's.
*   OptiFine cannot see resources inside Fabric mods — you will see Unknown resource pack type: …ModNioResourcePack in the log. This is a limitation on OptiFine's side.
*   Shader packs that do not match your OptiFine version log \[Shaders\] Invalid program name: …, Unknown macro value: IRIS\_VERSION or ParseException: Model variable not found: …; those come from the shader pack.
*   Only the releases listed above are covered — other Minecraft versions need their own pass, and OptiFine has published no build at all for 1.21.2 / 1.21.5; **26.3 is the newest release covered here** (its OptiFine build is a preview).
*   Twilight Forest is not fully supported — it reaches the title screen and does enter a world, but \*\*intermittently\*\*: 4 of 11 attempts in one study; in a follow-up, 5 of 19 with the window minimised versus 13 of 18 with the window visible. \*\*Keep the game window visible and in front while the world loads\*\*, and give it at least two to three minutes before concluding it stalled. A stalled attempt leaves the save untouched and can simply be retried.

### Troubleshooting

Where is the cache / how do I force a rebuild? /.optifine//. Delete the .optifine/ folder to force a rebuild — the cache format (26) normally rebuilds it by itself after an upgrade.

Why can't I find \[OptiFabric\] in the log? Its output goes to the launcher console, not to logs/latest.log; the loader only writes log4j output there. Filtering for \[OptiFabric\] shows how many classes were prepared and how many Loader took over.

The game jar cannot be found / I want to point at it manually — add -Doptifabric.mc-jar=.

I want to inspect the patched classes — add -Doptifabric.extract=true; the remapped OptiFine classes are unpacked to .optifine//optifine-classes/.

Stuck on the loading screen — take two thread dumps (jstack , ~15 seconds apart) and compare them. Identical stacks with flat CPU means a real stall; a stack sitting in a native call (glfwSwapBuffers) is a presentation problem, and do not minimise the window while loading (with vsync on the render thread blocks there).

Models/items/textures disappearing wholesale (a log full of Unable to bake … model) — a Fabric mixin failed to transform that class; the outermost message usually hides the real cause. OptiFine turning vanilla methods into forwarders is the usual reason the injection point moved.

Warnings that are normal and can be ignored — \[OptiFine\] (Reflector) Class not present: net.minecraftforge.\* / sun.misc.SharedSecrets (OptiFine probing for Forge and old JDKs), Failed to locate initialiser injection point in (class\_2591,…) (the price of applying OptiFine's BlockEntity patch), \[OptiFabric\] Resource not found: minecraft:shaders/post/fxaa\_of\_{2,4}x.json (OptiFine probing its pre-1.21.6 chain location; the chain in use lives in post\_effect/), and Skipping bad option: lastServer.

### Reporting a problem

Please attach:

logs/latest.log (plus the matching file from crash-reports/ if it crashed — it ends with an -- OptiFabric -- section listing the OptiFine version, jar status and remapped jar path);
your mods/ folder listing;
your OptiFine version (e.g. OptiFine\_1.21.11\_HD\_U\_J9) and which Minecraft version you run.

## License and credits

A port of Chocohead/OptiFabric by Modmuss50 and Chocohead, licensed under MPL-2.0; ported files keep their origin headers. OptiFine itself is neither included nor redistributed — it is spx's work (sp614x), get it from the official site. This is a community port and is not affiliated with, endorsed by or supported by the OptiFine, Fabric or Mojang teams.
