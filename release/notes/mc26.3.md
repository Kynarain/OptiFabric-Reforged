# OptiFabric Reforged 2.3.1+mc26.3

**Minecraft 26.3** / Fabric Loader 0.19.5 / **Java 25** / 需要 OptiFine `preview_OptiFine_26.3_HD_U_K3_pre2.jar`
(7,972,316 B,sha256 `24a8d6047585b46f0d612ad52515b702e8136fe3592bfc081e462512d8016926`)

> 这是本线第一次支持 **Minecraft 26.3**(该支持自 `2.3.0` 起)。**26.2 与 26.1.2 冻结在 `2.2.13`,不随本版重建** ——
> 三个 jar 出自同一份源码,但只有 26.3 这一份是 2.3.1。

## 2.3.1:推荐换成 OptiFine `K3 pre2`(patch 版)

**一句话:** 2026-11-30 OptiFine 放出了 26.3 的第二个预览构建 `K3 pre2`,本版把它记成 26.3 的推荐构建,别的没动。
按本仓库的规则,新增 MC 版本是 minor(`2.3.0`),而给**同一个** MC 版本换推荐 OptiFine 构建是 patch(`2.2.13` 换了 26.2 的
`K2 pre5`,这次同理)。

`K3 pre2` 相对 `pre1` 的变化,取自 OptiFine 自己的 changelog(2026-11-30):

- **`fixed FXAA antialiasing`** —— 抗锯齿那条链被修了;
- `fixed crashes in SpriteExpander, Options, BlockUtils`;
- `fixed enchanted item glint`;
- 仍然 **`not working: shaders`**(光影照旧不可用,见下面的已知限制)。

所以用 26.3 的人应当换成 `preview_OptiFine_26.3_HD_U_K3_pre2.jar`;装 `pre1` 时本模组会在标题界面提示一次"有更新的构建"。

## 本版做了什么(2.3.0 那次)

**一句话:** 26.3 的 OptiFine 预览构建一出现,同一套移植就把它顶起来了:干净实例里补了 **579 个类**,启动到标题界面、
再进一个存档都正常,6 分 39 秒无崩溃。另外把标题界面那个对话框从"红标题 + 两个复制按钮"改成了"中性标题 +
一个回主菜单的按钮"。

## 26.3 上补丁器实际做的调整(取自真机日志)

- `post_effect/` **保持 OptiFine 原样** —— 26.3 的光环链在这一层解析(`Leaving OptiFine's post_effect/ files alone on 26.3`);
- `CuboidItemModelWrapper.update(…LModelRenderProperties;)V`:还原原版那个重载(给 mixin 留注入点),并**丢弃** OptiFine 自己
  那个已经没有调用方的私有重载;
- `GameRenderer.renderLevel()V`:把局部变量**重排到游戏自己声明的槽位**(OptiFine 22 个表项里 16 个是游戏自己的,游戏 18 个);
- `BlockFeatureRenderer` **没有字节**就留给游戏(`No bytes for the extra class …`);
- `GuiRenderer$Draw` 没有任何已加载模组的 mixin 接口指向它,保持 OptiFine 编译出来的样子。

## 标题界面提示框(与 2.2.13 的行为差异)

- **中性标题**:能力提示(例如"这个 OptiFine 构建不能加载光影")不再显示成红色的 `There was an error loading OptiFabric!`,
  而是黄色的 `OptiFabric: this OptiFine build cannot load shaders`;
- **第三个按钮 `Continue to main menu`**:以前离开那个对话框只能按 Esc;
- 真正出错时仍是红色标题 + `Copy issues link` / `Copy stack-trace`;
- 每次启动只显示一次,点 Continue 回到标题界面不会再弹。

## 已知限制(都不是本模组的回归)

1. **光影不可用**(26.3 与 26.2 都是):OptiFine 自己的 changelog 写着 `not working: shaders`。本模组不强行打开 —— 26.2 上
   实测强行打开会让画面只剩粒子、方块透明。
2. **开抗锯齿或各向异性过滤任一,整屏高频闪烁**:`AA 0 + AF 1` 可正常游玩;`AA 16 + AF 1`、`AA 0 + AF 16`、`AA 2 + AF 16`
   会快速闪,`AA 4 + AF 16` 部分闪(2026-11-29 由报告者实测)。全屏与帧率没有影响。两项都是 OptiFine 自己的纹理路径
   (`TextureUtils.applyAnisotropicLevel` 走 `EXTTextureFilterAnisotropic`;抗锯齿是它自己的 `fxaa_of_*` 链,而这条链在 26.3 上
   还会打印 `Resource not found: minecraft:shaders/post/fxaa_of_2x.json`),本模组没有改它。**规避:两项都关。**

## 安装

1. 装 **Fabric Loader ≥ 0.19.5** 与 **Java 25**(26.3 自身的硬要求,Java 21 连窗口都出不来);
2. 把本文件的 jar 与 `preview_OptiFine_26.3_HD_U_K3_pre2.jar` 一起放进实例的 `mods/`;
3. 启动 **Fabric** 配置(不要用启动器生成的 OptiFine 配置,那会自己注入 OptiFine);
4. 首次启动会多花几秒打补丁,之后走缓存。

## 验证

- 干净实例(Fabric Loader 0.19.5 + Java 25,只有本模组与 OptiFine `K3 pre1`):`Sound engine started`、12 个 atlas 创建、
  进存档 6 分 39 秒无崩溃、`crash-reports` 为 0;
- **离线校验**(与 26.2 同一套 `VerifyPatched`,Fabric API `0.167.0+26.3`):`Prepared 579 patched classes
  (0 skipped, 0 failed)`、`verified OK: 579`、`ASM verifier problems: 0`;扫描器 `AtTargetScan` / `RefmapScan` /
  `LambdaScan` 全 0;
- OptiFine 自身 888 个类:882 个 `verified OK`、2 个仅 Forge;另有 4 个(`IteratableOptionOF` / `IterableOptionBool` /
  `IterableOptionInt` / `SliderPercentageOptionOF`)在校验器里报"不能继承 `final OptionInstance`" —— 那是**链接口径**造成的:
  26.3 原版的 `OptionInstance` 是 `final`,OptiFine 自己用 7,036 字节的 xdelta 改掉它,而校验器链接的是未打补丁的原版 jar。
  **2026-11-30 已在游戏里实测:OptiFine 的视频设置界面正常打开**(界面显示 `OptiFine HD K3_pre1`),日志无
  `IncompatibleClassChangeError`、无崩溃报告;
- 单测 11 个全过(`ClassCacheTest` 6 + `ZipUtilsTest` 5);
- 文档门禁:`relative links 0 broken / version numbers 0 stale / encoding 0 problems`。

## 文件

| 文件 | 字节 | SHA-256 |
|---|---|---|
| `OptiFabric-Reforged-2.3.1+mc26.3.jar` | `189965` | `58ddbee82a9bb2df72a3e19360dc2ba11874a0b440d2696611d9d16a9dcae3f4` |

jar 里**没有** OptiFine 的类或资源,也没有映射表(`26.x` 本来就是不混淆的);`LICENSE.txt_OptiFabric-Reforged` 与
`fabric.mod.json` 的 `MPL-2.0` 都在。
