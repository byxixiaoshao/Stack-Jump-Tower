// SPDX-License-Identifier: AGPL-3.0-only
// Copyright (C) 2026 跳跃堆塔项目作者
// 本程序为自由软件：可依据 AGPL-3.0 再分发与修改；详见 LICENSE。
// 代码由 opencode/big-pickle 生成；项目实际开始开发时间：2026-11-27 00:46（本地时间）。
// 版权所有 © 2026 跳跃堆塔项目作者。保留所有权利。
// 项目实际开始开发时间：2026-11-27 00:46（本地时间）。
// 未经书面许可禁止商用、再分发、改编或提取素材；详见 LICENSE 与 assets/ASSET_LICENSE.md。
shader_type spatial;
render_mode cull_back, blend_mix;

uniform vec3 color_a : source_color = vec3(0.08, 0.10, 0.26);
uniform vec3 color_b : source_color = vec3(0.22, 0.26, 0.56);
uniform vec3 accent_color : source_color = vec3(1.0, 0.84, 0.46);
uniform vec3 detail_color : source_color = vec3(0.46, 0.88, 1.0);
uniform float pattern_scale : hint_range(0.5, 16.0) = 4.6;
uniform float pattern_strength : hint_range(0.0, 1.0) = 0.84;
uniform float pattern_rotation : hint_range(-6.28, 6.28) = 0.22;
uniform float pattern_detail : hint_range(0.5, 5.0) = 2.7;
uniform float surface_gloss : hint_range(0.0, 1.0) = 0.74;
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

float tower_pattern(vec2 p) {
	p = p * max(pattern_scale, 1.0) * 0.23;
	vec2 q = p + vec2(fbm(p * 2.0), fbm(p * 2.0 + 6.0)) * 0.16;
	vec2 cell = fract(q * 2.4) - 0.5;
	float star = 1.0 - smoothstep(0.08, 0.26, length(cell));
	float facets = 1.0 - smoothstep(0.02, 0.07, abs(abs(cell.x) - abs(cell.y)));
	return clamp(star * 0.66 + facets * 0.34, 0.0, 1.0);
}

vec3 tower_finish(vec3 base, vec2 uv) {
	float mode = clamp(tower_mode, 0.0, 1.0);
	if (mode <= 0.001) {
		return base;
	}
	float motif = tower_pattern(uv);
	vec3 prism = mix(color_b, detail_color, motif);
	prism = mix(prism, accent_color, smoothstep(0.80, 1.0, motif) * 0.46);
	return mix(base, prism, 0.72 * mode);
}

vec3 anime_ramp(float t) {
	vec3 ramp = mix(color_a, color_b, smoothstep(0.08, 0.52, t));
	ramp = mix(ramp, detail_color, smoothstep(0.46, 0.82, t));
	ramp = mix(ramp, accent_color, smoothstep(0.80, 1.0, t) * 0.70);
	return ramp;
}

float sparkle_cross(vec2 uv) {
	vec2 scaled = uv * pattern_detail * 13.0;
	vec2 cell = floor(scaled);
	vec2 local = fract(scaled) - 0.5;
	float pick = step(0.88, hash21(cell + 29.0));
	float core = 1.0 - smoothstep(0.02, 0.13, length(local));
	float horizontal = (1.0 - smoothstep(0.01, 0.05, abs(local.y))) * (1.0 - smoothstep(0.10, 0.34, abs(local.x)));
	float vertical = (1.0 - smoothstep(0.01, 0.05, abs(local.x))) * (1.0 - smoothstep(0.10, 0.34, abs(local.y)));
	return pick * clamp(core + max(horizontal, vertical) * 0.52, 0.0, 1.0);
}

float star_prism(vec2 uv) {
	vec2 q = uv * pattern_scale * 0.22;
	q += vec2(fbm(q * 1.3 + 3.0), fbm(q * 1.3 + 9.0)) * 0.26;
	float spokes = abs(sin(atan(q.y, q.x) * 3.0));
	float facets = smoothstep(0.62, 0.98, spokes) * smoothstep(0.08, 0.40, length(q));
	return facets * (1.0 - smoothstep(0.72, 1.06, length(q)));
}

float constellation(vec2 uv) {
	vec2 q = uv * pattern_detail * 4.6;
	float a = 1.0 - smoothstep(0.02, 0.07, abs(sin(q.x + sin(q.y * 0.7) * 0.6)));
	float b = 1.0 - smoothstep(0.02, 0.07, abs(sin(q.y - sin(q.x * 0.5) * 0.6)));
	return clamp(max(a, b) * 0.30 + sparkle_cross(uv * 0.45) * 0.58, 0.0, 1.0);
}

float pattern_height(vec2 uv) {
	float nebula = fbm(uv * pattern_scale * 0.17 + vec2(2.7, 9.1));
	return clamp(0.16 + nebula * 0.34 + star_prism(uv) * 0.24 + constellation(uv) * 0.26, 0.0, 1.0);
}

