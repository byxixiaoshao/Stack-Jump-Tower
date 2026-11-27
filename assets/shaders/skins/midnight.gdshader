// SPDX-License-Identifier: AGPL-3.0-only
// Copyright (C) 2026 跳跃堆塔项目作者
// 本程序为自由软件：可依据 AGPL-3.0 再分发与修改；详见 LICENSE。
// 代码由 opencode/big-pickle 生成；项目实际开始开发时间：2026-11-27 00:46（本地时间）。
// 版权所有 © 2026 跳跃堆塔项目作者。保留所有权利。
// 项目实际开始开发时间：2026-11-27 00:46（本地时间）。
// 未经书面许可禁止商用、再分发、改编或提取素材；详见 LICENSE 与 assets/ASSET_LICENSE.md。
shader_type spatial;
render_mode cull_back, blend_mix;

uniform vec3 color_a : source_color = vec3(0.12, 0.27, 0.22);
uniform vec3 color_b : source_color = vec3(0.38, 0.92, 0.86);
uniform vec3 accent_color : source_color = vec3(0.98, 0.78, 0.36);
uniform vec3 detail_color : source_color = vec3(0.38, 0.92, 0.86);
uniform float pattern_scale : hint_range(0.5, 16.0) = 4.2;
uniform float pattern_strength : hint_range(0.0, 1.0) = 0.96;
uniform float pattern_rotation : hint_range(-6.28, 6.28) = 0.0;
uniform float pattern_detail : hint_range(0.5, 5.0) = 2.2;
uniform float surface_gloss : hint_range(0.0, 1.0) = 0.80;
uniform vec2 pattern_offset = vec2(0.0);
uniform vec3 block_size = vec3(2.4, 0.6, 2.4);
uniform float tower_mode : hint_range(0.0, 1.0) = 0.0;
uniform vec3 tower_offset = vec3(0.0);

varying vec3 local_pos;
varying vec3 world_pos;
varying vec3 face_normal;
varying vec3 local_normal;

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

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * value_noise(p);
		p = p * 2.03 + 11.7;
		a *= 0.5;
	}
	return v;
}

float tower_pattern(vec2 p) {
	p = p * max(pattern_scale, 1.0) * 0.23;
	vec2 id = floor(p * 7.0);
	float star = step(0.86, hash21(id));
	float sparkle = 1.0 - smoothstep(0.05, 0.18, length(fract(p * 7.0) - 0.5));
	float seam = 1.0 - smoothstep(0.02, 0.08, abs(fract(p.y * 4.0) - 0.5));
	return clamp(star * sparkle * 0.70 + seam * 0.30, 0.0, 1.0);
}

vec3 tower_finish(vec3 base, vec2 uv) {
	float mode = clamp(tower_mode, 0.0, 1.0);
	if (mode <= 0.001) {
		return base;
	}
	float motif = tower_pattern(uv);
	vec3 surface = mix(color_b, detail_color, motif);
	surface = mix(surface, accent_color, smoothstep(0.80, 1.0, motif) * 0.50);
	return mix(base, surface, 0.76 * mode);
}

vec2 rotate_uv(vec2 p, float angle) {
	float c = cos(angle);
	float s = sin(angle);
	return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}

vec2 face_uv(vec3 n) {
	vec3 an = abs(n);
	if (an.y >= an.x && an.y >= an.z) {
		return local_pos.xz;
	}
	if (an.x >= an.z) {
		return local_pos.zy;
	}
	return local_pos.xy;
}

vec2 tower_space_uv(vec3 n) {
	vec3 p = local_pos + tower_offset;
	vec3 an = abs(n);
	if (an.y >= an.x && an.y >= an.z) {
		return p.xz;
	}
	if (an.x >= an.z) {
		return p.zy;
	}
	return p.xy;
}

float trace_line(vec2 p, vec2 a, vec2 b, float width) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return 1.0 - smoothstep(width, width + 0.026, length(pa - ba * h));
}

float solder_pad(vec2 p, vec2 center, float radius) {
	return 1.0 - smoothstep(radius, radius + 0.030, length(p - center));
}

float chip_box(vec2 p, vec2 center, vec2 half_size) {
	vec2 d = abs(p - center) - half_size;
	return 1.0 - smoothstep(0.0, 0.026, max(d.x, d.y));
}

vec4 circuit_metrics(vec2 uv) {
	vec2 p = uv * pattern_scale * 0.16;
	float trace = trace_line(p, vec2(-0.72, 0.20), vec2(0.46, 0.20), 0.012);
	trace = max(trace, trace_line(p, vec2(-0.34, -0.58), vec2(-0.34, 0.20), 0.012));
	trace = max(trace, trace_line(p, vec2(-0.34, -0.34), vec2(0.68, -0.34), 0.012));
	trace = max(trace, trace_line(p, vec2(0.46, 0.20), vec2(0.46, 0.50), 0.012));
	float pad = solder_pad(p, vec2(-0.34, 0.20), 0.050);
	pad = max(pad, solder_pad(p, vec2(-0.34, -0.34), 0.050));
	pad = max(pad, solder_pad(p, vec2(0.46, 0.20), 0.050));
	pad = max(pad, solder_pad(p, vec2(0.22, 0.38), 0.018));
	pad = max(pad, solder_pad(p, vec2(0.22, 0.62), 0.018));
	pad = max(pad, solder_pad(p, vec2(0.06, 0.50), 0.018));
	pad = max(pad, solder_pad(p, vec2(0.38, 0.50), 0.018));
	float chip = chip_box(p, vec2(0.22, 0.50), vec2(0.15, 0.09));
	vec2 silk_q = (p - vec2(0.22, 0.50)) / vec2(0.19, 0.13);
	float silk = 1.0 - smoothstep(0.008, 0.024, abs(max(abs(silk_q.x), abs(silk_q.y)) - 1.0));
	silk = max(silk, trace_line(p, vec2(0.54, -0.58), vec2(0.54, -0.44), 0.008));
	silk = max(silk, trace_line(p, vec2(0.48, -0.51), vec2(0.60, -0.51), 0.008));
	return vec4(trace, pad, chip, silk);
}

