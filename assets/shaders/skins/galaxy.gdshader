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

float galaxy_star(vec2 p) {
	float t = TIME * motion_speed;
	float density = pattern_detail * 1.25;
	vec2 cell = floor(p * density);
	vec2 local = p * density - cell - 0.5;
	float rnd = hash21(cell);
	float phase = hash21(cell + 19.7);
	float twinkle = 0.55 + 0.45 * sin(t * (1.8 + phase * 2.4) + rnd * 6.2831);
	float core = 1.0 - smoothstep(0.06, 0.20, length(local));
	float halo = 1.0 - smoothstep(0.14, 0.34, length(local));
	float rays = (1.0 - smoothstep(0.01, 0.05, abs(local.x))) + (1.0 - smoothstep(0.01, 0.05, abs(local.y)));
	rays *= (1.0 - smoothstep(0.18, 0.36, length(local))) * step(0.90, rnd);
	float star = (core + halo * 0.28 + rays * 0.35) * step(0.48, rnd) * twinkle;
	return clamp(star, 0.0, 1.6);
}

float galaxy_nebula(vec2 p) {
	float t = TIME * motion_speed;
	vec2 flow = vec2(t * 0.09, t * 0.05);
	float cloud = fbm(p * pattern_scale * 0.30 + flow);
	float core = fbm(p * pattern_scale * 0.16 - flow * 0.6);
	return clamp(cloud * 0.62 + core * 0.48, 0.0, 1.0);
}

float galaxy_height(vec2 uv) {
	float nebulosity = galaxy_nebula(uv);
	float star = galaxy_star(uv);
	return clamp(0.30 + nebulosity * 0.24 + star * 0.40, 0.0, 1.0);
}

vec3 galaxy_color(vec2 uv) {
	float nebulosity = galaxy_nebula(uv);
	float star = galaxy_star(uv);
	float strength = clamp(pattern_strength, 0.0, 1.0);
	vec3 night = color_a * 0.38;
	vec3 nebula_tint = mix(color_a * 1.65, accent_color, smoothstep(0.52, 0.94, nebulosity) * 0.78);
	vec3 base = mix(night, nebula_tint, nebulosity * 0.92);
	base = mix(base, detail_color * 1.20, clamp(star, 0.0, 1.0) * strength);
	return clamp(base, vec3(0.0), vec3(1.0));
}

vec3 galaxy_emission(vec2 uv) {
	float star = galaxy_star(uv);
	float nebulosity = galaxy_nebula(uv);
	float strength = clamp(pattern_strength, 0.0, 1.0);
	float flare = 0.55 + 0.55 * sin(TIME * motion_speed * 2.6 + nebulosity * 5.0);
	return detail_color * star * flare * strength + accent_color * nebulosity * 0.10 * strength;
}

float galaxy_roughness(vec2 uv) {
	float nebulosity = galaxy_nebula(uv);
	return clamp(0.30 + (1.0 - nebulosity) * 0.36 + 0.10 * sin(TIME * motion_speed * 1.0 + nebulosity * 7.0), 0.16, 0.92);
}

float tower_pattern(vec2 p) {
	p = p * max(pattern_scale, 1.0) * 0.23;
	float nebula = fbm(p * 1.7 + vec2(TIME * motion_speed * 0.08, 0.0));
	float star_cell = hash21(floor(p * 7.0 + TIME * motion_speed * 0.12));
	float stardust = smoothstep(0.62, 0.94, star_cell) * (0.55 + 0.45 * sin(TIME * motion_speed * 2.4 + star_cell * 6.0));
	return clamp(nebula * 0.42 + stardust, 0.0, 1.0);
}

vec3 tower_finish(vec3 base, vec2 uv) {
	float mode = clamp(tower_mode, 0.0, 1.0);
	if (mode <= 0.001) {
		return base;
	}
	float motif = tower_pattern(uv);
	float nebula = smoothstep(0.18, 0.68, motif);
	float star = smoothstep(0.72, 0.98, motif);
	vec3 night = color_a * 0.30;
	vec3 surface = mix(night, accent_color, nebula * 0.76);
	surface = mix(surface, detail_color, star);
	return mix(base, surface, 0.88 * mode);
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
	float h = galaxy_height(uv);
	float eps = 0.020 + detail * 0.004;
	float hx = galaxy_height(uv + vec2(eps, 0.0)) - galaxy_height(uv - vec2(eps, 0.0));
	float hy = galaxy_height(uv + vec2(0.0, eps)) - galaxy_height(uv - vec2(0.0, eps));
	vec3 up = vec3(0.0, 1.0, 0.0);
	if (abs(n.y) > 0.92) {
		up = vec3(0.0, 0.0, 1.0);
	}
	vec3 t = normalize(cross(up, n));
	vec3 b = normalize(cross(n, t));
	vec3 bumped = normalize(n - (t * hx + b * hy) * (0.18 + detail * 0.10));
	vec3 base = galaxy_color(uv);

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
	ROUGHNESS = clamp(mix(0.62, 0.26, gloss) + galaxy_roughness(uv) * 0.18 + bevel * 0.03, 0.12, 0.94);
	METALLIC = 0.0;
	EMISSION = galaxy_emission(uv);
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
