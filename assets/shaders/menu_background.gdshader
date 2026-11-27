// SPDX-License-Identifier: AGPL-3.0-only
// Copyright (C) 2026 跳跃堆塔项目作者
// 本程序为自由软件：可依据 AGPL-3.0 再分发与修改；详见 LICENSE。
// 代码由 opencode/big-pickle 生成；项目实际开始开发时间：2026-11-27 00:46（本地时间）。
// 版权所有 © 2026 跳跃堆塔项目作者。保留所有权利。
// 项目实际开始开发时间：2026-11-27 00:46（本地时间）。
// 未经书面许可禁止商用、再分发、改编或提取素材；详见 LICENSE 与 assets/ASSET_LICENSE.md。
shader_type canvas_item;
render_mode blend_mix;

uniform float speed : hint_range(0.0, 2.0) = 0.32;
uniform vec4 base_color : source_color = vec4(0.95, 0.96, 0.95, 1.0);
uniform vec4 gradient_bottom : source_color = vec4(0.88, 0.90, 0.90, 1.0);
uniform vec4 paper_color : source_color = vec4(1.0, 1.0, 0.99, 0.3);
uniform vec4 mint_color : source_color = vec4(0.36, 0.64, 0.61, 0.2);
uniform vec4 ink_color : source_color = vec4(0.16, 0.19, 0.2, 0.07);
uniform float softness : hint_range(0.001, 0.05) = 0.006;

float rounded_box(vec2 point, vec2 half_size, float radius) {
	vec2 q = abs(point) - half_size + vec2(radius);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
}

void fragment() {
	vec2 uv = UV;
	float t = TIME * speed;
	vec3 color = mix(base_color.rgb, gradient_bottom.rgb, clamp(UV.y, 0.0, 1.0));

	float grid = 1.0 - smoothstep(0.0, 0.002, abs(fract(uv.y * 6.0) - 0.5));
	color = mix(color, ink_color.rgb, grid * ink_color.a);

	for (int i = 0; i < 5; i++) {
		float f = float(i);
		vec2 center = vec2(
			mix(0.12, 0.88, fract(f * 0.618034 + 0.11 * sin(t + f))),
			mix(0.12, 0.88, fract(f * 0.271 + t * 0.06))
		);
		center += vec2(sin(t * (0.5 + f * 0.07) + f) * 0.035, cos(t * (0.4 + f * 0.05) + f) * 0.045);
		vec2 half_size = vec2(0.09 + 0.07 * fract(f * 0.37), 0.012 + 0.012 * fract(f * 0.73));
		float rotation = sin(t * 0.25 + f * 1.1) * 0.16;
		float c = cos(rotation);
		float s = sin(rotation);
		vec2 delta = uv - center;
		vec2 local = vec2(c * delta.x - s * delta.y, s * delta.x + c * delta.y);
		float d = rounded_box(local, half_size, 0.01);
		float mask = 1.0 - smoothstep(0.0, softness, d);
		vec4 tint = mix(paper_color, mint_color, fract(f * 0.41));
		color = mix(color, tint.rgb, mask * tint.a);
	}

	float vignette = 1.0 - smoothstep(0.25, 1.15, length((uv - 0.5) * vec2(1.0, 0.85)));
	color *= mix(0.97, 1.0, vignette);
	COLOR = vec4(color, 1.0);
}
