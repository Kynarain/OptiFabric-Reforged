# 26.x 移植:起点与关键结论

> 用户已确认:**26.x 及其之后的 Minecraft 版本是未混淆的**(官方名即运行名)。

## 已验证的事实(Fabric 元数据实测,同一时刻对照)

| 查询 | 结果 |
|---|---|
| `meta.fabricmc.net/v2/versions/yarn/1.21.11` | 正常,返回 `1.21.11+build.1` ~ `build.6`(与 1.21.x 那一线 `build.gradle` 的 `yarnBuilds` 表一致;那张表在同名的另一条分支上,这条 26.x 分支的根 `build.gradle` 里没有 yarn,也没有 `-Pmc`) |
| `meta.fabricmc.net/v2/versions/yarn/26.1.2` | **空数组** —— 没有 yarn 构建 |
| `meta.fabricmc.net/v2/versions/intermediary/26.1.2` | 只有 `net.fabricmc:intermediary:**0.0.0**` —— Fabric 对"无需 intermediary 重映射"的占位 |

结论与用户确认一致:**26.1.2 不需要重映射**,类名就是官方名(`net.minecraft.client.Minecraft` 等)。

本地环境:`versions\26.1.2-Fabric 0.19.5\` 已就位(Fabric Loader 0.19.5 + `fabric-api-0.155.3+26.1.2.jar`),
但**磁盘上没有任何 26.x 的 OptiFine jar** —— 这是开工前的硬阻塞。

## 这件事改变了什么(不是加一行版本号)

这一节是**开工前**写下的判断,当时仓库还是"根目录一个 Gradle 项目 + 一张 `yarnBuilds` 表"的样子。
逐条现在都有结果了,所以下面顺手标了结局,细账在后文各节。

1. **`patcher/fixes/*` 整套会失效**:全部按 `class_XXXX`(intermediary)注册,未混淆版本没有这些名字。
   需逐个改写为官方名注册;每个 fixer 的判据字符串(方法名、字段名、描述符)也要跟着换成官方名。
   示例:那条线上写短 id —— `registerFix("class_5944", …)`;这条分支上换成官方全路径 ——
   `registerFix("net/minecraft/client/renderer/chunk/SectionCompiler", …)` ——
   也就是现在的 `registerOfficialNameFixes()` 那张表(intermediary 那张表留在 1.21.x 分支上)。
2. **官方名 -> intermediary 重映射阶段变成恒等操作**:可以直接跳过(少一步、少一类错误点)。
   `OptifineSetup.getRuntime()` 里的 `Patcher.process(...)` 需要按"未混淆"分支处理(已做,见下文「运行期管线分叉」)。
3. **构建侧换映射**:当时 `build.gradle` 的 `yarnBuilds` 表对 26.x 不适用,最初的想法是"改用官方映射
   (Loom 的 official mappings 路径)",并把 `gradle.properties` 的 `minecraft_version` 指到 26.1.2。
   结果不是这样:这条线换的是 Loom 的**非重映射 flavour**(`net.fabricmc.fabric-loom`,见根 `build.gradle`),
   `mappings` 依赖整个不存在;目标版本只来自根 `gradle.properties` 的
   `minecraft_version=26.1.2`,这条线上也没有 `-Pmc`(下文「实测更正」一节)。
4. **`RemappingUtils` 需要改造**:它当时做 intermediary <-> yarn 的名字/成员映射(`getClassName` 还会无条件加 `net.minecraft.`);
   未混淆版本下这些映射应当是恒等,且该前缀行为要按名字形态判断(见 `docs/DEVELOPMENT.md` 里 A 那次失败的记录)。
   前缀那条已经按这个改了,见下文「顺带修掉的一个真 bug」。
5. **校验脚本的假设同样要改**:`test-downloads/verify-version.ps1` 与 `VerifyPatched` 的断言里有按 `class_XXXX` 统计的列,
   未混淆版本应按官方名统计;`Prepared N patched classes (0 skipped, 0 failed)` 这类口径保持不变。
6. **OptiFine 侧形态待确认**:它的 patcher 原本面向混淆 jar,拿到 26.x 构建后要先看它自己的类和补丁形态。

## 开工前需要的

1. **26.1.x 的 OptiFine jar**(路径即可)—— 唯一硬阻塞;
2. 目标版本 id 确认为 `26.1.2`(本地实例目录名与 FAPI 版本串均为 `26.1.2`)。

## 开工顺序

1. 读官方客户端 jar,确认"未混淆"并据此在管线里分叉(重映射步骤跳过);
2. 加 26.1.2 的构建入口(当时写的是"官方映射 + `minecraft_version`",下文实测更正为"Loom 的非重映射 flavour + `minecraft_version`"),先只求"能编译、能跑通离线管线";
3. 跑基线校验,收集"哪些 fixer 没命中"的清单 —— 这就是本轮移植的待办表;
4. 按官方名重写 fixer(本轮主要工作量),逐项验证,纪律与 1.21.x 相同:
   `Prepared … (0 skipped, 0 failed)`、`verified OK`、`ASM verifier problems: 0`、扫描器三列 0、不得出现 `Failed to prepare` / `define failed`;
5. 真机跑通后再做逐版发布材料(沿用 `release/` 下的框架)。

## 分支

`26.x` 从 `mc1.21.x` 建立。1.21.x 的成果不受影响:八个版本可用、发布材料在 `release/`;
它后来拿到自己的一条分支(`1.21.x`),这条 `26.x` 分支上只剩 26.x 这一条线。

## 已确认的事实(实测,可直接作为动手起点)

### 1. 26.1.2 确实是未混淆的(读真实 jar 得到)

```
versions\26.1.2-Fabric 0.19.5\26.1.2-Fabric 0.19.5.jar
  net/minecraft/client/Minecraft.class        <- 官方名
  net/minecraft/client/Camera.class
  net/minecraft/client/AttackIndicatorStatus.class
  ...
  class_ 形态的条目数: 0                        <- 没有任何 intermediary 名
```

### 2. OptiFine 26.1.2 已就位(BMCLAPI 镜像下载)

```
文件      preview_OptiFine_26.1.2_HD_U_K1_pre2.jar   (另有 pre1)
大小      7797229 字节
SHA-256   F8EB9026E4DA2444E18D5601D3DEDE2BD19CF514D02095FFCDB0E101687C2172
镜像      https://bmclapi2.bangbang93.com/optifine/26.1.2/HD_U_K1/pre2
          (URL 规律:/optifine/<MC 版本>/<类型>/<补丁号>)
落位      test-downloads\  +  versions\26.1.2-Fabric 0.19.5\mods\
```

镜像列表用 `https://bmclapi2.bangbang93.com/optifine/versionList` 查(497 条,含 mcversion/type/patch/filename)。

它**同时带了新式与旧式的 FXAA 资源**(`post_effect/fxaa_of_2x.json` 与 `shaders/post/fxaa_of_2x.{vsh,fsh}`),
当时据此判断"1.21.9/1.21.10 那个抗锯齿黑屏的修法可以平移,不必重踩"。这条链后来走得更彻底:那支补写老式链、
删掉新式 effect 的修复被整个去掉了,两条线都原样保留 OptiFine 自带的 `post_effect/`
(见下文「抗锯齿的 post chain 被我们弄坏了」)。

### 3. 构建侧第一处要改的地方(当时会直接抛错)

当时**根目录那一个项目**的 `build.gradle` 是这样(那张 `yarnBuilds` 表如今在 1.21.x 分支上,这条分支的根
`build.gradle` 里已经没有它):

```groovy
def yarnBuilds = [ "1.21" : "1.21+build.9", ..., "1.21.11" : "1.21.11+build.6" ]
def targetYarn = yarnBuilds[targetMc]
if (targetYarn == null) throw new GradleException("No yarn build is listed for Minecraft " + targetMc + ...)
```

26.1.2 没有 yarn(实测元数据为空),所以当时 `-Pmc=26.1.2` 会**立刻抛这个异常**。要做的分叉(现在都已落地):

1. 26.x 换一套映射路径(Loom 的 official mappings) —— 下文实测更正:不是"用官方 mappings",而是换一个
   **插件**(`net.fabricmc.fabric-loom`),连 `mappings` 依赖都不存在,自然也不走 yarn;
2. **跳过"把 intermediary mappings 打进 jar"**那一步(未混淆下不重映射,`Patcher.process(...)` 的 official->intermediary 阶段成为恒等);
3. 根 `gradle.properties` 的 `minecraft_version=26.1.2` 就是这条线的目标版本(这里没有 `-Pmc`);
4. 之后再谈 `patcher/fixes/*` 按官方名重写(本轮主要工作量,逐个 fixer 的注册名与判据字符串都要换)。

## 当时的布局:两个项目分离(实测通过;后来按线分成了两条分支)

两条线不能共用一份源码 —— 同一份 mixin 不可能既是 yarn 名又是官方名 —— 所以按用户决定把
**1.21.x 与 26.x 拆成两个完全独立的 Gradle 项目**,各自有自己的 `gradle.properties`。
**这是当时的树,现在不是这样了**:两条线各拿一条分支,这条 `26.x` 分支上就是 26.x 一个项目,
而且它就在**仓库根目录**;1.21.x 那个项目连同它的 `gradle.properties` 在同名的 `1.21.x` 分支上。

```
OptiFabric/                   <- 当时(两个项目时期)的样子
  common/src/main/            共享源码:patcher、fixer、mod、util 与资源(与版本无关,两边一起编译)
  v1.21.x/                    1.21.x 项目:fabric-loom + yarn + intermediary,Java 21
    settings.gradle  gradle.properties(minecraft_version=1.21.11)  build.gradle
    src/main/java/.../mixin/  yarn 名的两个 mixin
  v26.x/                      26.x 项目:net.fabricmc.fabric-loom,无 mappings,Java 25
    settings.gradle  gradle.properties(minecraft_version=26.1.2)   build.gradle
    src/main/java/.../mixin/  官方名的两个 mixin
  gradlew(.bat)  gradle/      共用的 wrapper(当时根目录不再是 Gradle 项目)
```

这一线现在(也就是本文件描述的这个树):

```
OptiFabric/                   <- 仓库根目录就是唯一的 Gradle 项目,`26.x` 分支上只有 26.x 一条线
  settings.gradle  gradle.properties(minecraft_version=26.1.2)  build.gradle
  src/main/java/kynarain/cn/optifabric/         patcher、fixer、mod、util
  src/main/java/kynarain/cn/optifabric/mixin/  官方名的两个 mixin(CrashReportMixin / MixinTitleScreen)
  src/main/resources/                          fabric.mod.json、optifabric.mixins.json 与资源
  gradlew(.bat)  gradle/                       wrapper(就在根目录,没有子目录可选)
```

构建(现在这条线只有一种敲法,根目录就是项目):

```
.\gradlew build                                           # 目标 26.1.2,没有 -p,也没有 -Pmc
```

当时两个项目各自的构建命令(靠 `-p` 选目录,两条线互不干扰,以下都实测成功):

```
.\gradlew.bat -p v1.21.x build "-Pmc=1.21.11" --offline   # -> BUILD SUCCESSFUL(含 remapJar/remapSourcesJar)
.\gradlew.bat -p v26.x build                              # -> BUILD SUCCESSFUL
```

**当时 1.21.x 未被触动**:做 2.0.0 那一版时,那个 1.21.x 项目(当时在 `v1.21.x/`,现在在自己那条分支上,项目也在
它那条分支的根目录)的 `build/libs/OptiFabric-1.1.0+mc1.21.11.jar` 与已发布的
`dist/OptiFabric-1.1.0+mc1.21.11.jar` **逐字节相同**(SHA-256 `B3148876…BE71D7`,865253 字节)——
26.x 的改动一行都没落进 1.21.x。(那一线的 1.21.11 jar 后来先单独升到 1.1.1,再与 1.21.3 – 1.21.10 一起升到
1.1.2,见 [`DEVELOPMENT.md`](DEVELOPMENT.md) 里后处理链那一节;只有 1.21 与 1.21.1 仍停在 1.1.0。)
`yarnBuilds` 表与 `-Pmc=` 覆盖没丢,它们跟着 1.21.x 那条线,所以十个 1.21.x 版本照旧从那一个项目构建。

**26.x 当时也能出 jar 了**:那个产物是 `v26.x/build/libs/OptiFabric-1.1.0+mc26.1.2.jar`,156769 字节
(当时还叫 `OptiFabric`、版本基数 1.1.0)。现在这条线构建出来的产物是
`build/libs/OptiFabric-Reforged-2.0.0+mc26.1.2.jar` —— 名字来自根 `gradle.properties` 的
`archives_base_name=OptiFabric-Reforged` 与 `mod_version_base=2.0.0`。
这条线没有 `-Pmc`:它的目标版本就是根 `gradle.properties` 里 `minecraft_version` 那一个值。

> 本机 shell 会把**未加引号**的 `-Pmc=1.21.11` 拆成 `-Pmc=1` + `.21.11`(实测 `cmd /c echo -Pmc=1.21.11`
> 输出 `-Pmc=1 .21.11`),Gradle 于是收到 `mc=1` 并抛出"没有 yarn 构建"。加引号写成 `"-Pmc=1.21.11"` 即可。
> 这是执行环境的参数解析问题,不是仓库问题。这条提醒只对 1.21.x 那条线(它有 `-Pmc=`)有意义,
> 26.x 这条线根本不读这个属性。

### 实测更正:Fabric 官方 26.1.2 移植文档给出的真实做法

`https://docs.fabricmc.net/26.1.2/develop/porting/` 与 `fabric-example-mod` 的 `26.1` 分支写明:

| 项 | 1.21.x(混淆) | 26.1+(未混淆) |
|---|---|---|
| Loom 插件 id | `fabric-loom`(遗留 id,即 remap 版) | **`net.fabricmc.fabric-loom`**(非重映射版) |
| `mappings` 依赖 | `net.fabricmc:yarn:<ver>:v2` | **整行删掉**(非重映射 Loom 没有 mappings 概念) |
| Loader 依赖 | `modImplementation` | `implementation` |
| Java | 21 | **25** |
| 打包任务 | `remapJar`(+ `remapSourcesJar`) | 只有 `jar` |

也就是说 PORT_26.x.md 原先"改用官方映射"的说法不准确:26.x 不是"用官方 mappings",而是**换插件 + 不要 mappings**。
intermediary 元数据也印证了这点:`maven.fabricmc.net/net/fabricmc/intermediary/26.1.2/` 是 **404**,
26.1.2 只发布占位 `net.fabricmc:intermediary:0.0.0`。

### 26.1.2 产物实测(不是推断;当时那个 jar 在 `v26.x\build\libs\` 下,现在这条线上产物落在根目录的 `build\libs\`)

```
v26.x\build\libs\OptiFabric-1.1.0+mc26.1.2.jar        156769 字节
  fabric.mod.json        minecraft "26.1.2", fabricloader ">=0.19.5"
  mappings/mappings.tiny  不存在          <- intermediary 打包在这条线上根本不注册
  Optifabric.class        主版本 69       <- Java 25
  optifabric.mixins.json  compatibilityLevel "JAVA_25"
```

`compatibilityLevel` 必须跟着编译版本走:Mixin 拒绝套用"比 config 声明的 Java 版本更新"的 mixin 类。
`src/main/resources/optifabric.mixins.json` 里放的是 `${mixin_compatibility_level}` 占位符,由根 `build.gradle`
的 `processResources` 展开 —— 这条分支上 `targetJavaVersion = 25`,展开出来就是 `JAVA_25`
(当时是各项目各自展开,实测 `v26.x` 得 `JAVA_25`、`v1.21.x` 得 `JAVA_21`)。

### 两个 mixin 的官方名对照(逐个 `javap` 读 26.1.2 真实 jar 得到)

按用户决定,**1.21.x 那两个 mixin 保持 yarn 名不动**(优先保障 1.21.x,且已验证产物逐字节相同),
它们在那条分支的同一个包里。这条分支上放的是 26.x 的官方名实现,就在
`src/main/java/kynarain/cn/optifabric/mixin/`(`CrashReportMixin.java` 与 `MixinTitleScreen.java`)。
下表就是这一线那份用的对照:

`mixin/CrashReportMixin.java`:

| 1.21.x (yarn) | 26.1.2 (官方) |
|---|---|
| `net.minecraft.util.crash.CrashReport` | `net.minecraft.CrashReport` |
| `net.minecraft.util.crash.CrashReportSection` | `net.minecraft.CrashReportCategory` |
| `CrashReportSection.add(name, value)` | `CrashReportCategory.setDetail(name, value)` |
| `CrashReportSection.addStackTrace(StringBuilder)` | `CrashReportCategory.getDetails(StringBuilder)` |
| `CrashReport.addDetails(StringBuilder)` | `CrashReport.getDetails(StringBuilder)` |

注意最后一行:26.1.2 的 `CrashReport` **同时**有 `getDetails()`(无参,返回 String)和 `getDetails(StringBuilder)`,
所以 `@Inject(method = "getDetails(Ljava/lang/StringBuilder;)V", ...)` 必须写描述符,光写名字会有歧义。

`mixin/MixinTitleScreen.java`:

| 1.21.x (yarn) | 26.1.2 (官方) |
|---|---|
| `client.gui.screen.TitleScreen / Screen / ConfirmScreen` | `client.gui.screens.*` |
| `client.gui.DrawContext` | **`client.gui.GuiGraphicsExtractor`** |
| `Screen.render(DrawContext, int, int, float)` | **`Screen.extractRenderState(GuiGraphicsExtractor, int, int, float)`** |
| `Screen#textRenderer` / `#client` | `Screen#font` / `#minecraft` |
| `TitleScreen#doBackgroundFade` / `#backgroundFadeStart` | `TitleScreen#fading` / `#fadeInStart` |
| `text.Text` | `network.chat.Component` |
| `Text.literal(x).formatted(F)` | `Component.literal(x).withStyle(F)` |
| `util.Formatting` | `ChatFormatting` |
| `util.math.MathHelper` | `util.Mth` |
| `DrawContext#drawTextWithShadow(font, s, x, y, colour)` | `GuiGraphicsExtractor#text(font, s, x, y, colour)` |
| `Util.getOperatingSystem().open(x)` | `Util.getPlatform().openUri(String)` / `.openFile(File)` |
| `Util.getMeasuringTimeMs()` | `Util.getMillis()` |
| `MinecraftClient#keyboard` | `Minecraft#keyboardHandler` |

**尚未在游戏内验证**:26.1 把"往 draw context 里画"改成了"抽取渲染状态(render state)+ 独立渲染器",
所以版本号角标是从 `extractRenderState` 里加进去,而不是原来的 `render`。这是对新 API 的忠实读法,
但要真的看到字出现在屏幕上才算数。

**另一条好消息**:当初 26.x 编译失败时,37 个错误**只出在这两个 mixin 文件里**。`mod/*`、`patcher/*`、
`patcher/fixes/*`、`util/*` 全部在官方名命名空间下**原样编译通过** —— 因为 fixer 是用**字符串**
写类名/方法名的(`class_XXXX` 只是字符串常量),不依赖编译期的游戏类型。也就是说
`patcher/fixes/*` 的官方名重写是**运行期行为**问题(注册名与判据字符串要换),不是编译问题。

## 运行期管线分叉(已完成)

### 关键发现:26.x 的 runtime namespace 是 `official`,不是 `intermediary`

这条此前只是推测,现在从 Fabric Loader 0.19.5 的字节码里读实了。`MappingConfiguration.computeRuntimeNamespace()`:

```java
String ns = "official";                                  // 没有映射时的默认值
if (hasAnyMappings()) {                                  // = getMappings().getClasses().isEmpty() 取反
    ns = launcher.isDevelopment() ? "named" : "intermediary";
    if (!getNamespaces().contains(ns)) ns = "official";
}
return gameProvider.getRuntimeNamespace(ns);
```

26.1.2 只发布占位的 `intermediary:0.0.0`(空映射),所以 `hasAnyMappings()` 为 **false**,命名空间落在 **`official`**。

**这直接推翻了两处原有假设**:

1. `OptifineSetup` 原来的守卫是 `if (!"intermediary".equals(namespace)) throw ...` —— 在 26.x 上会**直接抛异常**,
   OptiFine 根本load不起来;
2. 原计划写的"official -> intermediary 重映射成为恒等,可以留着不管"也不对:**不能留**。
   jar 是为两个世界之一构建的,26.x 的产物**根本不带 mappings**,重映射器没有东西可读。

### 实际改动(运行期判断,不分线:都在 `src/main/java/kynarain/cn/optifabric/` 里)

| 位置 | 改动 |
|---|---|
| `OptifineSetup.getRuntime()` | 守卫接受 `intermediary` **或** `official`;`official` 时**整段跳过** `remapOptifine(...)`,直接拿 de-volderfy 之后的 jar 往下走 |
| `OptifineMappings.hasBundledMappings()` | 新增:`/mappings/mappings.tiny` 在不在 |
| `OptifineMappings.findFieldRenames(...)` | 没有自带映射时直接返回空表 |

第三处是必须的:`OptifineInjector` **每次运行都会调** `findFieldRenames`(它修的是 OptiFine 把某些字段
留成混淆名的情况,比如粒子工厂表 `k` vs `field_3835`)。26.x 下 OptiFine 的补丁本来就是按官方名编的,
没有"遗留混淆名"可修,语义上返回空表才对;同时这也避开了那条会去读不存在映射的路径。

### 还没做的,以及为什么

**`RemappingUtils` 这轮故意没动。** 它服务于 `patcher/fixes/*` 的判据字符串(`getClassName("class_437")` 之类),
只有等 fixer 换成官方名之后,改它才有可观测效果、也才可验证。现在改属于无法验证的瞎动 —— 而且
`docs/DEVELOPMENT.md` 的"A. 1.21.6/1.21.7 启动崩溃"一节正好记着这块前缀行为踩过的坑
(`registerFix` 内部会过一遍 `getClassName`)。

好消息是它**不会炸**:`MappingResolverImpl.mapClassName` 对未知名字是**原样返回**(只在名字含 `/` 时报格式错),
所以 26.x 下 fixer 注册表能正常初始化,只是每个 fixer 的判据都匹配不上 —— 也就是"找到就跳过",
正好是这一步留给下一步的基线状态。

### 1.21.x 的行为未变(推理 + 实跑回归验证)

新增分支只在 `namespace == "official"` 时生效;1.21.x 是 `intermediary`,所以守卫、重映射、`findFieldRenames`
三条路径的走向与改动前**逐条相同**。注意:这次**产物哈希必然变了**(改的是源码,不是构建配置),
所以先前"与 dist 逐字节相同"那条验收标准在这一步**不适用** —— 真实验收是仓库自己的离线校验,已实跑:

```
powershell -File test-downloads\verify-version.ps1 -Version 1.21.11 -SkipBuild
  Prepared 570 patched classes (0 skipped, 0 failed)
  verified OK: 570        FAILED: 0        ASM verifier problems: 0
  OptiFine 自己的类: 874 全过,FAILED 0,ASM problems 0
  RefmapScan      MISSING members: 0
  RuntimeContractScan  broken 0 / lost 0 / unresolvable 0
  LambdaScan      DANGLING handles: 0
  AtTargetScan    PROBLEMS: 4
```

`AtTargetScan PROBLEMS: 4` **不是回归**:未被我碰过的 `verify-1.21.10.log` 里是**一字不差的同样 4 条**
(`class_776` 两条、`class_9810` 两条),整个 1.21.8–1.21.11 家族的基线都是 4(1.21.1/1.21.3/1.21.4 是 2,1.21 是 3)。
这是已知基线,不是这次改动引入的。

> 跑校验时踩到一处**搬家留下的坑**,已修:`test-downloads/harness-cp.txt` 里把 mod 的编译产物
> 硬编码成了 `<根>\build\classes\java\main` 与 `<根>\build\resources\main`。当初把两个项目分出去之后,
> 根目录不再是 Gradle 项目,这两条已失效,`VerifyPatched` 直接 `NoClassDefFoundError: OptifineSetup`,
> 于是改成了 `v1.21.x\build\classes\java\main` / `v1.21.x\build\resources\main`(两个项目时期的路径)。
> 现在的布局正好相反:两条线各自在自己的分支上把项目放在**仓库根目录**,所以编译产物又回到
> `<根>\build\classes\java\main` / `<根>\build\resources\main`,harness 的 classpath 要按这个来认。
> 另外首次跑之前要清掉 `test-downloads\mc<版本>\game\.optifine` 缓存,否则管线走的是缓存、**不会**执行改过的代码。

## 26.x 离线校验通道(已完成,一条命令)

`test-downloads\verify-26.ps1` —— 1.21.x 那套 `verify-version.ps1` 的 26.x 对应物:

```
powershell -NoProfile -ExecutionPolicy Bypass -File test-downloads\verify-26.ps1
```

与 1.21.x 版的四处不同,每一处都是未混淆这件事逼出来的:

| 项 | 1.21.x | 26.x |
|---|---|---|
| 映射文件 | 该版本的 yarn tiny | **没有**(26.1.2 不发 yarn),所以给扫描器一个**不存在的路径** |
| 游戏 jar 与校验 jar | 混淆客户端 vs intermediary 客户端 | **同一份**(official 命名空间下两者就是一个) |
| 校验 classpath | Loom 产出的未签名 jar | 自行去签名的客户端 jar(见下) |
| 传递命名空间 | 默认 `intermediary` | `-Dharness.namespace=official` |

**两个坑值得记住**:

1. **扫描器会静默加载 `test-downloads\yarn-mappings.tiny`。** 那个文件是仓库里 1.21.x 的一份遗留,
   扫描器只在"给的路径存在"时才加载 —— 不显式给一个不存在的路径,它就会拿 1.21.x 的 yarn 表去解释
   26.x 的官方名,把每个引用都解析错。脚本里显式传不存在的路径,让扫描器进入"名字已经是运行期名字"模式。
2. **校验 classpath 必须是未签名的客户端 jar。** 直接拿 Mojang 那份签名 jar,`VerifyLoader` 会抛
   `SecurityException: signer information does not match`——我们的补丁类没签名,不能和已签名类同包。
   这不是 mod 的问题(Fabric Loader 在真实启动里会剥掉签名),是 harness 口径问题;
   脚本会自动去签名(`META-INF/*.SF|RSA|DSA` + 重写 `MANIFEST.MF`),产出的状态与 Loom 为 1.21.x 产出的那份一致。

### fixer 注册表:这条线上只有官方名那一张

`OptifineFixer` 在这条分支上只登记一张表:`registerOfficialNameFixes()`(官方名键,**刻意很短**,
由基线驱动而不是照着翻译)。运行期"按命名空间挑表"的那个 `if (RemappingUtils.hasOfficialNames())` 分叉
不在这条线上 —— `registerIntermediaryNameFixes()` 那一整块(`class_XXXX`(intermediary)键)跟着 1.21.x 那条线,
在它自己的分支上(`RemappingUtils` 里的 `hasOfficialNames()` 判断本身还留着,但源码里已经没有调用点,
它不再决定用哪张表;1.21.x 分支同样直接调它自己那张表)。

为什么不照翻译:当时(两张表并存的阶段)把整张 intermediary 表在 26.x 上留成死表跑基线,得到的已经是
`Prepared 566 (0 skipped, 0 failed)` + RefmapScan `MISSING 0` + RuntimeContractScan `0/0/0`
+ LambdaScan `DANGLING 0`。也就是说 1.21.x 那些条目所修的冲突**在 26.1.2 上大多根本不存在**,
把名字照搬过去等于给不存在的字节码形状注册修补。只有扫描器真正报出来的才登记。

### 26.1.2 基线(实测)

```
powershell -File test-downloads\verify-26.ps1
  [OptiFabric] Minecraft 26.1.2 ships unobfuscated (runtime namespace "official"), so OptiFine needs no remapping
  [OptiFabric] Restored vanilla net/minecraft/client/resources/model/ModelManager.lambda$loadBlockModels$2(...)
  [OptiFabric] Wrote assets/minecraft/shaders/post/fxaa_of_2x.json / _4x.json
  [OptiFabric] Dropped assets/minecraft/post_effect/fxaa_of_2x.json / _4x.json
  Prepared 566 patched classes (0 skipped, 0 failed)
  verified OK: 566   FAILED: 0   ASM verifier problems: 0
  OptiFine 自己的类: 881 个,879 全过,FAILED 0,not applicable(NeoForge)2,ASM 0
  AtTargetScan PROBLEMS 0 / RefmapScan MISSING 0 / RuntimeContractScan 0-0-0 / LambdaScan DANGLING 0
```

（那两行 `Wrote assets/minecraft/shaders/post/fxaa_of_2x.json / _4x.json` 与
`Dropped assets/minecraft/post_effect/fxaa_of_2x.json / _4x.json` 是当时那版 post-chain 修复打的;
那支修复后来被整个去掉了,今天跑这条线只会看到
`[OptiFabric] Leaving OptiFine's post_effect/ files alone on 26.1.2…`。）

对照 1.21.11(`Prepared 570`、`AtTargetScan PROBLEMS 4`),26.x **全绿且问题更少**。

### 基线里唯一一个真实问题(已修)

唯一的 `AtTargetScan` 问题:

```
[NO INSTRUCTION] net/minecraft/client/resources/model/ModelManager.lambda$loadBlockModels$2(Ljava/util/Map$Entry;)
                 Lcom/mojang/datafixers/util/Pair; has no INVOKE of Pair.of(...)
  -> net.fabricmc.fabric.mixin.client.model.loading.ModelManagerMixin.actuallyDeserializeModel
```

这就是 1.21.x 那条 `class_1092 / method_65750` 的同一个冲突、换了形状:那边 OptiFine 重编译把 lambda
**改了名**,这边 lambda **名字与描述符都在**,但重编译把 mixin 的 `@At` 需要的 `Pair.of` 调用**删掉了**。
两边 jar 都实测过(不是推断):

```
javap -c <原版>  ... lambda$loadBlockModels$2 ...  invokestatic com/mojang/datafixers/util/Pair.of   (1 处)
javap -c <补丁>  ... lambda$loadBlockModels$2 ...  Pair.of 出现次数 0
```

于是 `registerOfficialNameFixes()` 里登记 `RestoreVanillaMethodsFix(true, "lambda$loadBlockModels$2")`,
用原版方法体盖掉 OptiFine 那份 —— 这个 fixer 只按名字+描述符匹配,不含任何 intermediary 字符串,
换官方名直接用。修完 `PROBLEMS: 0`。

### FXAA 那条路也是对的(顺带核过)

26.1.2 的 OptiFine 只带新式 `assets/minecraft/post_effect/fxaa_of_*.json`,老式
`assets/minecraft/shaders/post/fxaa_of_*.json`(它自己按老位置去找的那个)没有:

- `OptifineJarFixer` **正确地没动**:那份新式 json 用的是 `"vertex_shader"`/`"fragment_shader"` 键、
  blit pass 的顶点级是 `minecraft:core/screenquad`,形状本来就是这个版本能读的(它修的是 1.21.6/1.21.7/1.21.9 那几种坏形状);
- 当时还有一支"补写老式链、把新式 effect 拿掉"的修复按设计生效;它后来被判定为**反的**并整个去掉了,
  这个类也不在了(见下文「抗锯齿的 post chain 被我们弄坏了」):现在这条线的 `OptifineSetup` 原样保留
  OptiFine 自带的 `post_effect/`,不补写、也不删除。

### harness 口径 bug(已修)

`VerifyPatched --verify-jar` 把 26.1.2 OptiFine 里两个 **NeoForge-only** 类记成了 FAILED
(`optifine.OptiFineClassProcessor` 实现 `net.neoforged.neoforgespi.*`、`optifine.VirtualJarContents` 实现
`net.neoforged.fml.jarcontents.*`)。两个原因:

1. `externalOnly` 只认 `net/minecraftforge/` 与 `cpw/mods/`,不认 `net/neoforged/`(NeoForge 是 Forge 的后续,
   26.x 的 OptiFine 构建按它写 Forge 集成);
2. 更要紧的是**计数与打印口径不一致**:打印 `define:` 时传了失败原因文本,计数时却只传类名 + `null`,
   而类名本身完全看不出 NeoForge(`optifine.OptiFineClassProcessor` 看着就是个普通 OptiFine 类)。

两处都修了,现在 `FAILED 0 / not applicable 2`。—— 这类"看着像缺陷其实不是"的口径问题必须修掉,
否则下一轮会有人去追一个不存在的问题。

## 剩下的事:必须真机(游戏内)测试

离线能查的已经查完了。以下几条**静态查不出来**,需要在 26.1.2 + Fabric Loader 0.19.5 + OptiFine HD_U_K1_pre2
的真实启动里看:

1. **两个 mixin 能不能套上**。`MixinTitleScreen` 用的是 `@Inject(method = "init")`(没写描述符)
   和 `extractRenderState`;`CrashReportMixin` 用 `getDetails(Ljava/lang/StringBuilder;)V`。
   Mixin 解析失败会**整个类失败**——离线校验看不到。
2. **版本号角标画不画得出来**。26.1 把"往 draw context 里画"改成了"抽取渲染状态 + 独立渲染器",
   我们把角标加在 `extractRenderState` 里。这是对新 API 的忠实读法,**但没在屏幕上见过**。
3. **OptiFine 真的跑起来**——shaderpack 能加载、抗锯齿、区块渲染、多人。
   即 1.21.x 那条"单机 + 光影 + 抗锯齿 + 多人全部正常"的验收,在 26.x 上重跑一遍。
4. **崩溃报告里那节 `OptiFabric` 分类**是否出现(`CrashReportMixin` 的效果)。

在此之前不要发布 26.x 的 jar。1.21.x 不受影响,它的八个版本照旧可用。

## 26.x 已经能跑起来(实机,本机启动)

```
Prepared 566 patched classes (0 skipped, 0 failed)
mixin 变换失败: 0     Minecraft has crashed: 0     管线失败: 0
[OptiFine] Disable Forge light pipeline   <- OptiFine 真的加载了
标题界面(panorama + ResourceManager)已到达
```

### 关键工具:在自己机器上复现 + 看 Mixin 的真实报错

`latest.log` **看不到真因**:stdout 没写进日志,而崩溃报告也写不出来 —— 写报告会跑 OptiFine 的 `Reflector`,
正好去 load 那个刚失败的类,于是 `Caused by` 链条被 `... 3 more` 吃掉。

`test-downloads/launch-26.ps1` 解决这件事:从版本 json 重建启动命令(7 个 Fabric 库没有 `downloads` 块,
按坐标解析)加 `-Dmixin.debug.verbose=true` 直接起游戏,输出落到 `test-downloads/launch-26.log`。
**这是这一轮最重要的能力**:排查不再需要用户跑一次。

### 修掉的四类冲突

`registerOfficialNameFixes()` 在那一轮是 6 条注册,对应实测出来的冲突(下表;这条表后来还在长 ——
第 5 节又加了 FRAPI 的桥,`BlockFeatureRenderer` 那两条则走 `registerExtraClass`):

| 类 | 修法 | 1.21.x 对应条目 |
|---|---|---|
| `ModelManager` | `RestoreVanillaMethodsFix(true, "lambda$loadBlockModels$2")` | `class_1092 / method_65750` |
| `ClientChunkCache` | `ObjectCreationPointFix(".../LevelChunk", "net/optifine/ChunkOF", "replaceWithPacketData")` | `class_631 / method_16020` |
| `ScreenEffectRenderer` | `RestoreVanillaMethodsFix(true, "getViewBlockingState")` | `class_4603 / method_24225` |
| `LevelRenderer` | restore `extractBlockOutline` + drop 掉 OptiFine 的多余重载 | `class_761` |
| `CuboidItemModelWrapper` | restore `update` + drop 掉 9 参重载 | `class_10430 / method_65584` |
| `SectionCompiler` | restore `compile` + **rename** OptiFine 重载 + 重定向调用者 | `class_6850` 同族 |

### 这一类冲突的根因(值得记住)

OptiFine 重编译时会把**原版方法削成薄壳**,把真正的实现搬进**自己加的一个重载**:
`extractBlockOutline(Camera, LevelRenderState)` 只转发给 `extractBlockOutline(..., boolean)`,
`update(7 参)` 只转发给 `update(9 参)`,`compile(4 参)` 只转发给 `compile(..., ChunkCacheOF, III)`。

于是:原版方法体连同 Fabric API 注入点需要的调用一起没了。而 Fabric API 的写法是
`method = "extractBlockOutline"` —— **不带描述符**。恢复原版方法体之后类里就有两个同名方法,
MixinExtras 建局部变量上下文时**找不到方法**,报:

```
LVTGeneratorError: Could not locate method metadata for update generating LVT in .../CuboidItemModelWrapper
```

`Scanned 0 target(s)` 是同一件事的另一种表现。**所以 restore 必须配一个"消歧"**,而消歧有两种:

- **drop**(删掉 OptiFine 的多余重载):只有当**没有任何类**还在调它时才安全;
- **rename**(改名 + 把调用者重定向过去):当还有调用者时必须走这条。

`DropVanillaAbsentOverloadsFix` 就是干这个的,规则是**按可见性定可靠性**:`private` 方法只有本类能调,
所以类内扫描是完备的;非 `private` 的方法可能被**另一个单独变换的类**调用,所以默认拒绝,
要显式传 `allowNonPrivate = true` —— 而且只在核实过"这个名字+描述符在整个游戏 jar 里都不出现"之后才传。

**这条规则不是理论**:`SectionCompiler.compile(SectionPos, ChunkCacheOF, ...)` 是 public 且被
`SectionRenderDispatcher$RenderSection$RebuildTask.doTask` 调用,当时"类内没人调"就 drop 了,
**离线扫描器逮住了它**:

```
[patched caller] SectionRenderDispatcher$RenderSection$RebuildTask.doTask -> SectionCompiler.compile(...)
```

这是世界加载后第一次区块重建就会踩的 `NoSuchMethodError`。正确做法是 rename + `CallSiteRedirectFix` 重定向,
现在两者都在,`unresolvable member references: 0`。

### 顺带修掉的一个真 bug:`RemappingUtils` 的前缀

`getClassName` 无条件加 `net.minecraft.`,于是 `CallSiteRedirectFix` 传完整官方名时抛:

```
IllegalArgumentException: Class names must be provided in dot format:
net.minecraft.net/minecraft/client/renderer/chunk/SectionCompiler
```

整个 fixer 表在静态初始化阶段就炸了(`ExceptionInInitializerError`),游戏"继续但不带 OptiFine" ——
**表面看 0 崩溃、0 mixin 失败,其实是没加载**。这类假成功是最危险的,判断标志是日志里
`[OptiFabric] Failed to set up OptiFine, the game will continue without it` 和没有 `[OptiFine]` 行。

修法按 PORT_26.x.md 原本的建议:前缀**按名字形态判断**(短 id 加前缀,已经是全路径的不加);
但描述符里的类名要另走一条路 —— `CLASS_FINDER` 捕获的是 `Lnet/minecraft/` **之后**的部分,
在未混淆版本里那是 `core/SectionPos` 这样的片段,必须无条件补回前缀,否则会拼出 `Lcore/SectionPos;`。
1.21.x 的短 id 不含 `/`,两条路径的结果都与改动前逐字节一致(已用离线校验确认)。

### 26.1.2 最终基线

| 检查 | 1.21.11 | **26.1.2** |
|---|---|---|
| Prepare | 570 (0 skipped, 0 failed) | **566 (0 skipped, 0 failed)** |
| JVM verify | 570 OK / 0 FAILED | **566 OK / 0 FAILED** |
| ASM verifier | 0 | **0** |
| AtTargetScan PROBLEMS | 4(已知基线) | **0** |
| RefmapScan MISSING | 0 | **0** |
| RuntimeContractScan | 0 / 0 / 0 | **0 / 0 / 0** |
| LambdaScan DANGLING | 0 | **0** |

## 还需要用户实际用一遍的部分

离线全绿 + 启动成功之后,剩下的是**玩法层面**的确认(我这边只能到"起来了"):

1. **进世界**:区块重建走的是 `SectionCompiler.optifine$compile` 那条被重定向的路,标题界面碰不到它;
2. **光影**:shaderpack 能加载(抗锯齿走 OptiFine 自带的那条 `post_effect/` 链 —— 当时这里写的是"走补写的老式链",
   那支补写后来被去掉了);
3. **物品模型 / 生物 / 方块渲染**:`CuboidItemModelWrapper.update` 与 `LevelRenderer.extractBlockOutline`
   都用原版方法体盖掉了 OptiFine 的实现,OptiFine 自己那条渲染路径是否还完整需要看画面;
4. **多人**;5. 崩溃报告里 `OptiFabric` 那节。

## 进世界之后暴露的问题(已修)

标题界面碰不到渲染管线,所以真机进世界才是这一轮的试金石。用 `launch-26.ps1 -World <世界名>`
(`--quickPlaySingleplayer`)直接进世界,逐个修掉:

### 1. Fabric 渲染器占位注册不上(第一次进世界就崩)

```
UnsupportedOperationException: Attempted to retrieve active rendering plug-in before one was registered.
  at net.fabricmc.fabric.impl.client.renderer.RendererManager.getRenderer
  at net.fabricmc.fabric.api.client.renderer.v1.Renderer.get
  at ...BlockFeatureRenderer.handler$znj000$fabric-renderer-api-v1$beforeInitBlockRenderer
```

`RendererApiFallback` 查的是 `net.fabricmc.fabric.api.renderer.v1.Renderer`,而 **26.1 把接口和它的注册表
一起挪进了 client 包**(`api.client.renderer.v1.Renderer` / `impl.client.renderer.RendererManager`)。
查不到就 `ClassNotFoundException`,而那条路径原本是"没有 Fabric API"的正常分支 —— 于是**静默返回**,
占位从来没注册过。现在按新→旧顺序尝试两个位置。1.21.x 走旧名字,行为不变。

### 2. 占位自己抛异常(第二个崩点)

注册成功之后,第一个画方块的帧就崩在**我们自己的占位**上:

```
UnsupportedOperationException: ...（OptifineRendererPlaceholder 那段话）
  at ...OptifineRendererPlaceholder.quadEmitter
  at ...BlockFeatureRenderer.renderBreakingBlockModelSubmits
  at ...BlockFeatureRenderer.renderTranslucent
  at ...GameRenderer.renderItemInHand
```

`BlockFeatureRenderer` **不是 OptiFine 打的补丁类**,所以那些调用是 **Fabric API 自己的代码**被注入进原版方法后
在普通绘制路径上跑的 —— 1.21.x 时代只有 F3 那条调试行会碰它,"抛异常"才是诚实的做法;26.x 不是。

先按 1.21.x 的老办法把 `renderMovingBlockSubmits` / `renderBlockModelSubmits` 用 `StubInjectionTargetFix`
改成死代码,但**这条路走不通**:Fabric API 的调用是内联在多个方法体里的,逐个堵是打地鼠。

所以改成让占位**返回形状正确的惰性对象**:`RendererApiStubGenerator` 现在会递归生成返回类型对应的接口
占位(实测 7 个类),fluent 接口(抽象方法返回自身)直接把 `this` 还回去,其余返回默认值。
依然是"只读 class 文件、绝不解析参数类型"那套(见该文件头部:曾经因为 `getMethods()` 提前加载
游戏类而崩在 `getBlockStateBaseCacheClass`)。

代价是明确的:**Fabric API 想画的 quad 哪儿也不去,世界由 OptiFine 自己画** —— 这正是
`contains_renderer: true` 声明的东西。

### 3. Indigo 在 26.x 上根本不是地形渲染器(所以那个键是多余的)

上面那句"Fabric API 想画的 quad 哪儿也不去"是当时诚实的描述,但它把 **1.21.x 的取舍带到了这一线**。
两条线上的 indigo 不是同一个东西:

| | 1.21.11(Fabric API 0.141.6) | 26.1.2(Fabric API 0.155.3) |
|---|---|---|
| indigo | **5.0.3**,11 条 mixin(`SectionCompilerMixin`、`ModelBlockRendererMixin`、`RenderSectionRegionMixin`、`BlockRenderDispatcherMixin`、`SubmitNode*` + 物品两条) | **8.1.5**,只剩 3 条:`BlockModelLighterAccessor`、`ItemFeatureRendererAccessor`、`ItemFeatureRendererMixin` |
| 它还是地形渲染器吗 | 是 | **不是** |

26.1 把地形与提交节点的整合搬进了 `fabric-renderer-api-v1` 自己(`SectionCompilerMixin`、
`BlockFeatureRendererMixin`、`VanillaBlockModelPartEncoder`、`QuadConsumers`、`FabricSubmitNodeCollection`…),
而**这些 mixin 不受 `contains_renderer` 影响,本来就一直在生效**。于是这一线的实际情况是:`Renderer.get()`
一直有人在问(Fabric API 自己的钩子),而键一声明,**唯一能回答它的渲染器就被关掉了** —— 拿到的是我们的惰性占位,
mod 生成的网格**静默消失**(不报错、不显示),F3 那行 `Renderer: OptifineRendererPlaceholder` 就是它。

**改法**:26.x 的 `fabric.mod.json` 不再声明该键(两条线的 metadata 因此在构建期分叉:`custom` 块由
`expand` 注入 —— 26.x 这份在**根** `build.gradle` 的 `customMetadata` 里,1.21.x 那份在它自己分支的
`build.gradle` 里);`RendererApiFallback` 把这个键**读回来**,
只有它被声明时才注册占位器,否则让 Indigo 自己注册 `IndigoRenderer.INSTANCE`(26.x 的 `Renderer` 一共只有
3 个抽象方法,Indigo 自己的实现就是完整答案)。1.21.x 的 jar 照旧声明,那一线的行为一字未变。

**先量后改**:indigo 那 3 条 mixin 的目标类 OptiFine **全都补丁了**(OptiFine 26.1.2 的 jar 里
`patch/srg/net/minecraft/client/renderer/feature/ItemFeatureRenderer.class.xdelta` 与
`.../client/renderer/block/BlockModelLighter.class.xdelta` 都在),所以先在补丁产物上逐个核对成员:
`ItemFeatureRenderer.renderSolid` / `renderTranslucent` 仍在(描述符与 indigo 的 `@Inject` 一致),
`getFoilBuffer` / `computeFoilDecalPose` 仍在(`@Invoker` 的目标,私有无妨 —— Mixin 会放宽),
`BlockModelLighter.CACHE` 仍是 `ThreadLocal<BlockModelLighter$Cache>`(`@Accessor` 的目标)。
(离线 `AtTargetScan` 在 26.x 上本来就是 `PROBLEMS 0`:那句 `[indigo: disabled by ...]` 只是标注文案,
扫描本身一直包含 indigo。)

**真机结果**(`launch-26.ps1 -World OptiTest`,世界里有光影):

```
[OptiFabric] Indigo is present and nothing declared fabric-renderer-api-v1:contains_renderer,
             so it registers Fabric's rendering plug-in itself - not registering a placeholder
[Render thread/INFO]: [Indigo] Registering Indigo renderer!
[Render thread/INFO]: Mixing ItemFeatureRendererAccessor … into net.minecraft.client.renderer.feature.ItemFeatureRenderer
[Render thread/INFO]: Mixing ItemFeatureRendererMixin … into net.minecraft.client.renderer.feature.ItemFeatureRenderer
[Render thread/INFO]: Mixing BlockModelLighterAccessor … into net.minecraft.client.renderer.block.BlockModelLighter
[Render thread/INFO]: Renaming @Accessor method fabric_getCACHE()Ljava/lang/ThreadLocal; …
```

进世界、区块与实体渲染、光影全部照常;mixin 变换失败 0、异常 0(上面第 2 节那个"占位自己抛异常"的崩点
从此不存在)。**`[Indigo] Different rendering plugin detected` 这行不该再出现** —— 它才是"让位生效"的标志。

**仍然有意保持惰性的两处**:`BlockFeatureRenderer.renderMovingBlockSubmits` / `renderBlockModelSubmits` 照旧
改名(`optifabric$movingBlocks` / `optifabric$blockModels`)并把调用者一起改过去,即这两条 Fabric 钩子仍然
收不到调用、由原版方法体绘制(见 `OptifineFixer.registerOfficialNameFixes`)。渲染器现在是真的了,理论上
可以把它们放回去、让那些提交走 Indigo —— 但那是与**已实测的绘制路径**不同的另一条路,要单独测过再动。

### 4. 抗锯齿的 post chain 被我们弄坏了(第三次进世界的日志)

```
ShaderManager$CompilationException: Could not find post chain with id: minecraft:fxaa_of_2x
  at ShaderManager.getPostChain -> GameRenderer.render
```

当时那支 post-chain 修复(补写老式文件、删掉新式 `post_effect/*.json`)的整个前提在 26.x 上是**反的**:
它为 1.21.x 写(那些版本从 `assets/minecraft/shaders/post/` 读链),所以它**补写老式文件、
并把新式的 `post_effect/*.json` 删掉**。而 26.1.2 读的正是 `post_effect/` —— 删掉它才是链加载失败的原因,
补写的老式文件根本没人读。结论比"给这条线开个分支"更彻底:那支修复后来从管线里整个去掉了,
**两条线都**原样保留 OptiFine 自带的 `post_effect/`(在混淆线上删掉它同样是 bug),`OptifinePostChainFixer`
这个类和那条删文件的路径都不在了,`OptifineSetup` 现在只打印
`[OptiFabric] Leaving OptiFine's post_effect/ files alone on <版本>: this release resolves the anti-aliasing chain there`。

### 5. 实时生成的几何:把 Fabric 的 FRAPI 钩子搬进 OptiFine 的循环(本轮)

第 3 节让 Indigo 注册了真渲染器,但**渲染器存在 ≠ 几何会被画**:Fabric 的地形 FRAPI 入口是
`fabric-renderer-api-v1` 的 `SectionCompilerMixin`,它对 `compile` 下两个注入 ——

```
@Inject  method="compile"  at=INVOKE Lnet/minecraft/core/BlockPos;betweenClosed(...)   → 建立 altBlockRenderer / altQuadOutput
@Redirect method="compile" at=INVOKE ModelBlockRenderer.tesselateBlock(...)            → 把模型交给 AltModelBlockRenderer
```

而 OptiFine 的 `optifabric$compile` 里 **`betweenClosed` 出现 0 次**(整个循环被它换成了自己的实现),所以那两个注入
只落在我们补回的、**没有任何调用者**的原版方法里:mixin 注入成功、不报错、永不执行。需要按方块位置看邻居来生成几何的模型
(LBG 的"更好的草"就是),`emitQuads` 一次都没被问过,几何**静默消失**。

**第一版(错在哪)**:照抄 Fabric 的做法,把 quad 直接写进区块层缓冲 —— 用 `SectionCompiler.getOrBeginLayer(map, pack, layer)`
拿 BufferBuilder 然后 `quad.buffer(...)`。真机上表现为**一切方块透明**,而且症状与光影无关(关掉光影照旧)。原因在链路上:

```
[OptiFabric] … failed on …LBGLayerBakedModel: layer CUTOUT has no buffer in the section's empty started-layers map
```

**那张 map 是空的** —— OptiFine 不用 `startedLayers` 存放它的层级缓冲,它把缓冲留在自己的 `BlockQuadOutput` lambda
(`RenderEnv.setCompileParams`)里。于是 `getOrBeginLayer` 在同一个 `ByteBufferBuilder` 上**又造了一个 BufferBuilder**,
两个写入者互相覆盖顶点 → 整层数据成垃圾 → 方块全透明。

**第二版(现在的做法)**:几何由 Fabric 产出,**顶点交给 OptiFine 写**。

1. `AltModelBlockRenderer.tesselateBlock(emitter, 0,0,0, level, pos, state, model, seed)` —— 偏移传 0,让 quad 保持
   方块局部坐标(这正是 `BakedQuad` 的坐标系),AO / 染色 / 光照由 Indigo 的这套实现算好;
2. 每个 quad:`QuadView.toBakedQuad(sprite)`(Fabric 自己的默认方法)转成原版 `BakedQuad`,精灵从**方块图集**里查;
3. `QuadInstance` 填 `color(i)` / `lightmap(i)` / `NO_OVERLAY`;
4. 交给**OptiFine 传进来的那个 `BlockQuadOutput`**:顶点格式、层级缓冲、光照、光影属性全归 OptiFine 自己
   —— 这里一次都没有碰过顶点缓冲。

踩到的三个坑(都已修,记下来省下一次):

- **图集 id 变了**:`AtlasManager.getAtlasOrThrow(TextureAtlas.LOCATION_BLOCKS)` 直接抛
  `IllegalArgumentException: Invalid atlas id: minecraft:textures/atlas/blocks.png` —— 26.x 的图集键不是这个。
  改成用 `AtlasManager.forEach` 按图集**自己报告的 `location()`** 找,并且每 256 个 quad 复查一次(资源重载会换掉图集对象);
- **调用的描述符**:OptiFine 那个 `ModelBlockRenderer.tesselateBlock` 是**静态**方法、**渲染器本身是它的第一个参数**。
  我用"匹配用的描述符"去构造替换调用,于是渲染器那个值留在了栈上 → 管线给改动过的类重算栈帧时在 ASM 里
  `ArrayIndexOutOfBoundsException: Frame.merge`,整个 `SectionCompiler` 被丢弃(`Prepared 566 (0 skipped, 1 failed)`)——
  比没有功能严重得多。正确做法是匹配用 9 参、替换用 10 参+额外状态;
- **只接管该接管的模型**:Fabric 的钩子对**每个**方块都替换 tessellate 调用,但在 OptiFine 下这不能照搬 ——
  OptiFine 的 `ModelBlockRenderer` 会写它光影管线要用的额外顶点属性(它 `setMidBlock` 的那套),把所有方块都交给
  Fabric 就会"画面变了但不对"(实测:发黑 / 光照怪)。所以只路由**`emitQuads` 声明在游戏之外**的模型(模组模型),
  原版模型一律留在 OptiFine 的路由上。

**真机结果**(光影开启,用户确认):**LBG 的更好的草正常、连接纹理正确**;日志顺序为

```
[OptiFabric] …LBGBakedModel emits quads of its own, so those blocks are tesselated through Fabric's renderer …
[OptiFabric] OptiFine's chunk build reaches Fabric's block renderer through the block bridge … the compile loop was carrying 0 started layer buffer(s)
[OptiFabric] Fabric's first block quad was handed to OptiFine's own quad output, so its vertex format, layers and lighting stay OptiFine's
```

没有任何 `Falling back`,也没有崩点。离线校验同日复跑:`Prepared 567 (0 skipped, 0 failed)`、`verified OK 567`、
ASM 0、OptiFine 879/0、五个扫描器全 0。

**仍然有意保持惰性的两处**:`BlockFeatureRenderer.renderMovingBlockSubmits` / `renderBlockModelSubmits` 照旧改名成死代码
(移动方块与"方块模型提交"仍由原版/OptiFine 路径绘制)。这条桥只解决**地形**(区块构建)这一路。

### 6. 26.x 用独立 mod id 绕开"被声明的"不兼容

`fabric.mod.json` 里 `"breaks": {"optifabric": "*"}`(LambdaBetterGrass 就有)是**加载器层面**的硬拦,发生在任何代码
运行之前,而且它匹配的是 **mod id**、不是显示名 —— 于是有两条路:让上游去掉它,或者这一线不做 `optifabric`。

选了后者:26.x 用 **`optifabric_reforged` / "OptiFabric Reforged"**(根 `gradle.properties` 的
`archives_base_name=OptiFabric-Reforged`、根 `build.gradle` 里注入 metadata 的
`optifabric_id`/`optifabric_name`,产物名 `OptiFabric-Reforged-2.0.0+mc26.1.2.jar`);1.21.x 仍是 `optifabric`
(那条分支上),已发布的 1.1.0 与 `dist/` 里那十个 jar 一个字节都不动。

效果与代价:

- 不止 LBG —— **所有**声明 `breaks: optifabric` 的模组都不再拦 26.x;而 1.21.x 那条线(Indigo 仍需让位、FRAPI 几何确实
  不渲染)保留原 id,上游当年的声明在那里依然成立;
- 我们自己的逻辑不受影响:`RendererApiFallback` 判断 `contains_renderer` 是**遍历所有模组的 metadata**,与 id 无关;
- 实测:上游**未经修改**的 `lambdabettergrass-2.7.2+26.1.1.jar`(SHA-256 `CEC0CDD7CDAF1730C9DE6866764FB474D6EFD1418FB51E375EBA9CA782B1AC40`)
  与本模组一起启动成功,更好的草与连接纹理正常;不再需要改别人的 jar。

### 进世界的最终判定

```
mixin 变换失败 0 | crash 0 | 未捕获异常 0 | post chain 失败 0 | 干净退出(Stopping!)
```

### 26.1.2 基线(增加一个类:我们接管的 BlockFeatureRenderer)

| 检查 | 1.21.11 | **26.1.2** |
|---|---|---|
| Prepare | 570 (0 skipped, 0 failed) | **567 (0 skipped, 0 failed)** |
| JVM verify / ASM | 0 / 0 | **0 / 0** |
| AtTargetScan PROBLEMS | 4(已知) | **0** |
| RefmapScan MISSING | 0 | **0** |
| RuntimeContractScan | 0 / 0 / 0 | **0 / 0 / 0** |
| LambdaScan DANGLING | 0 | **0** |

## 真机验收:通过

用户在自己的 26.1.2 实例里实际用了一遍,**确认完全没问题**。这份清单就是当时的验收项:

1. 启动、OptiFine 加载、标题界面、进入世界;
2. 方块 / 物品 / 生物渲染;
3. 抗锯齿(链能加载之后,画面效果也对);
4. 光影(shaderpack 加载并渲染);
5. 多人;
6. 崩溃报告里 `OptiFabric` 那节。

至此 26.x 这一轮的移植闭环。1.21.x 未受影响:八个版本照旧可用(见 [`DEVELOPMENT.md`](DEVELOPMENT.md) 的最终成绩),
1.21.x 那个项目(现在在自己那条分支上)的离线校验在改动前后数字完全一致。

发布材料(`release/` 那一套、`docs/PUBLISHING.md` 的流程)当时**还没有**为 26.x 准备;后来补齐了:
`release/notes/mc26.1.2.md`、`release/MANUAL_RELEASE.md`(26.x 的清单)以及 `release/publish.ps1` 里的 26.1.2 那条。

## 布局换过一次,路径引用也跟着换过(历史)

当时把两个项目分出去之后,原来指向"根目录就是唯一项目"的地方都改过一轮:
`test-downloads/verify-version.ps1`(构建命令与产物路径)、`test-downloads/version-setup.ps1`(提示语)、
`test-downloads/CheckFixerIds.ps1`(源码目录 → 当时那份共享源码 `common/`)、
`test-downloads/harness-cp.txt`(mod 编译产物 → `v1.21.x/build/...`)、
`docs/PUBLISHING.md`、`docs/DEVELOPMENT.md`、`docs/RELEASE_NOTES*.md` 的构建命令。
那一批路径是"两个项目"那个布局的产物;布局后来按线分成两条分支,项目回到各自分支的**仓库根目录**,
所以针对这一线的命令与路径判断要按根目录来认,而不是按那批 `-p` 路径。

**注意(这是当前状态,与上面那段历史相反)**:根目录**有** `build.gradle` / `settings.gradle` /
`gradle.properties` —— 它就是这条分支上唯一的 Gradle 项目,所以裸敲 `.\gradlew build` 直接就能构建 26.2 的 jar;
这里既没有 `-p` 也没有 `-Pmc`。`-p` 是"两个项目"时期的用法(两条线各自的根目录现在就是自己的项目,都不再需要它),
`-Pmc=` 只有 1.21.x 那条线有(它靠这个属性在十个版本里选一个)。IntelliJ 里把仓库根目录作为**一个**
Gradle 项目导入即可。

## 26.2 移植(Minecraft 26.2 + OptiFine `preview_OptiFine_26.2_HD_U_K2_pre1`)

26.2 于 **2026-09-15** 发布,和 26.1.2 一样**未混淆**(官方名即运行名,没有 yarn,也没有真正可用的
intermediary),所以这一轮**构建侧一个字都没改**:还是 Loom 的非重映射 flavour,目标版本只由根目录
`gradle.properties` 的 `minecraft_version=26.2` 决定(Loader 0.19.5 / Java 25 / Fabric API `0.161.0+26.2`)。

要改的只有**四处**,而且和上一轮一样,每一处都能追到一条扫描器输出、一条编译器报错或一条真机日志。前三处的修法
遵守同一条纪律:**旧判据不删,新判据并排加上** —— 目标缺失时 fixer 是空操作(`registerOfficialNameFixes` 里那几条
注释写的就是这个),这才是"一份源码同时服务这条线的两个 MC 版本"的前提。第四处(OptiFine 自己那份 jar 里的光影
取消)**最后是反过来的**:判据先加了上去,真机测出它把画面改坏了,于是 **2.1.1 又把它整段删掉,那处字节码原样留给
OptiFine** —— 详见下面第 4 条。

OptiFine 26.2 的 preview 构建(BMCLAPI 镜像实测):

```
文件      preview_OptiFine_26.2_HD_U_K2_pre1.jar   (OptiFine 对 26.2 只发布了 K2 pre1 一个构建)
大小      7783636 字节
SHA-256   DB05B25F8AA5AC688A77354680EF939D4F3135350E64E7CCFE5996CFAF925927
镜像      https://bmclapi2.bangbang93.com/optifine/26.2/HD_U_K2/pre1
发布日期  2026-09-22(preview)
```

**26.2.1 与 26.3 支持不了**:这两版 Minecraft 确实存在,但 OptiFine 对它们**一个构建都没发布**,没有可移植的
对象 —— 这就是这条线停在 26.2 的原因。

> **2026-11-29 更新(只补新事实,上面的原始判断保留)**:26.3 的预览构建
> `preview_OptiFine_26.3_HD_U_K3_pre1.jar` 已经发布(页面日期 26.11.2026,构建号 20261126-220521,7,971,830 B,
> sha256 `fac0351de94993b9bc7feba8d55eae33485c9bda6cf765ec4fcf1e58489048b9`),本线自 **2.2.14** 起支持 26.3
> (见 `release/notes/mc26.3.md`)。**26.2.1 仍然没有任何 OptiFine 构建。**

### 1. `Minecraft.setScreen` 在 26.2 没了(编译期直接失败)

26.2 把 `Minecraft.setScreen(Screen)` 换成了 **`setScreenAndShow(Screen)`**。`MixinTitleScreen` 里报告错误用的
那行 `minecraft.setScreen(new ConfirmScreen(...))` 因此编译不过:

```
找不到符号: 方法 setScreen(ConfirmScreen)
```

26.1.2 上**两个名字都在**,所以改成 `setScreenAndShow` 是**两边都能编过**的那一个名字 ——
这是本版唯一一处改写的 mixin 目标,也是四处里唯一一处不需要任何运行期判断的。

### 2. `extractBlockOutline` 从 `LevelRenderer` 搬进了新类 `LevelExtractor`

26.2 把整趟"关卡渲染状态"的处理抽进了新类 `net/minecraft/client/renderer/extract/LevelExtractor`,Fabric API
跟着搬(它的处理器现在是 `LevelExtractorMixin.hasMaterialFlagProxy`,不再是 `LevelRendererMixin`)。于是 26.1.2 那条
按 `LevelRenderer` 注册的判据在 26.2 上不再命中:

```
[NO INSTRUCTION] net/minecraft/client/renderer/extract/LevelExtractor.extractBlockOutline(
    Lnet/minecraft/client/Camera;Lnet/minecraft/client/renderer/state/level/LevelRenderState;)V
  has no INVOKE of net/minecraft/client/renderer/block/dispatch/BlockStateModel.hasMaterialFlag(I)Z
```

也就是上一轮那个"注入目标消失"的老问题又发生了一次,只是换了个类名:OptiFine 又一次把原版方法体削成**转发给自己
三参重载的薄壳**,Fabric 要重定向的那次 `hasMaterialFlag` 调用不在里面了。`OptifineFixer` 现在为 `LevelExtractor`
补上同样的两件套:

```java
registerFix("net/minecraft/client/renderer/extract/LevelExtractor",
        new RestoreVanillaMethodsFix(true, "extractBlockOutline"));
registerFix("net/minecraft/client/renderer/extract/LevelExtractor",
        new DropVanillaAbsentOverloadsFix("extractBlockOutline"));
```

**两条判据并存,不是替换**:26.1.2 上根本没有 `LevelExtractor` 这个类,这条新判据在那一边是空操作;反过来
`LevelRenderer` 那条在 26.2 上是空操作。所以 26.1.2 的产物与 2.0.0 的产物在这件事上完全一致(见下面的基线)。

### 3. 区块重建任务类改名:`RebuildTask` → `CompileTask`

26.2 把 `SectionRenderDispatcher$RenderSection$RebuildTask` 改名为 **`...$CompileTask`**。OptiFine 那条
`SectionCompiler.compile(...ChunkCacheOF..., III)` → `optifabric$compile` 的改名,靠 `CallSiteRedirectFix` 把
**调用者一起改过去**,而这条 fixer 是按类名注册的:类名不跟着改,被改名的重载就只剩一个还在喊旧名字的调用者。
`RuntimeContractScan` 报的正是它:

```
[patched caller] net/minecraft/client/renderer/chunk/SectionRenderDispatcher$RenderSection$CompileTask.doTask(...)
    -> net/minecraft/client/renderer/chunk/SectionCompiler.compile(
         Lnet/minecraft/core/SectionPos;Lnet/optifine/override/ChunkCacheOF;Lcom/mojang/blaze3d/vertex/VertexSorting;
         Lnet/minecraft/client/renderer/SectionBufferBuilderPack;III)Lnet/minecraft/client/renderer/chunk/SectionCompiler$Results;
   unpatched callers 0, optifine callers 0
```

`unpatched callers 0` 的意思是:**没有任何一条调用点被改过来** —— 真机上的后果是第一次区块重建(也就是开存档后的
第一帧)直接 `NoSuchMethodError`。修法同上:同一条 `CallSiteRedirectFix` 也注册在 `CompileTask` 上,与
`RebuildTask` 那条并存;26.1.2 上不存在 `CompileTask`,那条新判据在那里不做事,`RebuildTask` 那条照旧生效。

### 4. OptiFine 26.2 preview 自己把光影开关拧死了 —— **故意不动它**(2.1.1)

这一条不在游戏侧,在 **OptiFine 26.2 自己那份构建**里:它的 `Shaders.loadShaderPack` 把 `true` 存进"cancelled"
标志位之后,就跳过了 `getShaderPack()`,于是**任何光影包都加载不了**,连 OptiFine 自带的那份也不行
(`shaderPack=(internal)` 同样)。

这与 1.21.6 / 1.21.7 那次同源,差别在**指令形状**:26.2 会在赋值与判断**之间**读一次 `shaderPack` 设置项,于是
老判据要求的 `ICONST_1, ISTORE, ILOAD, IFNE` 四步紧邻不再成立:

```
26.2:   iconst_1; istore_2;                                 <- cancelled = true
        getstatic shadersConfig; getProperty("shaderPack", "(debug)"); astore_3;
        iload_2; ifne -> 跳过 getShaderPack()                <- 判断
```

**2.1.0 的做法(2.1.1 已删掉)**:`OptifineJarFixer.enableShaderPackLoad` 另外锚定那次被守护的
`getShaderPack(String)` 调用 —— 从它往前找守护它的 `IFNE`、再往前找被判断的那个局部变量,然后回溯到最近一次对它的
`ISTORE`,前面是 `ICONST_1` 就把这一对删掉;回溯时遇到别的写入就停手。两种形状都覆盖,判据**确实命中了**:26.2 上
因此打出了 `Loaded shaderpack`。

**但真机测量证明这一步是错的,而且比它要修的缺陷更糟**(同一实例布局、同一份 `optionsshaders.txt`、同一个光影包):

| 运行 | 日志 | 画面 |
|---|---|---|
| 留着 OptiFine 的取消(= 2.1.1) | `[Shaders] No shaderpack loaded.` | **世界正常渲染** |
| 强行打开(= 2.1.0,判据命中) | `[Shaders] Loaded shaderpack: ComplementaryReimagined_r5.9.1.zip` | **只有粒子,方块透明** |

选了光影包(`ComplementaryReimagined_r5.9.1.zip`)之后,世界**只画粒子、方块是透视的**,同时编译了
**27 个 shader program**,而**任何日志里都没有报错** —— 不是崩溃,是安静的画错;同一个实例把 `shaderPack=OFF`
(或把 OptiFine 的取消留着不动)就画得正常。

**所以 2.1.1 把这条扩展判据整段删除**:26.2 那种形状**原样保留 OptiFine 写的样子**,这次测量的结论写在
`OptifineJarFixer` 的类注释与那段行内注释里。**26.2 上光影用不了,这是这一版明确记下的限制** —— OptiFine 的光影
设置里仍然可以选包,但选了不会有任何效果、也不会报错(这一版构建的光影管线还没做完,那句"取消加载"正是让它不插手
画面的开关)。

1.21.6 / 1.21.7 那种形状(四步紧邻)的修复**不变** —— 那是另一种字节码形状,照旧把加载补回来;它们的缺陷与 26.2
无关。

26.1.2 那份构建**没有这个缺陷**(不加任何修复就打出 `Loaded shaderpack`),所以这一条在那一版上是空操作,也没有
改变 26.1.2 的产物 —— 那一版重跑的离线数字与 2.0.0 的基线**逐个相同**(见下)。

#### 为什么"强行打开"画不出世界:根因取证(2026-09-26)

2.1.0 那次测量只说明了"强开之后画面是错的",没说明错在哪。补上这一段的方法**不需要开游戏**:OptiFabric 自己会把
**打过补丁的游戏类**缓存成 `<实例>\.optifine\<OptiFine 版本>\Optifine.classes.gz`,把两个版本各自的这一份解出来,
再按类、按方法统计对 `net/optifine/shaders/` 的引用(`test-downloads/scan-patched-hooks.ps1` 做类级计数,
`compare-patched-hooks.ps1` 把类 dump 出来跑 `javap -p -c` 定位到方法级),两边的差就是"哪一处集成没了"。

**加载侧完全正常,而且两边一模一样**(26.2 强开那次 与 26.1.2 正常那次逐行对照):

| 项 | 26.1.2 | 26.2(强开) |
|---|---|---|
| `Program loaded` | 27 个 | **27 个,同名同集合** |
| `gbuffers_terrain` / `shadow` / `composite*` / `final` | 全部编译 | **全部编译** |
| `Framebuffer created` | `dfb` + `sfb` | **`dfb` + `sfb`** |

也就是说问题**不在"装",在"画"**。方法级的钩子对比(数字是该类里对 `net/optifine/shaders/` 的引用处数):

| 类 | 26.1.2 | 26.2 | 说明 |
|---|---|---|---|
| `blaze3d/opengl/GlCommandEncoder` | 25 | **25** | 逐绘制 program 绑定、`Shaders.setChunkSectionInfo`、`activeProgramID`、`setDynamicTransforms` 都在 |
| `renderer/chunk/ChunkSectionsToRender` | 3 | **3** | `ShadersRender.preRenderChunkLayer` / `postRenderChunkLayer` 都在 |
| `renderer/LevelRenderer` | 42 | **33** | 地形那段的 `ShadersRender.beginTerrainSolid` / `endTerrain` 仍在;少掉的几处落在被 26.2 改写的提取路径上 |
| `renderer/extract/LevelExtractor` | 无此类 | **18** | 26.2 新类,OptiFine 已经适配它 |
| `renderer/rendertype/RenderType` | 8 | **0** | 26.1.2 在 `draw(MeshData)` 里做逐绘制的 `pushProgram`/`popProgram` + `ShadersRender.preRender`/`postRender`;**26.2 那个类里连 `draw(MeshData)` 都没有了**(绘制入口换了架构) |
| `renderer/feature/ModelFeatureRenderer` | 30 | **0** | 实体/模型那一条:`Shaders.nextEntity` / `nextBlockEntity` / `setEntityColor`、`RenderState.*`、`EmissiveTextures.*` 全没了 |
| `renderer/feature/CustomFeatureRenderer` | 6 | **0** | 同上(自定义几何那一类) |

这些缺席的钩子**不是我们没打上去**:补丁内容来自 OptiFine 那份构建自带的 `patch/srg/<class>.class.xdelta`,
我们只负责把 xdelta 打到原版类上(26.2 的流水线自报 `Prepared 562 patched classes (0 skipped, 0 failed)`）。
两边补丁体量一比就清楚(补丁里声明的 md5 与原版类对不上是**常态**:能正常用光影的 26.1.2 同样对不上,不能当判据):

| 类 | OptiFine 26.1.2 的补丁 | OptiFine 26.2 的补丁 |
|---|---|---|
| `renderer/feature/ModelFeatureRenderer` | 9,037 B | **409 B** |
| `renderer/feature/CustomFeatureRenderer` | 2,054 B | **264 B** |
| `renderer/rendertype/RenderType` | 8,590 B | **5,348 B** |
| `renderer/extract/LevelExtractor` | 无此类 | **21,599 B** |
| `blaze3d/systems/CommandEncoder` | 无此类 | **8,795 B** |

它对**新架构的类补得很大**(说明这份构建确实在往 26.2 上适配),但**实体/模型那两条整合还是空壳** —— 这与它自己
把光影加载取消掉,是同一件事的两面。

把"OptiFine 打了补丁、但补丁里**一个着色器调用都没有**"的类单独挑出来,缺失的形状就很具体了
(`test-downloads/shader-gap-table.ps1` 一键复现:它同时读两边的补丁清单与两边的补丁缓存):

| 类 | 26.1.2 补丁 | 26.2 补丁 | 26.2 补丁里有着色器钩子 |
|---|---|---|---|
| `renderer/rendertype/PreparedRenderType`(26.2 新的逐绘制入口) | 无此类 | **完全没打补丁** | — |
| `renderer/StagedVertexBuffer`(26.2 新的区块网格上传) | 无此类 | 6,575 B | **没有** |
| `client/RotatingSectionStorage`(26.2 新的区块存储) | 无此类 | 7,685 B | **没有** |
| `renderer/feature/RenderTypeFeatureRenderer` | 无此类 | 2,291 B | **没有** |
| `blaze3d/opengl/GlRenderPass` | 无此类 | 4,965 B | **没有** |
| `blaze3d/systems/CommandEncoder` | 无此类 | 8,795 B | **没有** |
| `renderer/rendertype/RenderType` | 8,590 B(有钩子) | 5,348 B | **没有** |
| `renderer/feature/ModelFeatureRenderer` | 9,037 B(有钩子) | 409 B | **没有** |
| `renderer/feature/CustomFeatureRenderer` | 2,054 B(有钩子) | 264 B | **没有** |
| `blaze3d/opengl/GlCommandEncoder` | 22,692 B(有钩子) | 26,807 B | **有(25 处)** |
| `renderer/chunk/ChunkSectionsToRender` | 3,538 B(有钩子) | 3,532 B | **有(3 处)** |
| `renderer/chunk/SectionCompiler` | 8,931 B(有钩子) | 8,720 B | **有** |
| `renderer/extract/LevelExtractor` | 无此类 | 21,599 B | **有(18 处)** |

**这张表的一个坑,已经核过并纠正**:表里"**没有**"是指"补丁里没有对 `net/optifine/shaders/` 的调用",**不等于**那处补丁是空的 ——
`StagedVertexBuffer` 的 6,575 B 补丁就把 `finishLastVertexBuilder()` 从 private 改成 public,并**新增了
`saveRenderState()` / `restoreRenderState()`**;但读它们的方法体就知道那是给 OptiFine 自己那套**VBO 区域 / 分阶段构建**
用的簿记(把 `lastBuildingDraw` 与 `lastVertexBuilder` 压栈、出栈),`StagedVertexBuffer$ExecuteInfo` 这个 record 也
**没有**被加任何字段。`RotatingSectionStorage` 的 7,685 B 补丁同理:它调用的是 `net/optifine/render/VboRegion`
(`updateVboRegion` / `deleteVboRegions`),属于 VBO 区域功能。所以这两处是"**OptiFine 在为它的其它功能做适配**",不是
"光影管线接上了"。

另一条容易误判的也一并核过:**光影的扩展顶点格式在 26.2 上照样会装** —— `DefaultVertexFormat.updateVertexFormats()`
在两个版本里都是 `Config.isShaders()` 为真时调 `SVertexFormat.makeExtendedFormatBlock/Entity`。所以问题不是"格式没建",
而是"用这份格式的那些绘制,在新的路径上没有接上 OptiFine 的着色器状态"。

,这正是这一轮新查出来的东西。好消息:OptiFine 26.2 那份 jar 里的**着色器侧
API 与 26.1.2 逐字相同** —— `ShadersRender.preRender/postRender(RenderType)`、`preRenderChunkLayer/postRenderChunkLayer`、
`beginTerrainSolid/Cutout/endTerrain`、`Shaders.pushProgram`、`nextEntity`/`nextBlockEntity`/`setEntityColor`、
`Shaders.isTerrain(Program)` 全都在,签名没变,所以"把 OptiFine 自己的调用搬进新框架"这条路本身是通的(我们给
Fabric API 做的那条桥就是这个套路)。难点在**参数拿不到**:26.1.2 上这些钩子是 `RenderType.draw` 的实例方法,
`this` 就是要的那个 `RenderType`;而 26.2 的逐绘制入口 `PreparedRenderType.drawFromBuffer(...)` 是个 record,
只带 `RenderPipeline`/`OutputTarget`/`GpuBufferSlice`/`ScissorState`/`List<Texture>`,**没有 `RenderType`**;偏巧
`ShadersRender.preRender/postRender` 的分发依据就是 `RenderType.getName()`(`eyes` / `crumbling` / `beacon_beam`)、
`isGlint()` 以及与 `RenderTypes.LINES` / `LINES_TRANSLUCENT` / `waterMask()` 的**身份比较**。也就是说桥接方要么自己
维护 RenderType ↔ 绘制对象的映射,要么把那部分 OptiFine 逻辑重写一遍 —— 那是"替上游完成整合",不是搬一行调用。
缺掉的那些钩子本身也偏**实体/特效**(蜘蛛眼、方块破坏、附魔光效、线框、水幕、信标光柱、实体/方块实体取色),
并不是"地形那一根"。

**最锋利的一条静态结论:完整集合差**(`test-downloads/shader-api-diff.ps1` 一键复现 —— 它把两个缓存里所有"带着色器
调用"的类逐个反汇编、抽出精确调用目标再求差)。26.1.2 有 **150** 个不同的着色器 API 调用目标(来自 48 个类),26.2 有
**137** 个(45 个类),而且**26.2 没有任何新增目标,它是 26.1.2 的真子集**,恰好少这 13 个:

| 26.2 上消失的调用 | 26.1.2 上由谁调用 |
|---|---|
| `ShadersRender.preRender` / `postRender` | `rendertype/RenderType`(逐绘制的着色器状态,随 `draw(MeshData)` 一起消失) |
| `Shaders.nextEntity` / `nextBlockEntity` | `feature/ModelFeatureRenderer`、`feature/CustomFeatureRenderer` |
| `Shaders.beginParticles` / `endParticles` | `feature/ParticleFeatureRenderer`(该类在 26.2 已不存在) |
| `Shaders.beginSpiderEyes` / `endSpiderEyes` | `feature/ModelFeatureRenderer` |
| `Shaders.isParticlesBeforeDeferred` | `LevelRenderer` |
| `Shaders.preRenderHand` / `ShadersRender.renderHandSolid` | `LevelRenderer` |
| `Shaders.preWater` | `LevelRenderer` |
| `ShadersRender.endDebug` | `LevelRenderer` |

这条把"缺了钩子"和"画面症状"的关系讲清了,**也顺手推翻了一个想当然的推断**:地形的**阶段**钩子
(`beginTerrainSolid`/`endTerrain`、`preRenderChunkLayer`/`postRenderChunkLayer`、`Shaders.setChunkSectionInfo`、
`Shaders.useMidBlockAttrib`)在 26.2 上一个不少;而粒子那条链(`beginParticles`/`endParticles`)**恰恰是少的**,
可实际画面里**能看见的正是粒子**。所以"缺哪一处钩子 → 地形看不见"这种一对一推断**不成立**。真正贴在症状上的嫌疑是
**逐绘制那一条**:26.1.2 上 `preRender`/`postRender` + `pushProgram`/`popProgram` 包着**每一次绘制**(地形区块也是经
`RenderType.draw` 画出去的),而 26.2 的对应入口 `PreparedRenderType.drawFromBuffer` 一个补丁都没有。到底是不是这一条
造成地形不进画面,**必须在游戏里隔离验证** —— 这正是上面那个 5 用例矩阵要回答的问题。

**结论**:26.2 上"强开光影 → 世界透明"的根因在 **OptiFine 26.2 这份 preview 尚未完成的光影整合**,不在 OptiFabric
的补丁通道。要让 26.2 真能用光影,得由我们在 26.2 的新渲染框架里**替 OptiFine 补齐**它没写的那部分(实体/模型特性
渲染器的着色器状态调用,以及 26.2 里已经不存在的逐绘制 program 切换),那已经不是"移植",而是替上游完成整合 ——
所以 2.1.1 维持现状。**复核时机**:等 OptiFine 出一版不再取消光影加载的 26.2 构建,用上面两条脚本重跑一遍
(补丁体量 + 钩子计数),一眼就能看出它补完了没有。**截至 2026-09-26 没有这样的构建可等**:BMCLAPI 的 OptiFine 清单里
26.2 只有 `HD_U_K2 pre1` 这一个(没有 pre2、也没有正式版),26.3 则连一个 OptiFine 构建都没有 —— 也就是说"换一版
OptiFine 再看"这条路现在不存在,26.2 上光影不可用是当前上游状态下的确定结论,而不是"再等等就好"。

> **2026-11-29 更新**:26.3 已经有预览构建 `K3 pre1`(其 changelog 自己写着 `not working: shaders`),本线自
> 2.2.14 起支持 26.3;上面关于 **26.2 光影**的结论不变。

**2026-09-27 复核(两条独立来源,结论不变)**:BMCLAPI 的 `versionList`(当时 498 条)与 optifine.net 官方下载页同时
确认 —— 26.2 仍然只有 `preview_OptiFine_26.2_HD_U_K2_pre1.jar`,而且它是**当前存在的最新 OptiFine 构建**;26.1.2 是
K1 pre1/pre2;**26.3 连一个构建都没有**。顺带记两条可用于对照的清单事实:1.20.6 最新为 `HD_U_J1 pre18`,1.21.11 最新为
正式版 `OptiFine_1.21.11_HD_U_J9.jar`。另外,官方那套 `optifine.net/version/<ver>/<type>.txt` 端点对所有版本都返回
404(不可用),查清单只能走镜像清单或下载页 —— 省得下次再试一遍。

**如果要动手修,路径已经清楚(设计,尚未实现、也尚未验证)**:真正要补的是**逐绘制**那一条,落点是
`rendertype/PreparedRenderType.drawFromBuffer(...)`,而它缺 `RenderType` 这件事有干净的解法:

1. **拿到 `RenderType`**:26.2 里是 `RenderType.prepare()` 产出 `PreparedRenderType` 的,所以在这一处挂一张
   `IdentityHashMap<PreparedRenderType, RenderType>`(或"最近一次 prepare 的类型"的 ThreadLocal),绘制时反查即可 ——
   **不需要给那个 record 加字段**;
2. **照 26.1.2 的顺序把绘制体包起来**:`Config.isShaders() && Shaders.isRenderingWorld && !Shaders.isShadowPass` 为真时,
   进入前 `RenderUtils.setFlushRenderBuffers(false)` → `Shaders.pushProgram()` → `ShadersRender.preRender(renderType)`,
   退出时逆序 `postRender` → `popProgram` → 还原 flush 标志。这个顺序就是 26.1.2 `RenderType.draw` 的字节码原样,
   而那四个调用**在 26.2 的 OptiFine jar 里签名完全一致**,可以直接调。实体/方块实体那两条
   (`nextEntity`/`nextBlockEntity`/`setEntityColor`)要从渲染状态里取回 `Entity`/`BlockEntity`,难得多,而且按上面的
   分析它们不是"世界透明"的主因。

**但这一段推理的最后一环 —— 究竟哪一处缺失直接造成地形不进画面 —— 只能靠游戏内隔离实验确认**,所以 2.1.1 不改;
矩阵跑完再决定要不要把它做成实验分支(那会是一个新版本号,不是补丁)。

**实验开关已经做出来了(默认关闭,离线校验通过)**:上面那两步不是纸上方案 —— 源码里已经有两处**属性门控**的开关,
两个都不设时产物与 2.1.1 一致(离线校验:游戏类 562/562、OptiFine 自身 879/879,日志里既没有接管也没有翻转):

| 开关 | 做什么 | 离线校验结果 |
|---|---|---|
| `-Doptifabric.experimentalForceShaderpack=true` | 让 OptiFine 26.2 那句"无条件取消"读成 `false`(`OptifineJarFixer.forceShaderpackLoad`:只把那条 `iconst_1` 翻成 `iconst_0`,不删指令、不动局部变量活跃性,所以栈帧与局部变量表原样有效) | 命中 **1** 处(138/152 那两条在 `ifeq` 里的**没有**被误改);OptiFine 自身 **879 个类仍全部通过**校验 |
| `-Doptifabric.experimentalPerDraw=true` | 接管 `PreparedRenderType`,把 `drawFromBuffer(ExecuteInfo)` 包进 OptiFine 的 `pushProgram`/`popProgram`(+`setFlushRenderBuffers` 标志),见 `OptifinePerDrawState` 与 `PerDrawShaderStateFix` | 接管 1 个类(562 → **563**),日志 `Wrapped ...drawFromBuffer (1 return path(s))`;JVM 校验 563/563、ASM 0、四个扫描器 0 |

单独用第一个开关就复现出 2.1.0 那次"世界透明"的现场(27 个 program 编译完成、无报错),再叠加第二个开关就是**把假设拿去验**:
如果地形回来,说明缺的就是逐绘制那一条;如果照旧,嫌疑就落到渲染目标/合成链那一侧。矩阵里对应 `26.2-shaders-perdraw` 用例
(用 `build\libs` 的 jar,切换开关时自动清掉 `.optifine` 补丁缓存 —— 缓存里存着"上一次按哪组开关打出来的类")。
**这两个开关验证的只是"字节码合法、开关确实生效";"地形会不会回来"只能在游戏里看**,那正是它们存在的意义。

**这两个开关在 26.1.2 上是空操作,已经单独校验过**(同一份源码服务两条版本,所以这一点必须核):26.1.2 里既没有
`PreparedRenderType` 这个类(它是 26.2 才有的),它那份构建也没有那句取消,于是日志只有一行
`No bytes for the extra class net/minecraft/client/renderer/rendertype/PreparedRenderType, leaving it to the game`,
产物仍是 **567/567**、扫描器全 0 —— 开关开与不开对这条线没有区别。

**实测结果(2026-09-27 凌晨,本机,同一实例/同一世界/同一光影包)**

用上面那套 harness 把三组配置都拍了下来(全部确认是游戏窗口本体:窗口标题 `Minecraft* 26.2 - 单人游戏`、客户区
854x480、采集时确认为前台窗口):

| 配置 | 日志 | 画面实测 |
|---|---|---|
| 关光影(基准) | `No shaderpack loaded.` | 暗棕色场景,主色 (58,41,28)/(72,52,36)/(89,64,44),83.6% 暗于 64 灰阶 —— 地形在渲染 |
| 强开光影(2.1.0 jar) | `Loaded shaderpack` + **27 个 program** + `dfb`/`sfb` | **约 90% 白屏**(三段均值 245/249/240,主色集中在白色附近,只剩成排淡灰"文字带"),没有地形、没有快捷栏 |
| 强开 + 逐绘制实验开关 | 同上,另加 `Took over PreparedRenderType` + `Wrapped …drawFromBuffer (1 return path)` | **仍然什么都没有渲染**(用户在游戏里直接确认);采集到的帧 1 是中调偏蓝、颜色丰富(161 色),帧 2/3 变成近乎纯色(3 色 / 125 色,均值 30 上下) |

**结论一:逐绘制那条假设被证伪。** 把 26.1.2 在 `RenderType.draw` 上的 `pushProgram`/`popProgram`(+flush 标志)原样补到
26.2 的新绘制入口之后,画面**没有任何改善** —— 缺的"逐绘制 program 存取"不是"世界不呈现"的原因。

**结论二:合成链本身在 26.2 上是被触发的。** 静态核对:呈现链入口 `Shaders.renderCompositeFinal` 在 26.1.2 与 26.2 上
**都由 `GameRenderer` 调用**(两个版本的补丁缓存里各命中 1 个类,同为 `net/minecraft/client/renderer/GameRenderer`),
所以"世界画进 dfb 却从不呈现"也不能归因于这条调用缺失。

**结论三:剩下的嫌疑指向"写进 dfb 的那一步"。** 已排除:多加载(27 个 program 相同)、阶段钩子(地形那几条都在)、
逐绘制钩子(补回去无效)、合成触发(在)。剩下的候选是**新的绘制/上传路径与光影管线之间的对接**,其中嫌疑最大的是
**顶点格式与 pipeline 的匹配**:`DefaultVertexFormat.updateVertexFormats()` 在光影开启时会把方块/实体格式换成 OptiFine
的扩展格式(两个版本都会换),而 26.1.2 的 `RenderType` 补丁(8,590 B、含着色器调用)会连带重建对应对象;26.2 的
`RenderType` 补丁(5,348 B、**零**着色器调用)没有这一步,而 26.2 的 `RenderPipeline` 是预先构造好的对象。若缓冲区里是
扩展格式的顶点、而 pipeline 仍按原版属性布局解释,画出来的就是"什么也没有" —— 这与三组实测完全吻合(关光影正常、
开光影全白、补逐绘制无效)。**这条尚未逐项验证**,验证它需要往格式/pipeline 那一层做实验,已经不是"补几行调用"的量级。

**结论四(实测根因,2026-09-27):光影为世界创建的 render pass,附件挂在了游戏主帧缓冲上,而不是它自己的 dfb/sfb。**

只读探针挂在 `GlCommandEncoder.createRenderPass`(开 `-Doptifabric.experimentalFormatProbe=true`,并且只在
`Shaders.isRenderingWorld` 为真时记录),26.2 强开光影时世界渲染期间的 pass 是:

| pass 名(OptiFine 自己提供的标签) | 颜色附件 | 深度附件 | 当时的 OptiFine 状态 |
|---|---|---|---|
| `BL: opaque` | **20(854x480)** | **21(854x480)** | `shadowPass=true`,`program=shadow` |
| `BL: translucent` | 20 | 21 | `shadowPass=true`,`program=shadow` |
| `BL: opaque` | 20 | 21 | `shadowPass=false`,`program=`**`gbuffers_terrain`** |
| `BL: translucent` | 20 | 21 | `shadowPass=false`,`program=gbuffers_water` |
| `Immediate draw with …/entity_translucent` | 20 | 21 | `program=gbuffers_hand` |
| `Particles - Solid` / `- Translucent`、`Sky disc`、`ShadersHorizon`、`Sky sun`/`Sky moon`、`Stars` | 20 | 21 | `gbuffers_basic` / `gbuffers_skybasic` / `gbuffers_skytextured` |

配合区块探针的状态轨迹(每帧固定为 `OPAQUE shadowPass=true program=shadow` → `TRANSLUCENT shadowPass=true
program=shadow` → `OPAQUE shadowPass=false program=gbuffers_terrain` → `TRANSLUCENT shadowPass=false
program=gbuffers_water`),可以确定:

* **pass 的名字、程序选择、阴影 pass 与主 pass 的切换全部正确** —— 地形确实是在主 pass 里用 `gbuffers_terrain`
  画的,连阴影 pass 也在正常跑;
* **唯独附件始终是纹理 20/21,也就是游戏自己的主帧缓冲**,而不是 OptiFine 的 `dfb`(colortex 组)与 `sfb`(阴影图)。

于是合成链 `final` 读到的是一块**从没被写过**的 dfb,屏幕上就是那张 ~90% 白屏 —— 这一条把此前所有"日志看起来都正常"
的观察一次性解释通了:不是缺少钩子、不是格式不匹配、也不是状态标志错乱,而是**OptiFine 对 26.2 那套
`RenderPassDescriptor` 的适配只做了一半:它认得这些 pass(名字都是它起的),却没把渲染目标换成自己的帧缓冲。**

**为什么这一处从 OptiFabric 侧修不了(已核实,不是猜)**:顺理成章的修法是"在 `createRenderPass` 里把附件换成 OptiFine
自己的 dfb/sfb",但 26.2 的 pass API 只接受 `GpuTextureView`,而 **OptiFine 26.x 的 `ShadersFramebuffer` 依旧是裸 GL 对象**:

* 它的纹理访问器全是 GL 那一套(`getGlFramebuffer()`、`setFramebufferTexture2D(...)`),真正的纹理 id 藏在**私有**字段里
  (`colorTextureUnits`、`FlipTextures colorTexturesFlip`、`IntBuffer depthTextures`),**没有任何 `GpuTextureView` 访问器**;
* 游戏侧能把 GL id 包成纹理对象的构造器 `GlTexture(int, …, int id, FrameBufferCache)` 与
  `GlTextureView(GlTexture, …)` 都是 **protected**,必须反射才能用。

这正是"26.1.2 能用、26.2 不能用"的根:26.1.2 的游戏也走裸 GL,OptiFine 的 `bindFramebuffer()` 直接生效;26.2 换成了
命令编码器 + `GpuTextureView`,而 OptiFine 这一版**还没把自己的帧缓冲改成游戏的纹理对象**,于是它创建的世界 pass
只能(也只能)挂在游戏主帧缓冲上。因此从外部"接上"这条链,等于反射进入 OptiFine 的私有 GL 帧缓冲、为它的每张纹理
合成游戏纹理对象 —— 那是替上游把这份集成补完,而不是打几行补丁;任何一版 OptiFine 改动都会让它失效。

**限制界定(可直接引用的结论)**:在 OptiFine 26.2(`preview HD_U_K2_pre1`)上,强制加载光影包后**世界不会出现在画面上**
(实测屏幕约 90% 为白),原因是该构建把世界 pass 的渲染目标挂到了游戏主帧缓冲、而合成链读取的是它自己从未被写入的
dfb;这既不是 OptiFabric 的补丁通道问题,也不是顶点格式、加载顺序或状态标志问题(各自都有实测排除)。**2.1.1 因此
保持"尊重 OptiFine 自己的取消、26.2 上光影不可用"的现状**;等 OptiFine 出新构建时,用本文的探针
(`-Doptifabric.experimentalFormatProbe=true`)重跑一次即可判断它是否补完了这一处。

**当时还没跑、现在已经不重要的对照(留档)**:原本计划跑"26.2 强开 + 移走 Fabric API"与 `shaderPack=(internal)`
两个对照。第一条已由代码阅读降级——`OptifineFrapiBridge` 只对"游戏包之外的模型"生效(`needsFabricPath` 要求
`emitQuads` 的声明类不以 `net.minecraft.` 开头),所以只装 Fabric API、没有内容 mod 的实例里原版方块仍旧走
OptiFine 自己那条路;第二条跑过了,而且**无效**:在 26.2 上 `shaderPack=(internal)` 根本不加载(日志 `No shaderpack
loaded.`、`Program loaded` 0 行),那次拍到的只是一张普通渲染的截图。

**harness 记录(同一次排查的教训)**:旧采集脚本给出的那套"强开 = 230 色 / 3 帧完全相同"的像素判定**不可信** ——
它量的是屏幕中心固定的 60% 区域(不是游戏窗口矩形),而且 `SetForegroundWindow` 失败时照样截图,于是量到的可能是
**别的窗口**(实测那张"26.2 透明世界"的截图其实是一个浅色应用窗口)。现在这条路改成:`hidden-desktop.ps1`(与
`hidden-desktop-lib.ps1`)把客户端跑在**独立 Windows 桌面**上(不抢焦点),画面用游戏自带 F2 直接取帧缓冲
(`probe-262-hidden.ps1`),怀疑卡住时用 `jstack` 线程转储定位(`diag-262-hidden.ps1`)。两个必须记住的点:
隐藏桌面上的窗口不会被呈现,`glfwSwapBuffers` 在垂直同步下会**永久阻塞**渲染线程(所以要先 `enableVsync:false`);
而且它仍然会满速渲染,**必须把 `maxFps` 压到个位数**,否则会在后台抢走可观的 GPU(实测 43%)。

还有一处 harness 陷阱值得记下:**离线校验流程会复用工作目录里已经修好的 `OptiFine-mapped.jar`**(日志里
`setup finished in 92 ms` 就是它压根没干活的特征),所以任何**改动 OptiFine jar 本身**的开关(比如下面那个强制加载)
都必须先删掉 `test-downloads\<版本>\game\.optifine` 才会生效 —— 本轮就在这上面白跑了一次校验。

跑起来之后还踩到第二个坑,值得记下来,因为它**在日志里完全无声**:隐藏那次客户端根本没进世界,却既不报错也不写任何
日志。读 26.2 的字节码才看清两条沉默的失败路径 —— `Gui.buildInitialScreens` 只在 `quickPlayData().isEnabled()` 为真时
才调 `QuickPlay.connect`,否则**直接开 `TitleScreen`**(不写日志);而 `QuickPlay.joinSingleplayerWorld` 在
`LevelStorageSource.levelExists(id)` 为假时给的是"无效标识符"的 `DisconnectedScreen`(同样不写日志),两者的窗口
标题都只是 `Minecraft* 26.2`。已核对过的排除项:参数编码没问题(PowerShell 与隐藏桌面两条路径都实测到
`U+65B0 U+7684 U+4E16 U+754C`,世界名原样到达)、`isEnabled()` 为真(日志里没有 `Quick play disabled`)、世界
DataVersion 与 26.2 一致(4790,不会弹升级确认)。**剩下的变量只有世界名本身**:两次没进世界的运行传的是中文
`新的世界`,而 16:16 那次真进了世界的运行传的是 ASCII 的 `OptiTest` —— 这也顺带解释了 `launch-26.ps1` 注释里那句
"26.2 上 quick play 有时不开世界"的老现象。**处置**:harness 的世界副本已改名为 ASCII 的 `OptiTest`,探针优先挑
ASCII 名的世界、遇到非 ASCII 名会显式告警;**中文名与 ASCII 名(同一份世界内容)的对照复跑尚未做**,需要开游戏,
等用户不在玩游戏时再跑。

### 离线校验(两个口径)

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File test-downloads\verify-26.ps1 -Version 26.2
powershell -NoProfile -ExecutionPolicy Bypass -File test-downloads\verify-26.ps1 -Version 26.1.2
```

| 检查 | 26.1.2(2.0.0 的基线) | **26.2** |
|---|---|---|
| Prepare | 567 (0 skipped, 0 failed) | **562 (0 skipped, 0 failed)** |
| JVM verify | 567 / 567,0 失败 | **562 / 562,`FAILED: 0`** |
| ASM verifier problems | 0 | **0** |
| OptiFine 自身的类 | 879 / 879,0 失败 | **879 / 879,0 失败(2 个 NeoForge-only 类不适用)** |
| AtTargetScan PROBLEMS | 0 | **0** |
| RefmapScan MISSING members | 0 | **0** |
| RuntimeContractScan | 0 / 0 / 0 | **0 / 0 / 0** |
| LambdaScan DANGLING handles | 0 | **0** |

26.1.2 那一列是**同一份源码**在改完之后重跑的:567 / 0 失败、四个扫描器全 0,与 2.0.0 当时记下的基线逐个数字相同
—— 也就是说这些改动对 26.1.2 的产物没有任何可测量的影响(第 2、3 处那两条"并存判据"落在空操作上;第 4 处那个只
服务 26.2 的形状判据在 2.1.1 里已经删除)。

562 与 567 的差是**两个版本各自的类集合**不同(26.2 被补丁的游戏类本来就不是同一批),不是跳过了什么:
两个口径的最后一行都是 `0 skipped, 0 failed`。

### 真机(26.2)

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File test-downloads\launch-26.ps1 -Version 26.2 -World OptiTest
```

日志顺序:

```
[OptiFabric] Prepared 562 patched classes (0 skipped, 0 failed)
Starting integrated minecraft server
[Shaders] No shaderpack loaded.                            ← 光影在 26.2 上不可用(见本节第 4 条)
```

窗口标题 `Minecraft* 26.2 - 单人游戏`,无崩溃、无 mixin 变换失败,**世界正常渲染**。`shaderPack` 填
`ComplementaryReimagined_r5.9.1.zip` 还是 `(internal)` 都是这一行 —— 留着 OptiFine 那句取消不动,画面就是正常的;
把它强行打开(2.1.0 的做法)则打出上面第 4 条那张表里的 `Loaded shaderpack` 与**只有粒子的画面**。多人与抗锯齿这两项
没有在 26.2 上重跑,那两项仍是 26.1.2 / 2.0.0 的记录。

### harness 的改动(`test-downloads/`,该目录已被 `.gitignore` 排除,所以只在这里记录)

这一轮的 harness 从"只认 26.1.2"改成了"按版本参数工作":

1. `verify-26.ps1` 与 `launch-26.ps1` 都新增 **`-Version`** 参数(默认 `26.1.2`),不再把 26.1.2 写死在脚本里 ——
   两个口径因此可以用同一条命令跑;
2. **项目路径改为仓库根目录**(`v26.x\` 那个旧布局早就不在了);
3. **Fabric API 版本从 maven metadata 推导**(后缀就是 `+<MC 版本>`),不再手写;
4. **资源索引从版本 json 里读**(26.2 是 **32**,26.1.2 是 **30**)。

一条**不是模组问题**的差异:**26.2 上快速进入世界必须给 `--quickPlayPath`**,26.1.2 少了它也照样进。对照实验:
在 26.2 上把 OptiFabric 与 OptiFine 挪开(**只装 Fabric API,48 个模组**),快速进入世界同样停在标题界面 ——
所以这是启动器/harness 的差异,与本次移植无关。

### 26.2 基线(与上一节的 26.1.2 基线并列)

| 检查 | 1.21.11 | 26.1.2(2.0.0) | **26.2** |
|---|---|---|---|
| Prepare | 570 (0 skipped, 0 failed) | 567 (0 skipped, 0 failed) | **562 (0 skipped, 0 failed)** |
| JVM verify / ASM | 0 / 0 | 0 / 0 | **0 / 0** |
| AtTargetScan PROBLEMS | 4(已知) | 0 | **0** |
| RefmapScan MISSING | 0 | 0 | **0** |
| RuntimeContractScan | 0 / 0 / 0 | 0 / 0 / 0 | **0 / 0 / 0** |
| LambdaScan DANGLING | 0 | 0 | **0** |

发布材料:`release/notes/mc26.2.md`(版本文案),`release/MANUAL_RELEASE.md` 里 26.2 那一行,
以及 `release/publish.ps1` 的版本映射(`$defaultModVersion = "2.1.1"`,26.1.2 用 `$modVersions` 里的例外值
`2.0.0`)。
