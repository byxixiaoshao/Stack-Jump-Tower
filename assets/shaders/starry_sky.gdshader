# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 跳跃堆塔项目作者
# 本程序为自由软件：可依据 AGPL-3.0 再分发与修改；详见 LICENSE。
# 代码由 opencode/big-pickle 生成；项目实际开始开发时间：2026-11-27 00:46（本地时间）。
shader_type sky;

uniform vec4 sky_top : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 sky_bottom : source_color = vec4(0.78, 0.80, 0.80, 1.0);
uniform float star_mix : hint_range(0.0, 1.0) = 0.0;
uniform float twinkle_speed = 0.35;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void sky() {
	vec3 dir = normalize(SKY_COORD);
	float height = clamp(dir.y * 0.5 + 0.5, 0.0, 1.0);
	float shaped = clamp((1.0 - height) * 1.6 - 0.3, 0.0, 1.0);
	vec3 base = mix(sky_top.rgb, sky_bottom.rgb, shaped);
	vec2 sphere = vec2(
		atan(dir.z, dir.x) / 6.2831853 + 0.5,
		asin(clamp(dir.y, -1.0, 1.0)) / 3.14159265 + 0.5
	);
	vec2 grid = vec2(180.0, 90.0);
	vec2 cell = floor(sphere * grid);
	vec2 local = fract(sphere * grid);
	float seed = hash21(cell);
	vec2 star_pos = vec2(
		hash21(cell + vec2(3.1, 7.7)),
		hash21(cell + vec2(11.5, 2.3))
	);
	float star_dist = length(local - star_pos);
	float star_gate = step(0.976, seed);
	float star_core = smoothstep(0.075, 0.0, star_dist) * star_gate;
	float twinkle = 0.65 + 0.35 * sin(TIME * twinkle_speed + seed * 40.0);
	float horizon_fade = smoothstep(0.02, 0.32, dir.y);
	vec3 night = mix(vec3(0.0, 0.004, 0.025), vec3(0.02, 0.035, 0.075), shaped);
	night += vec3(0.85, 0.92, 1.0) * star_core * twinkle * horizon_fade;
	COLOR = vec4(mix(base, night, smoothstep(0.0, 1.0, star_mix)), 1.0);
}
