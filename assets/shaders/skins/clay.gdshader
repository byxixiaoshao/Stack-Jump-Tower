// SPDX-License-Identifier: AGPL-3.0-only
// Copyright (C) 2026 跳跃堆塔项目作者
// 本程序为自由软件：可依据 AGPL-3.0 再分发与修改；详见 LICENSE。
// 代码由 opencode/big-pickle 生成；项目实际开始开发时间：2026-11-27 00:46（本地时间）。
// 版权所有 © 2026 跳跃堆塔项目作者。保留所有权利。
// 项目实际开始开发时间：2026-11-27 00:46（本地时间）。
// 未经书面许可禁止商用、再分发、改编或提取素材；详见 LICENSE 与 assets/ASSET_LICENSE.md。
shader_type spatial;
render_mode cull_back, blend_mix;

uniform vec3 color_a : source_color = vec3(0.88, 0.55, 0.42);
uniform vec3 color_b : source_color = vec3(0.94, 0.84, 0.70);
uniform vec3 accent_color : source_color = vec3(0.36, 0.15, 0.10);
uniform vec3 detail_color : source_color = vec3(0.94, 0.84, 0.70);
uniform float pattern_scale : hint_range(0.5, 16.0) = 3.2;
uniform float pattern_strength : hint_range(0.0, 1.0) = 0.96;
uniform float pattern_rotation : hint_range(-6.28, 6.28) = 0.0;
uniform float pattern_detail : hint_range(0.5, 5.0) = 2.0;
uniform float surface_gloss : hint_range(0.0, 1.0) = 0.20;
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
	float row = floor(p.y * 5.0);
	vec2 q = vec2(p.x * 4.0 + mod(row, 2.0) * 0.5, p.y * 5.0);
	vec2 cell = fract(q);
	float mx = min(cell.x, 1.0 - cell.x);
	float my = min(cell.y, 1.0 - cell.y);
	float mortar = 1.0 - smoothstep(0.015, 0.06, min(mx, my));
	float grit = smoothstep(0.55, 0.78, fbm(p * 10.0 + 2.0));
	return clamp(mortar * 0.72 + grit * 0.28, 0.0, 1.0);
}

vec3 tower_finish(vec3 base, vec2 uv) {
	float mode = clamp(tower_mode, 0.0, 1.0);
	if (mode <= 0.001) {
		return base;
	}
	float motif = tower_pattern(uv);
	vec3 surface = mix(color_a, detail_color, motif);
	surface = mix(surface, accent_color, smoothstep(0.84, 1.0, motif) * 0.38);
	return mix(base, surface, 0.74 * mode);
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

vec2 brick_grid(vec2 uv) {
	vec2 q = vec2(uv.x * pattern_scale * 0.52, uv.y * pattern_scale * 1.15);
	q.x += mod(floor(q.y), 2.0) * 0.5;
	return q;
}

vec2 brick_cell(vec2 uv) {
	return abs(fract(brick_grid(uv)) - 0.5);
}

float brick_mortar(vec2 uv) {
	vec2 e = brick_cell(uv);
	float vertical_joint = 1.0 - smoothstep(0.018, 0.052, abs(e.x - 0.47));
	float horizontal_joint = 1.0 - smoothstep(0.012, 0.038, abs(e.y - 0.47));
	return max(vertical_joint, horizontal_joint);
}

float brick_face(vec2 uv) {
	vec2 e = brick_cell(uv);
	return 1.0 - smoothstep(0.42, 0.49, max(e.x, e.y));
}

float brick_tone(vec2 uv) {
	return hash21(floor(brick_grid(uv))) * 0.36;
}

float brick_grit(vec2 uv) {
	return fbm(uv * pattern_detail * 5.0);
}

float brick_pit(vec2 uv) {
	return smoothstep(0.70, 0.94, fbm(uv * pattern_detail * 10.0)) * brick_face(uv);
}

float brick_chip(vec2 uv) {
	vec2 e = brick_cell(uv);
	return smoothstep(0.40, 0.47, max(e.x, e.y)) * (1.0 - brick_mortar(uv)) * smoothstep(0.64, 0.94, hash21(floor(uv * pattern_detail * 9.0)));
}

float brick_bloom(vec2 uv) {
	return smoothstep(0.58, 0.86, fbm(uv * pattern_detail * 2.4)) * brick_mortar(uv);
}

float brick_height(vec2 uv) {
	float strength = clamp(pattern_strength, 0.0, 1.0);
	return clamp(brick_face(uv) * 0.82 - brick_mortar(uv) * 0.62 * strength - brick_chip(uv) * 0.24 - brick_pit(uv) * 0.10 + brick_bloom(uv) * 0.05 + brick_grit(uv) * 0.08, 0.0, 1.0);
}

vec3 brick_color(vec2 uv) {
	float strength = clamp(pattern_strength, 0.0, 1.0);
	vec3 brick = mix(color_a * 0.82, color_a * 1.10, clamp(brick_tone(uv) + brick_grit(uv) * 0.12, 0.0, 1.0));
	brick = mix(brick, accent_color, brick_pit(uv) * 0.24 + brick_chip(uv) * 0.30);
	vec3 mortar_col = mix(color_b, detail_color, 0.55 + brick_grit(uv) * 0.20);
	vec3 base = mix(brick, mortar_col, brick_mortar(uv) * strength);
	return mix(base, detail_color, brick_bloom(uv) * 0.38);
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
	float h = brick_height(uv);
	float eps = 0.018 + detail * 0.004;
	float hx = brick_height(uv + vec2(eps, 0.0)) - brick_height(uv - vec2(eps, 0.0));
	float hy = brick_height(uv + vec2(0.0, eps)) - brick_height(uv - vec2(0.0, eps));
	vec3 up = vec3(0.0, 1.0, 0.0);
	if (abs(n.y) > 0.92) {
		up = vec3(0.0, 0.0, 1.0);
	}
	vec3 t = normalize(cross(up, n));
	vec3 b = normalize(cross(n, t));
	vec3 bumped = normalize(n - (t * hx + b * hy) * (0.30 + detail * 0.20));
	vec3 base = brick_color(uv);

	vec3 extents = abs(local_pos) / max(block_size * 0.5, vec3(0.001));
	float edge = max(max(extents.x, extents.y), extents.z);
	float bevel = smoothstep(0.62, 0.93, edge);
	float rim = smoothstep(0.88, 1.0, edge);
	base = mix(base, detail_color, rim * 0.16);
	base = mix(base, accent_color, rim * 0.20);

	NORMAL = normalize((VIEW_MATRIX * vec4(bumped, 0.0)).xyz);
	AO = clamp(0.72 + h * 0.24 - rim * 0.12, 0.60, 1.0);
	base = tower_finish(base, tuv);
	ALBEDO = clamp(base, vec3(0.0), vec3(1.0));
	ROUGHNESS = clamp(mix(0.98, 0.72, gloss) + bevel * 0.02, 0.70, 0.99);
	METALLIC = 0.0;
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