float board_height(vec2 uv) {
	vec4 m = circuit_metrics(uv);
	return clamp(0.42 + m.x * 0.22 + m.y * 0.20 + m.w * 0.10 - m.z * 0.16, 0.0, 1.0);
}

vec3 board_color(vec2 uv) {
	vec4 m = circuit_metrics(uv);
	float grit = fbm(uv * pattern_detail * 3.4);
	vec3 board = mix(color_a * 0.78, color_a * 1.10, 0.45 + grit * 0.30);
	board = mix(board, color_b, 0.05 + grit * 0.08);
	float strength = clamp(pattern_strength, 0.0, 1.0);
	vec3 base = mix(board, detail_color, m.x * strength * 0.82);
	base = mix(base, accent_color, m.y * strength * 0.92);
	base = mix(base, accent_color * 0.32 + color_a * 0.40, m.z * strength * 0.88);
	return mix(base, color_b, m.w * strength * 0.58);
}

void vertex() {
	local_pos = VERTEX * block_size;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	face_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	local_normal = normalize(NORMAL);
}

void fragment() {
	vec3 n = normalize(face_normal);
	vec2 uv = rotate_uv(face_uv(local_normal) + pattern_offset, pattern_rotation);
	vec2 tuv = rotate_uv(tower_space_uv(local_normal) + pattern_offset, pattern_rotation);
	float detail = max(pattern_detail, 0.01);
	float gloss = clamp(surface_gloss, 0.0, 1.0);
	float h = board_height(uv);
	float eps = 0.016 + detail * 0.003;
	float hx = board_height(uv + vec2(eps, 0.0)) - board_height(uv - vec2(eps, 0.0));
	float hy = board_height(uv + vec2(0.0, eps)) - board_height(uv - vec2(0.0, eps));
	vec3 up = vec3(0.0, 1.0, 0.0);
	if (abs(n.y) > 0.92) {
		up = vec3(0.0, 0.0, 1.0);
	}
	vec3 t = normalize(cross(up, n));
	vec3 b = normalize(cross(n, t));
	vec3 bumped = normalize(n - (t * hx + b * hy) * (0.28 + detail * 0.16));
	vec3 base = board_color(uv);

	vec3 extents = abs(local_pos) / max(block_size * 0.5, vec3(0.001));
	float edge = max(max(extents.x, extents.y), extents.z);
	float bevel = smoothstep(0.62, 0.93, edge);
	float rim = smoothstep(0.88, 1.0, edge);
	base = mix(base, detail_color, rim * 0.12);
	base = mix(base, accent_color * 0.50, rim * 0.16);

	vec4 m = circuit_metrics(uv);
	float circuit_strength = clamp(pattern_strength, 0.0, 1.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(bumped, 0.0)).xyz);
	AO = clamp(0.70 + h * 0.26 - rim * 0.12, 0.60, 1.0);
	base = tower_finish(base, tuv);
	ALBEDO = clamp(base, vec3(0.0), vec3(1.0));
	ROUGHNESS = clamp(mix(0.62, 0.20, gloss) - m.y * 0.14 - m.x * 0.08 + m.z * 0.12 + bevel * 0.03, 0.10, 0.90);
	METALLIC = clamp((m.y * 0.90 + m.x * 0.18) * circuit_strength, 0.0, 1.0);
	EMISSION = detail_color * (m.x * 0.10 + m.w * 0.06) * circuit_strength;
	float tower_surface_mode = clamp(tower_mode, 0.0, 1.0);
	if (tower_surface_mode > 0.001) {
		float tower_motif = tower_pattern(tuv);
		float tower_eps = 0.018 * max(pattern_detail, 1.0);
		float tower_dx = tower_pattern(tuv + vec2(tower_eps, 0.0)) - tower_pattern(tuv - vec2(tower_eps, 0.0));
		float tower_dy = tower_pattern(tuv + vec2(0.0, tower_eps)) - tower_pattern(tuv - vec2(0.0, tower_eps));
		vec3 tower_bumped = normalize(n - (t * tower_dx + b * tower_dy) * 0.42);
		ALBEDO = mix(ALBEDO, mix(ALBEDO * 0.72, mix(detail_color, color_b, tower_motif), 0.46), tower_surface_mode);
		NORMAL = normalize((VIEW_MATRIX * vec4(mix(bumped, tower_bumped, tower_surface_mode), 0.0)).xyz);
		AO = clamp(mix(AO, 0.58 + tower_motif * 0.36, tower_surface_mode), 0.0, 1.0);
		ROUGHNESS = clamp(mix(ROUGHNESS, mix(0.86, 0.48, tower_motif), tower_surface_mode), 0.05, 0.98);
		METALLIC = clamp(mix(METALLIC, mix(0.12, 0.42, tower_motif), tower_surface_mode), 0.0, 0.55);
	}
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
