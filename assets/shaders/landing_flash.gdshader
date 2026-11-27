// SPDX-License-Identifier: AGPL-3.0-only
// Copyright (C) 2026 跳跃堆塔项目作者
// 本程序为自由软件：可依据 AGPL-3.0 再分发与修改；详见 LICENSE。
// 代码由 opencode/big-pickle 生成；项目实际开始开发时间：2026-11-27 00:46（本地时间）。
// 版权所有 © 2026 跳跃堆塔项目作者。保留所有权利。
// 项目实际开始开发时间：2026-11-27 00:46（本地时间）。
// 未经书面许可禁止商用、再分发、改编或提取素材；详见 LICENSE 与 assets/ASSET_LICENSE.md。
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, depth_test_disabled;

uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float flash_alpha : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	ALBEDO = flash_color.rgb;
	ALPHA = flash_color.a * flash_alpha;
}
