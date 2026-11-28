# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 跳跃堆塔项目作者
# 本程序为自由软件：可依据 AGPL-3.0 再分发与修改；详见 LICENSE。
# 代码由 opencode/big-pickle 生成；项目实际开始开发时间：2026-11-27 00:46（本地时间）。
class_name StackBlockFactory
extends Node3D

const FALLBACK_SHADER_PATH := "res://assets/shaders/skins/blank.gdshader"

@export var follow_skin_manager: bool = true
@export_range(0.5, 20.0, 0.1) var pattern_scale: float = 6.0
@export_range(0.0, 1.0, 0.01) var pattern_strength: float = 0.7
@export_range(-3.14, 3.14, 0.01) var pattern_rotation: float = 0.0
@export_range(0.2, 8.0, 0.05) var pattern_detail: float = 2.0
@export_range(0.0, 1.0, 0.01) var surface_gloss: float = 0.5
@export_range(0.0, 1.0, 0.01) var skin_opacity: float = 1.0
@export var randomize_pattern_offset: bool = true
@export var pattern_offset: Vector2 = Vector2.ZERO
@export var base_tint: Color = Color(1, 1, 1, 1)
@export var pattern_color: Color = Color(0.36, 0.64, 0.61, 1)
@export var accent_color: Color = Color(0.16, 0.19, 0.2, 1)
var shader_detail_multiplier: float = 1.0

var active_shader: Shader
var active_shader_path: String = FALLBACK_SHADER_PATH
var active_skin_id: String = ""
var ior: float = 1.0
var refraction_strength: float = 0.0
var outline_reference: int = 1


func _ready() -> void:
	if not follow_skin_manager:
		return
	var manager := get_node_or_null("/root/SkinManager")
	if manager == null:
		return
	manager.connect("skin_changed", Callable(self, "apply_skin_id"))
	apply_skin(manager.call("get_current_skin"))


func apply_skin_id(skin_id: String) -> void:
	var manager := get_node_or_null("/root/SkinManager")
	if manager == null:
		return
	apply_skin(manager.call("get_skin", skin_id))


func apply_skin(skin: Dictionary) -> void:
	if skin.is_empty():
		return
	active_skin_id = String(skin.get("id", ""))
	active_shader_path = String(skin.get("shader_path", FALLBACK_SHADER_PATH))
	active_shader = _load_shader(active_shader_path)
	skin_opacity = float(skin.get("opacity", 1.0))
	ior = float(skin.get("ior", 1.0))
	refraction_strength = float(skin.get("refraction_strength", 0.0))
	pattern_scale = float(skin.get("pattern_scale", pattern_scale))
	pattern_strength = float(skin.get("pattern_strength", pattern_strength))
	pattern_rotation = float(skin.get("pattern_rotation", pattern_rotation))
	pattern_detail = float(skin.get("pattern_detail", pattern_detail))
	surface_gloss = float(skin.get("surface_gloss", surface_gloss))
	base_tint = skin.get("base_tint", base_tint)
	pattern_color = skin.get("pattern_color", pattern_color)
	accent_color = skin.get("accent_color", accent_color)


func _load_shader(path: String) -> Shader:
	var shader := load(path) as Shader
	if shader != null:
		return shader
	if path != FALLBACK_SHADER_PATH:
		shader = load(FALLBACK_SHADER_PATH) as Shader
	return shader


func setup() -> void:
	if randomize_pattern_offset:
		pattern_offset = Vector2(randf_range(-100.0, 100.0), randf_range(-100.0, 100.0))


func set_quality_detail(multiplier: float) -> void:
	shader_detail_multiplier = clampf(multiplier, 0.25, 1.0)


func make_outline_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(accent_color.r, accent_color.g, accent_color.b, 0.0)
	mat.stencil_mode = BaseMaterial3D.STENCIL_MODE_OUTLINE
	mat.stencil_color = Color.BLACK
	mat.stencil_outline_thickness = 0.018
	outline_reference = outline_reference % 200 + 1
	mat.stencil_reference = outline_reference
	return mat


func make_base_material(color: Color, size: Vector3) -> ShaderMaterial:
	return make_material(color, size, "base")


func make_block_material(color: Color, size: Vector3) -> ShaderMaterial:
	return make_material(color, size, "block")


func make_tower_material(color: Color, size: Vector3) -> ShaderMaterial:
	return make_material(color, size, "tower")


func make_material(color: Color, size: Vector3, kind: String = "block") -> ShaderMaterial:
	var shader := active_shader
	if shader == null:
		shader = _load_shader(active_shader_path)
	var uses_refraction_uniforms := active_skin_id == "mint" and shader != null and shader.resource_path == "res://assets/shaders/skins/mint.gdshader"
	var tower := kind == "tower"
	var base := kind == "base"
	var tint_scale := 0.72 if base else (0.88 if tower else 1.10)
	var pattern_scale_value := 0.32 if base else (1.0 if tower else 0.68)
	var gloss_scale := 0.55 if base else (1.0 if tower else 0.82)
	var pattern_tint_scale := 0.78 if base else (1.0 if tower else 1.08)
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var tinted := Color(
		clampf(color.r * base_tint.r * tint_scale, 0.0, 1.0),
		clampf(color.g * base_tint.g * tint_scale, 0.0, 1.0),
		clampf(color.b * base_tint.b * tint_scale, 0.0, 1.0),
		clampf(color.a * base_tint.a, 0.0, 1.0)
	)
	var variant_pattern := Color(
		clampf(pattern_color.r * pattern_tint_scale, 0.0, 1.0),
		clampf(pattern_color.g * pattern_tint_scale, 0.0, 1.0),
		clampf(pattern_color.b * pattern_tint_scale, 0.0, 1.0),
		pattern_color.a
	)
	mat.set_shader_parameter("color_a", tinted)
	mat.set_shader_parameter("color_b", variant_pattern)
	mat.set_shader_parameter("accent_color", accent_color)
	mat.set_shader_parameter("detail_color", variant_pattern)
	mat.set_shader_parameter("pattern_scale", pattern_scale)
	mat.set_shader_parameter("pattern_strength", pattern_strength * pattern_scale_value * shader_detail_multiplier)
	mat.set_shader_parameter("pattern_rotation", pattern_rotation)
	mat.set_shader_parameter("pattern_detail", maxf(pattern_detail * shader_detail_multiplier, 0.5))
	mat.set_shader_parameter("surface_gloss", clampf(surface_gloss * gloss_scale, 0.0, 1.0))
	mat.set_shader_parameter("pattern_offset", pattern_offset)
	mat.set_shader_parameter("block_size", size)
	mat.set_shader_parameter("tower_mode", 1.0 if tower else 0.0)
	mat.set_shader_parameter("tower_offset", Vector3.ZERO)
	if uses_refraction_uniforms:
		mat.set_shader_parameter("skin_alpha", skin_opacity)
		mat.set_shader_parameter("ior", ior)
		mat.set_shader_parameter("refraction_strength", refraction_strength)
	return mat