float pattern_accent(vec2 uv) {
	return clamp(star_prism(uv) * 0.30 + constellation(uv) * 0.36 + sparkle_cross(uv) * 0.34, 0.0, 1.0);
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
	float strength = clamp(pattern_strength, 0.0, 1.0);
	float detail = max(pattern_detail, 0.01);
	float gloss = clamp(surface_gloss, 0.0, 1.0);
	vec2 wuv = uv + vec2(fbm(uv * pattern_scale * 0.11 + 4.2), fbm(uv * pattern_scale * 0.11 + 9.7)) - 0.5;
	wuv *= 1.0 + detail * 0.08;
	float h = pattern_height(wuv);
	float eps = 0.03 + detail * 0.01;
	float hx = pattern_height(wuv + vec2(eps, 0.0)) - pattern_height(wuv - vec2(eps, 0.0));
	float hy = pattern_height(wuv + vec2(0.0, eps)) - pattern_height(wuv - vec2(0.0, eps));
	vec3 up = vec3(0.0, 1.0, 0.0);
	if (abs(n.y) > 0.92) {
		up = vec3(0.0, 0.0, 1.0);
	}
	vec3 t = normalize(cross(up, n));
	vec3 b = normalize(cross(n, t));
	vec3 bumped = normalize(n - (t * hx + b * hy) * (0.16 + detail * 0.14) * strength);
	float accent = pattern_accent(wuv);
	vec3 base = anime_ramp(clamp(h * 0.64 + accent * 0.36, 0.0, 1.0));
	base = mix(base, detail_color, star_prism(wuv) * strength * 0.62);
	base = mix(base, accent_color, sparkle_cross(wuv) * strength * 0.90);
	base = mix(base, detail_color, constellation(wuv) * strength * 0.32);
	vec3 extents = abs(local_pos) / max(block_size * 0.5, vec3(0.001));
	float edge = max(max(extents.x, extents.y), extents.z);
	float bevel = smoothstep(0.62, 0.93, edge);
	float rim = smoothstep(0.88, 1.0, edge);
	base = mix(base, accent_color, rim * strength * 0.26);
	NORMAL = normalize((VIEW_MATRIX * vec4(bumped, 0.0)).xyz);
	AO = clamp(1.0 - h * strength * 0.12 - rim * 0.08, 0.64, 1.0);
	base = tower_finish(base, tuv);
	ALBEDO = clamp(base, vec3(0.0), vec3(1.0));
	ROUGHNESS = clamp(mix(0.92, 0.54, gloss) + bevel * 0.02, 0.50, 0.98);
	METALLIC = 0.02;
	float tower_surface_mode = clamp(tower_mode, 0.0, 1.0);
	if (tower_surface_mode > 0.001) {
		float tower_motif = tower_pattern(tuv);
		float tower_eps = 0.018 * max(pattern_detail, 1.0);
		float tower_dx = tower_pattern(tuv + vec2(tower_eps, 0.0)) - tower_pattern(tuv - vec2(tower_eps, 0.0));
		float tower_dy = tower_pattern(tuv + vec2(0.0, tower_eps)) - tower_pattern(tuv - vec2(0.0, tower_eps));
		vec3 tower_bumped = normalize(n - (t * tower_dx + b * tower_dy) * 0.28);
		ALBEDO = mix(ALBEDO, mix(ALBEDO * 0.72, mix(detail_color, color_b, tower_motif), 0.46), tower_surface_mode);
		NORMAL = normalize((VIEW_MATRIX * vec4(mix(bumped, tower_bumped, tower_surface_mode), 0.0)).xyz);
		AO = clamp(mix(AO, 0.58 + tower_motif * 0.36, tower_surface_mode), 0.0, 1.0);
		ROUGHNESS = clamp(mix(ROUGHNESS, mix(0.86, 0.48, tower_motif), tower_surface_mode), 0.05, 0.98);
		METALLIC = clamp(mix(METALLIC, mix(0.12, 0.42, tower_motif), tower_surface_mode), 0.0, 0.55);
	}
}

void light() {
	float ndotl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float band = round(ndotl * 4.0) / 4.0;
	float rim = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.0);
	float shade = mix(0.44, 1.0, band) + rim * 0.20;
	DIFFUSE_LIGHT += LIGHT_COLOR * shade * ATTENUATION / PI;
	vec3 half_vector = normalize(LIGHT + VIEW);
	float spec = pow(max(dot(NORMAL, half_vector), 0.0), 16.0 + (1.0 - ROUGHNESS) * 62.0);
	spec = round(spec * 3.0) / 3.0;
	SPECULAR_LIGHT += LIGHT_COLOR * spec * ATTENUATION * 0.22;
}
