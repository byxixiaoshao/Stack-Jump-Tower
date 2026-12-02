// SPDX-License-Identifier: AGPL-3.0-only
// Copyright (C) 2026 跳跃堆塔项目作者
// 本程序为自由软件：可依据 AGPL-3.0 再分发与修改；详见 LICENSE。
// 代码由 opencode/big-pickle 生成；项目实际开始开发时间：2026-11-27 00:46（本地时间）。
shader_type spatial;
render_mode cull_back, blend_mix;

uniform vec3 color_a : source_color = vec3(0.10, 0.30, 0.34);
uniform vec3 color_b : source_color = vec3(0.62, 0.96, 0.82);
uniform vec3 accent_color : source_color = vec3(0.12, 0.16, 0.34);
uniform vec3 detail_color : source_color = vec3(0.36, 0.96, 0.78);
uniform float pattern_scale : hint_range(0.5, 16.0) = 4.2;
uniform float pattern_strength : hint_range(0.0, 1.0) = 0.82;
uniform float pattern_rotation : hint_range(-6.28, 6.28) = 0.0;
uniform float pattern_detail : hint_range(0.5, 5.0) = 2.2;
uniform float surface_gloss : hint_range(0.0, 1.0) = 0.62;
uniform float motion_speed : hint_range(0.0, 3.0) = 1.0;
uniform vec2 pattern_offset = vec2(0.0);
uniform vec3 block_size = vec3(2.4, 0.6, 2.4);
uniform float tower_mode : hint_range(0.0, 1.0) = 0.0;
uniform vec3 tower_offset = vec3(0.0);
varying vec3 instance_tint;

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

vec3 lava_dark() {
	return vec3(0.22, 0.020, 0.015);
}

vec3 lava_red() {
	return vec3(0.72, 0.045, 0.018);
}

vec3 lava_orange() {
	return vec3(1.0, 0.30, 0.02);
}

vec3 lava_yellow() {
	return vec3(1.0, 0.88, 0.20);
}

float magma_crack(vec2 p) {
	float t = TIME * motion_speed;
	vec2 q = p * pattern_scale * 0.28;
	vec2 warp = vec2(fbm(q * 0.8 + vec2(t * 0.12, 0.0)), fbm(q * 0.8 - vec2(0.0, t * 0.10))) - 0.5;
	float field = fbm(q + warp * 1.8 + vec2(t * 0.10, -t * 0.07));
	float veins = fbm(q * 1.9 - warp * 1.1 - vec2(t * 0.06, t * 0.05));
	float heat = 0.5 + 0.5 * sin(t * 2.0 + (field + veins) * 7.0);
	return clamp(field * 0.62 + veins * 0.38 + heat * 0.12, 0.0, 1.0);
}

float magma_height(vec2 uv) {
	float heat = magma_crack(uv);
	float shift = 0.05 * sin(TIME * motion_speed * 1.6);
	float red = step(0.34 + shift, heat);
	float orange = step(0.58 + shift, heat);
	float yellow = step(0.78 + shift, heat);
	return clamp(0.34 + red * 0.18 + orange * 0.22 + yellow * 0.18, 0.0, 1.0);
}

vec3 magma_color(vec2 uv) {
	float heat = magma_crack(uv);
	float shift = 0.05 * sin(TIME * motion_speed * 1.6 + uv.x * 2.0);
	float red = step(0.34 + shift, heat);
	float orange = step(0.58 + shift, heat);
	float yellow = step(0.78 + shift, heat);
	vec3 base = lava_dark();
	base = mix(base, lava_red(), red);
	base = mix(base, lava_orange(), orange);
	base = mix(base, lava_yellow(), yellow);
	return clamp(base, vec3(0.0), vec3(1.0));
}

vec3 magma_emission(vec2 uv) {
	float heat = magma_crack(uv);
	float shift = 0.05 * sin(TIME * motion_speed * 1.6 + uv.y * 2.0);
	float red = step(0.34 + shift, heat);
	float orange = step(0.58 + shift, heat);
	float yellow = step(0.78 + shift, heat);
	float strength = clamp(pattern_strength, 0.0, 1.0);
	return (lava_red() * red * 0.26 + lava_orange() * orange * 0.46 + lava_yellow() * yellow * 0.72) * strength;
}

float magma_roughness(vec2 uv) {
	float heat = magma_crack(uv);
	float flow = step(0.58, heat) + step(0.78, heat);
	return clamp(mix(0.94, 0.22, clamp(flow, 0.0, 1.0)) + 0.06 * sin(TIME * motion_speed * 1.6 + heat * 7.0), 0.14, 0.98);
}

