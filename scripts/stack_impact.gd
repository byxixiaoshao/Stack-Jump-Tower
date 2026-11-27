# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 跳跃堆塔项目作者
# 本程序为自由软件：可依据 AGPL-3.0 再分发与修改；详见 LICENSE。
# 代码由 opencode/big-pickle 生成；项目实际开始开发时间：2026-11-27 00:46（本地时间）。
# 版权所有 © 2026 跳跃堆塔项目作者。保留所有权利。
# 项目实际开始开发时间：2026-11-27 00:46（本地时间）。
# 未经书面许可禁止商用、再分发、改编或提取素材；详见 LICENSE 与 assets/ASSET_LICENSE.md。
extends Node3D

const EFFECT_SECONDS: float = 0.38

const IMPACT_SHADER_CODE := "shader_type spatial;\nrender_mode unshaded, blend_add, depth_draw_never, cull_disabled;\n\nuniform vec4 glow_color : source_color = vec4(1.0);\nuniform float progress : hint_range(0.0, 1.0) = 0.0;\nuniform float strength : hint_range(0.0, 1.0) = 1.0;\n\nvoid fragment() {\n\tvec2 centered = UV * 2.0 - 1.0;\n\tfloat d = length(centered);\n\tfloat soft = 1.0 - smoothstep(0.18, 1.0, d);\n\tfloat wave = 1.0 - smoothstep(0.0, 0.16, abs(d - progress));\n\tfloat angle = atan(centered.y, centered.x);\n\tfloat spokes = smoothstep(0.92, 1.0, sin(angle * 10.0 + progress * 5.0) * 0.5 + 0.5);\n\tfloat alpha = soft * 0.22 + wave * 0.78 + spokes * soft * 0.16;\n\talpha *= 1.0 - progress;\n\tALBEDO = glow_color.rgb;\n\tALPHA = alpha * glow_color.a * (0.6 + strength * 0.4);\n}\n"

var shader: Shader
var effects: Array[MeshInstance3D] = []


func spawn(effect_position: Vector3, color: Color, strong: bool, footprint: Vector2 = Vector2.ONE) -> void:
	var plane_mesh := PlaneMesh.new()
	plane_mesh.size = Vector2.ONE
	var plane := MeshInstance3D.new()
	plane.mesh = plane_mesh
	plane.material_override = make_effect_material(color, strong)
	add_child(plane)
	plane.position = effect_position + Vector3(0.0, 0.012, 0.0)
	var safe_footprint := Vector2(maxf(footprint.x, 0.12), maxf(footprint.y, 0.12))
	plane.set_meta("footprint", safe_footprint)
	plane.set_meta("life", 0.0)
	plane.scale = Vector3(safe_footprint.x * 0.45, 1.0, safe_footprint.y * 0.45)
	effects.append(plane)


func get_shader() -> Shader:
	if shader == null:
		shader = Shader.new()
		shader.code = IMPACT_SHADER_CODE
	return shader


func make_effect_material(color: Color, strong: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = get_shader()
	mat.set_shader_parameter("glow_color", Color(color.r, color.g, color.b, 0.95 if strong else 0.72))
	mat.set_shader_parameter("progress", 0.0)
	mat.set_shader_parameter("strength", 1.0 if strong else 0.55)
	return mat


func tick(delta: float) -> void:
	for i in range(effects.size() - 1, -1, -1):
		var effect := effects[i]
		if not is_instance_valid(effect):
			effects.remove_at(i)
			continue
		var life: float = float(effect.get_meta("life")) + delta
		effect.set_meta("life", life)
		var t: float = clampf(life / EFFECT_SECONDS, 0.0, 1.0)
		var eased: float = 1.0 - pow(1.0 - t, 3.0)
		var footprint: Vector2 = effect.get_meta("footprint")
		var scale_value: float = lerpf(0.45, 1.45, eased)
		effect.scale = Vector3(footprint.x * scale_value, 1.0, footprint.y * scale_value)
		var mat := effect.material_override as ShaderMaterial
		if mat != null:
			mat.set_shader_parameter("progress", t)
		if t >= 1.0:
			effect.queue_free()
			effects.remove_at(i)


func clear() -> void:
	for effect in effects:
		if is_instance_valid(effect):
			effect.queue_free()
	effects.clear()
