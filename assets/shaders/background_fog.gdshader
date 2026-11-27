// SPDX-License-Identifier: AGPL-3.0-only
// Copyright (C) 2026 跳跃堆塔项目作者
// 本程序为自由软件：可依据 AGPL-3.0 再分发与修改；详见 LICENSE。
// 代码由 opencode/big-pickle 生成；项目实际开始开发时间：2026-11-27 00:46（本地时间）。
// 版权所有 © 2026 跳跃堆塔项目作者。保留所有权利。
// 项目实际开始开发时间：2026-11-27 00:46（本地时间）。
// 未经书面许可禁止商用、再分发、改编或提取素材；详见 LICENSE 与 assets/ASSET_LICENSE.md。
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, depth_test_default;

uniform vec4 fog_color : source_color = vec4(0.78, 0.84, 0.82, 1.0);
uniform float fog_alpha : hint_range(0.0, 1.0) = 0.18;
uniform float noise_scale : hint_range(0.5, 8.0) = 2.2;
uniform float flow_speed : hint_range(0.0, 1.0) = 0.035;

varying vec2 fog_uv;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	fog_uv = UV;
}

void fragment() {
	vec2 p = fog_uv * 2.0 - 1.0;
	float radial = 1.0 - smoothstep(0.35, 1.0, length(p * vec2(1.0, 1.15)));
	float drift = TIME * flow_speed;
	float n = value_noise(p * noise_scale + vec2(drift, -drift * 0.7));
	float n2 = value_noise(p * noise_scale * 2.3 + vec2(-drift * 0.6, drift));
	float density = radial * mix(0.45, 1.0, n * 0.7 + n2 * 0.3);
	ALBEDO = fog_color.rgb;
	ALPHA = fog_color.a * fog_alpha * density;
}