float tower_pattern(vec2 p) {
	p = p * max(pattern_scale, 1.0) * 0.23;
	float field = fbm(p * 1.9 + vec2(TIME * motion_speed * 0.20, 0.0));
	float fissure = 1.0 - smoothstep(0.045, 0.18, abs(field - 0.50));
	return clamp(fissure * (0.80 + 0.30 * sin(TIME * motion_speed * 1.8 + field * 8.0)), 0.0, 1.0);
}

vec3 tower_finish(vec3 base, vec2 uv) {
	float mode = clamp(tower_mode, 0.0, 1.0);
	if (mode <= 0.001) {
		return base;
	}
	float motif = tower_pattern(uv);
	float shift = 0.05 * sin(TIME * motion_speed * 1.6);
	float red = step(0.30 + shift, motif);
	float orange = step(0.56 + shift, motif);
	float yellow = step(0.76 + shift, motif);
	vec3 surface = lava_dark();
	surface = mix(surface, lava_red(), red);
	surface = mix(surface, lava_orange(), orange);
	surface = mix(surface, lava_yellow(), yellow);
	return mix(base, surface, 0.90 * mode);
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

void vertex() {
	instance_tint = COLOR.rgb;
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
	float h = magma_height(uv);
	float eps = 0.020 + detail * 0.004;
	float hx = magma_height(uv + vec2(eps, 0.0)) - magma_height(uv - vec2(eps, 0.0));
	float hy = magma_height(uv + vec2(0.0, eps)) - magma_height(uv - vec2(0.0, eps));
	vec3 up = vec3(0.0, 1.0, 0.0);
	if (abs(n.y) > 0.92) {
		up = vec3(0.0, 0.0, 1.0);
	}
	vec3 t = normalize(cross(up, n));
	vec3 b = normalize(cross(n, t));
	vec3 bumped = normalize(n - (t * hx + b * hy) * (0.18 + detail * 0.10));
	vec3 base = magma_color(uv);

	vec3 extents = abs(local_pos) / max(block_size * 0.5, vec3(0.001));
	float edge = max(max(extents.x, extents.y), extents.z);
	float bevel = smoothstep(0.62, 0.93, edge);
	float rim = smoothstep(0.88, 1.0, edge);
	base = mix(base, detail_color, rim * 0.14);
	base = mix(base, accent_color, rim * 0.10);

	NORMAL = normalize((VIEW_MATRIX * vec4(bumped, 0.0)).xyz);
	AO = clamp(0.78 + h * 0.18 - rim * 0.08, 0.62, 1.0);
	base = tower_finish(base, tuv);
	ALBEDO = clamp(base * instance_tint, vec3(0.0), vec3(1.0));
	ROUGHNESS = clamp(mix(0.62, 0.26, gloss) + magma_roughness(uv) * 0.18 + bevel * 0.03, 0.12, 0.94);
	METALLIC = 0.0;
	EMISSION = magma_emission(uv);
	float tower_surface_mode = clamp(tower_mode, 0.0, 1.0);
	if (tower_surface_mode > 0.001) {
		float tower_motif = tower_pattern(tuv);
		float tower_eps = 0.018 * max(pattern_detail, 1.0);
		float tower_dx = tower_pattern(tuv + vec2(tower_eps, 0.0)) - tower_pattern(tuv - vec2(tower_eps, 0.0));
		float tower_dy = tower_pattern(tuv + vec2(0.0, tower_eps)) - tower_pattern(tuv - vec2(0.0, tower_eps));
		vec3 tower_bumped = normalize(n - (t * tower_dx + b * tower_dy) * 0.42);
		ALBEDO = mix(ALBEDO, mix(ALBEDO * 0.72, tower_finish(ALBEDO, tuv), 0.46), tower_surface_mode);
		NORMAL = normalize((VIEW_MATRIX * vec4(mix(bumped, tower_bumped, tower_surface_mode), 0.0)).xyz);
		AO = clamp(mix(AO, 0.58 + tower_motif * 0.36, tower_surface_mode), 0.0, 1.0);
		ROUGHNESS = clamp(mix(ROUGHNESS, mix(0.86, 0.48, tower_motif), tower_surface_mode), 0.05, 0.98);
		METALLIC = clamp(mix(METALLIC, mix(0.12, 0.42, tower_motif), tower_surface_mode), 0.0, 0.55);
		EMISSION = mix(EMISSION, tower_finish(vec3(0.0), tuv) * (0.30 + 0.42 * (0.5 + 0.5 * sin(TIME * motion_speed * 1.6))), tower_surface_mode);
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
