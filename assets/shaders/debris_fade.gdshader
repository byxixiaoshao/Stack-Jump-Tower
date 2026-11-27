// SPDX-License-Identifier: AGPL-3.0-only
// Copyright (C) 2026 跳跃堆塔项目作者
// 本程序为自由软件：可依据 AGPL-3.0 再分发与修改；详见 LICENSE。
// 代码由 opencode/big-pickle 生成；项目实际开始开发时间：2026-11-27 00:46（本地时间）。
// 版权所有 © 2026 跳跃堆塔项目作者。保留所有权利。
// 项目实际开始开发时间：2026-11-27 00:46（本地时间）。
// 未经书面许可禁止商用、再分发、改编或提取素材；详见 LICENSE 与 assets/ASSET_LICENSE.md。
shader_type spatial;
render_mode cull_back, blend_mix, depth_draw_opaque;

uniform vec3 tint_color : source_color = vec3(0.86, 0.91, 0.89);
uniform vec3 shade_color : source_color = vec3(0.62, 0.72, 0.70);
uniform float debris_alpha : hint_range(0.0, 1.0) = 1.0;
uniform float surface_gloss : hint_range(0.0, 1.0) = 0.35;

varying vec3 local_normal;

void vertex() {
	local_normal = normalize(NORMAL);
}

void fragment() {
	vec3 an = abs(local_normal);
	float top_mask = step(max(an.x, an.z), an.y);
	float side_variation = smoothstep(-1.0, 1.0, local_normal.x + local_normal.z * 0.35);
	float tone = clamp(top_mask * 0.72 + side_variation * 0.28, 0.0, 1.0);
	vec3 base = mix(shade_color, tint_color, tone);
	ALBEDO = clamp(base, vec3(0.0), vec3(1.0));
	ROUGHNESS = mix(0.82, 0.26, clamp(surface_gloss, 0.0, 1.0));
	METALLIC = 0.0;
	AO = 0.92 - (1.0 - tone) * 0.14;
	ALPHA = debris_alpha;
}

void light() {
	float ndotl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float band = round(ndotl * 3.0) / 3.0;
	float shadow = mix(0.55, 1.0, band) * ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR * shadow / PI;
	vec3 half_vector = normalize(LIGHT + VIEW);
	float spec = pow(max(dot(NORMAL, half_vector), 0.0), 12.0 + (1.0 - ROUGHNESS) * 48.0);
	spec = round(spec * 2.0) / 2.0;
	SPECULAR_LIGHT += LIGHT_COLOR * spec * ATTENUATION * 0.12;
}
