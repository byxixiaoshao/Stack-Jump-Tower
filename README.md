# 跳跃堆塔 / Stack Jump

一个用 Godot 4.7 制作的 3D 堆塔小游戏：长按蓄力、松手发射方块，方块落在平台上时重叠部分会被裁切；完美命中保持尺寸并累积连击加分。

本仓库为 **Game Off 2026** 参赛源码仓库。主题：**SHIFT**。

实际开始开发时间：**2026 年 11 月 27 日 00:46**（本地时间）。Git 仓库于同日稍后初始化；提交历史按真实时间记录，不伪造早期提交。

> 许可：源码（GDScript、着色器、场景与配置）采用 **AGPL-3.0-only**；游戏素材采用 **CC BY-NC-SA 4.0**（非商业）。详见 [LICENSE](LICENSE)、[LICENSE-ASSETS.txt](LICENSE-ASSETS.txt) 与 [assets/ASSET_LICENSE.md](assets/ASSET_LICENSE.md)。

> AI 披露：代码由 opencode 的 **Big Pickle** 模型生成；BGM 使用 **YuE2 6B** 模型生成；SFX 为程序化合成音效，非第三方采样，适用 CC BY-NC-SA 4.0。详见 [AI_DISCLOSURE.md](AI_DISCLOSURE.md)。

## English Summary

Stack Jump is a 3D arcade game about timing, overlap, and constant change. Hold to charge, release to launch a block, and keep only the part that overlaps the tower. Perfect hits keep the full block size and build a score combo.

The Game Off 2026 theme **SHIFT** appears in the day/night mode, 18 switchable skins, orbitable replay view, shifting launch positions, and always-readable state changes. Three of the skins are animated: aurora, magma, and galaxy shift their albedo, emission, bump, roughness, and metalness over time while keeping the toon lighting and outline. The game includes one free revive, local run and career history, best-run replay, four local achievements, Chinese/English localization, a main-menu settings panel, and three graphics quality levels for mobile performance.

English jam submission copy, controls, AI disclosure, and licenses are in [JAM_SUBMISSION.md](JAM_SUBMISSION.md).

## 主题解读：SHIFT

- **Shift mode**：日间 / 暗夜模式切换，视角、配色、雾色和 UI 一起变化。
- **Shift skin**：18 套方块皮肤，可在主菜单预览并应用；极光、熔岩、星河为动态皮肤，颜色、自发光、凹凸与表面反射会随时间变化。
- **Shift perspective**：回放模式支持上下平移、左右环绕和滚轮/双指缩放观察堆塔。
- **Shift position**：发射、落点、裁切、塔层偏移都围绕“位置变化”展开。
- **Shift state**：蓄力条常驻显示，状态变化始终可读。

## 玩法

- 主菜单点击 `PLAY` 开始。
- 主菜单点击 `SETTINGS` 可切换语言、音乐、昼夜模式和画质，并查看隐私政策。
- 长按屏幕蓄力，松手发射方块。
- 方块落到平台后，重叠部分会被裁切。
- 完美命中保持完整尺寸并获得连击加分。
- 顶部 `PAUSE` 可暂停、重试或返回主菜单；设置仅在主菜单调整。
- 画质分为低 / 中 / 高：低档关闭全屏雾和动态模糊并降低分辨率；中档降低预览刷新、纹理细节和背景塔数量。
- 主菜单 `SKIN` 可选择皮肤：单击是预览，按 `APPLY` 才真正应用。
- 主菜单 `HISTORY` 可切换游戏记录和生涯记录；游戏记录每页 8 条，不使用滚动容器，每条记录由独立卡片场景渲染，可查看或删除。普通历史只保留最近 32 次；顶部并排展示三个锁定槽：综合评分最高、堆叠数量最高、分数最高，普通裁剪不会移除它们，也不会被删除普通记录影响。生涯记录累计总局数、总分、总块数、总用时及最高表现。
- 单局堆叠到 200 层时程序化全景天空开始向星空渐变，240 层时完全变成星空；回放中向上平移相机也会淡入星空。
- 主菜单 `ACHIEVEMENTS` 可查看四项本地成就；达成时右上角会弹出不拦截操作的提示。数据只保存在本机，撤回隐私会一并清除。

## 操作

| 场景 | 操作 |
| --- | --- |
| 游戏中 | 触屏长按蓄力、松手发射；电脑按住 `Space` 蓄力、松开发射；在标记容差带内松手会纠正到目标距离 |
| 回放中 | 上下拖动平移，左右拖动旋转；滚轮缩放正交相机（10–40），双指捏合同样可缩放，`Esc` 返回 |
| 主菜单 | 点击 `SETTINGS` 切换语言、音乐、昼夜模式、画质并查看隐私政策 |

蓄力条显示内层窄亮完美区和外层同色系分段参考带。只有内层带内松手才会锁定目标距离并判完美；带外按实际偏差裁切，并从微偏、接近、不错、偏移、大幅到边缘分级显示。历史弹窗可切换游戏记录与生涯记录。

## 技术信息

- 引擎：Godot 4.7
- 渲染方式：GL Compatibility
- 主要语言：GDScript、Godot Shader Language
- 目标平台：Android；也支持 Godot 桌面运行调试
- 本地化：简体中文 / 英文
- 综合评分：从 `0.01` 起步、无上限；以对数分数为主体，叠加块数、坚持时长和场均得分系数，兼顾当局规模与效率；旧记录加载时按当前公式重算。

## 目录结构

- `scripts/`：游戏逻辑、UI、皮肤管理、历史记录、回放、背景塔等。
- `scenes/`：主菜单、游戏场景、可复用的历史成绩卡片，以及 `skins/<皮肤ID>/` 下的 `base.tscn`、`block.tscn`、`tower_block.tscn` 皮肤资源。
- `assets/shaders/`：皮肤、雾、背景、落地闪光、碎块淡出着色器。
- `assets/audio/`：BGM 与程序化合成 SFX 资源。
- `assets/localization/`：本地化 CSV 与翻译资源。
- `assets/icons/`：应用图标。
- `DEVELOPMENT.md`：开发内容与时间线说明。
- `THIRD_PARTY.md`：第三方与开源组件说明。
- `AI_DISCLOSURE.md`：AI 辅助开发披露。
- `SUBMISSION_CHECKLIST.md`：提交前检查清单。

## 许可与使用限制

源码采用 **GNU Affero General Public License v3.0 only**，完整文本见 [LICENSE](LICENSE)。

游戏素材采用 **Creative Commons Attribution-NonCommercial-ShareAlike 4.0 International**，完整法律文本见 [LICENSE-ASSETS.txt](LICENSE-ASSETS.txt)，项目内摘要见 [assets/ASSET_LICENSE.md](assets/ASSET_LICENSE.md)。

本项目不再使用自定义许可。第三方组件说明见 [THIRD_PARTY.md](THIRD_PARTY.md)。

完整说明见：

- [LICENSE](LICENSE)
- [LICENSE-ASSETS.txt](LICENSE-ASSETS.txt)
- [assets/ASSET_LICENSE.md](assets/ASSET_LICENSE.md)
- [CREDITS.md](CREDITS.md)
- [THIRD_PARTY.md](THIRD_PARTY.md)
- [AI_DISCLOSURE.md](AI_DISCLOSURE.md)

## Game Off 2026

- 主题页：https://github.blog/open-source/gaming/game-off-2026-the-theme-is-shift/
- 提交页：https://itch.io/jam/game-off-2026
- 截止：2026-12-01 13:37 PST（北京时间 2026-12-02 05:37）
