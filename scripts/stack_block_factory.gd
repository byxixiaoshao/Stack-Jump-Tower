# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 跳跃堆塔项目作者
# 本程序为自由软件：可依据 AGPL-3.0 再分发与修改；详见 LICENSE。
# 代码由 opencode/big-pickle 生成；项目实际开始开发时间：2026-11-27 00:46（本地时间）。
class_name StackBlockFactory
extends Node3D

const FALLBACK_SHADER_PATH := "res://assets/shaders/skins/blank.gdshader"
const FALLBACK_SKIN_DIR := "_blank"
const SKIN_MANAGER_NAME := "SkinManager"
const PART_KINDS: Array[String] = ["base", "block", "tower_block"]
const DYNAMIC_SKIN_IDS := ["aurora", "magma", "galaxy"]

@export var follow_skin_manager: bool = true
@export_range(0.5, 20.0, 0.1) var pattern_scale: float = 6.0
@export_range(0.0, 1.0, 0.01) var pattern_strength: float = 0.7
@export_range(-3.14, 3.14, 0.01) var pattern_rotation: float = 0.0
@export_range(0.2, 8.0, 0.05) var pattern_detail: float = 2.0
@export_range(0.0, 1.0, 0.01) var surface_gloss: float = 0.5
@export_range(0.0, 3.0, 0.01) var motion_speed: float = 1.0
@export var randomize_pattern_offset: bool = true
@export var pattern_offset: Vector2 = Vector2.ZERO
@export var base_tint: Color = Color(1, 1, 1, 1)
@export var pattern_color: Color = Color(0.36, 0.64, 0.61, 1)
@export var accent_color: Color = Color(0.16, 0.19, 0.2, 1)
var shader_detail_multiplier: float = 1.0

var active_skin: Dictionary = {}
var active_skin_id: String = ""
var part_scenes: Dictionary = {}
var scene_material_cache: Dictionary = {}
var shared_materials: Dictionary = {}
var mesh_variants: Dictionary = {}
var cheap_material: StandardMaterial3D = null
var ior: float = 1.0
var refraction_strength: float = 0.0
var outline_reference: int = 1
var config_version: int = 0


func _skin_manager() -> Node:
	var loop := Engine.get_main_loop() as SceneTree
	if loop != null:
		return loop.root.get_node_or_null(NodePath(SKIN_MANAGER_NAME))
	return null


func _ready() -> void:
	if not follow_skin_manager:
		return
	var manager := _skin_manager()
	if manager == null:
		return
	manager.connect("skin_changed", Callable(self, "apply_skin_id"))
	apply_skin(manager.call("get_current_skin"))


func apply_skin_id(skin_id: String) -> void:
	var manager := _skin_manager()
	if manager == null:
		return
	apply_skin(manager.call("get_skin", skin_id))


func apply_skin(skin: Dictionary) -> void:
	if OS.has_feature("web"):
		var manager := _skin_manager()
		skin = manager.call("get_skin", "") if manager != null else {}
	if skin.is_empty():
		return
	active_skin = skin.duplicate(true)
	active_skin_id = String(skin.get("id", ""))
	ior = float(skin.get("ior", 1.0))
	refraction_strength = float(skin.get("refraction_strength", 0.0))
	pattern_scale = float(skin.get("pattern_scale", pattern_scale))
	pattern_strength = float(skin.get("pattern_strength", pattern_strength))
	pattern_rotation = float(skin.get("pattern_rotation", pattern_rotation))
	pattern_detail = float(skin.get("pattern_detail", pattern_detail))
	surface_gloss = float(skin.get("surface_gloss", surface_gloss))
	motion_speed = float(skin.get("motion_speed", motion_speed))
	base_tint = skin.get("base_tint", base_tint)
	pattern_color = skin.get("pattern_color", pattern_color)
	accent_color = skin.get("accent_color", accent_color)
	part_scenes.clear()
	scene_material_cache.clear()
	shared_materials.clear()
	mesh_variants.clear()
	config_version += 1
	var manager := _skin_manager()
	for part_name in PART_KINDS:
		var packed: PackedScene = null
		if manager != null:
			packed = manager.call("load_skin_scene", active_skin_id, part_name) as PackedScene
		if packed == null:
			packed = ResourceLoader.load(_scene_path_for(active_skin_id, part_name)) as PackedScene
		if packed == null:
			packed = ResourceLoader.load(_scene_path_for("", part_name)) as PackedScene
		part_scenes[part_name] = packed


func _scene_path_for(skin_id: String, part_name: String) -> String:
	var dir := FALLBACK_SKIN_DIR if skin_id.is_empty() else skin_id
	return "res://scenes/skins/" + dir + "/" + part_name + ".tscn"


func setup() -> void:
	if randomize_pattern_offset:
		pattern_offset = Vector2(randf_range(-100.0, 100.0), randf_range(-100.0, 100.0))


func set_quality_detail(multiplier: float) -> void:
	var next := clampf(multiplier, 0.25, 1.0)
	if next != shader_detail_multiplier:
		shader_detail_multiplier = next
		config_version += 1


func configure_existing_material(mat: ShaderMaterial, color: Color, size: Vector3, part_name: String, tower_offset: Vector3 = Vector3.ZERO) -> void:
	if mat == null:
		return
	_configure_material(mat, color, size, part_name, tower_offset)


func collect_meshes(node: Node, result: Array[MeshInstance3D]) -> void:
	_collect_meshes(node, result)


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
	return make_material(color, size, "tower_block")


func _part_kind(kind: String) -> String:
	if kind == "base":
		return "base"
	if kind == "tower" or kind == "tower_block":
		return "tower_block"
	return "block"


func _tint_for(part_name: String) -> float:
	if part_name == "base":
		return 0.72
	if part_name == "tower_block":
		return 0.88
	return 1.10


func _pattern_tint_for(part_name: String) -> float:
	if part_name == "base":
		return 0.78
	if part_name == "tower_block":
		return 1.0
	return 1.08


func load_part_scene(part_name: String) -> PackedScene:
	var cached: Variant = part_scenes.get(part_name, null)
	if cached is PackedScene:
		return cached
	var packed := ResourceLoader.load(_scene_path_for(active_skin_id, part_name)) as PackedScene
	if packed == null:
		packed = ResourceLoader.load(_scene_path_for("", part_name)) as PackedScene
	part_scenes[part_name] = packed
	return packed


func _collect_meshes(node: Node, result: Array[MeshInstance3D]) -> void:
	var mesh := node as MeshInstance3D
	if mesh != null:
		result.append(mesh)
	for child in node.get_children():
		_collect_meshes(child, result)


func _scene_material(part_name: String) -> ShaderMaterial:
	if scene_material_cache.has(part_name):
		return scene_material_cache[part_name]
	var packed := load_part_scene(part_name)
	var source: ShaderMaterial = _fallback_material()
	if packed != null:
		var root := packed.instantiate()
		var meshes: Array[MeshInstance3D] = []
		_collect_meshes(root, meshes)
		for mesh in meshes:
			var mat := mesh.material_override as ShaderMaterial
			if mat != null:
				source = mat
				break
		root.free()
	scene_material_cache[part_name] = source
	return source


func _fallback_material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load(FALLBACK_SHADER_PATH) as Shader
	return mat


func _set_shader_param(mat: ShaderMaterial, key: String, value: Variant) -> void:
	var cache_key := "cached_%d_%s" % [config_version, key]
	if mat.has_meta(cache_key) and mat.get_meta(cache_key) == value:
		return
	mat.set_meta(cache_key, value)
	mat.set_shader_parameter(key, value)


func set_material_tower_offset(mat: ShaderMaterial, offset: Vector3) -> void:
	if mat == null:
		return
	_set_shader_param(mat, "tower_offset", offset)


func _configure_material(mat: ShaderMaterial, color: Color, size: Vector3, part_name: String, tower_offset: Vector3) -> void:
	var tower := part_name == "tower_block"
	var tint_scale := _tint_for(part_name)
	var pattern_tint_scale := _pattern_tint_for(part_name)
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
	_set_shader_param(mat, "color_a", tinted)
	_set_shader_param(mat, "color_b", variant_pattern)
	_set_shader_param(mat, "accent_color", accent_color)
	_set_shader_param(mat, "detail_color", variant_pattern)
	_set_shader_param(mat, "pattern_scale", pattern_scale)
	_set_shader_param(mat, "pattern_strength", clampf(pattern_strength * shader_detail_multiplier, 0.0, 1.0))
	_set_shader_param(mat, "pattern_rotation", pattern_rotation)
	_set_shader_param(mat, "pattern_detail", maxf(pattern_detail * shader_detail_multiplier, 0.5))
	_set_shader_param(mat, "surface_gloss", clampf(surface_gloss, 0.0, 1.0))
	if DYNAMIC_SKIN_IDS.has(active_skin_id):
		_set_shader_param(mat, "motion_speed", motion_speed)
	_set_shader_param(mat, "pattern_offset", pattern_offset)
	_set_shader_param(mat, "block_size", size)
	_set_shader_param(mat, "tower_mode", 1.0 if tower else 0.0)
	_set_shader_param(mat, "tower_offset", tower_offset)
	var uses_refraction_uniforms := active_skin_id == "mint" and mat.shader != null and mat.shader.resource_path == "res://assets/shaders/skins/mint.gdshader"
	if uses_refraction_uniforms:
		_set_shader_param(mat, "ior", ior)
		_set_shader_param(mat, "refraction_strength", refraction_strength)


func get_cheap_material() -> Material:
	if cheap_material == null:
		cheap_material = StandardMaterial3D.new()
		cheap_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		cheap_material.vertex_color_use_as_albedo = true
		cheap_material.albedo_color = Color(1, 1, 1, 1)
	return cheap_material


func get_tinted_mesh(source: Mesh, color: Color, part_name: String) -> Mesh:
	if source == null:
		return null
	var tint_scale := _tint_for(part_name)
	var tint := Color(
		clampf(color.r * base_tint.r * tint_scale, 0.0, 1.0),
		clampf(color.g * base_tint.g * tint_scale, 0.0, 1.0),
		clampf(color.b * base_tint.b * tint_scale, 0.0, 1.0),
		1.0
	)
	var key := "%d_%d_%s" % [source.get_instance_id(), tint.to_rgba32(), part_name]
	var cached: Variant = mesh_variants.get(key, null)
	if cached is Mesh:
		return cached
	var variant := ArrayMesh.new()
	var tool := MeshDataTool.new()
	for surface_index in range(source.get_surface_count()):
		if tool.create_from_surface(source, surface_index) != OK:
			continue
		for vertex_index in range(tool.get_vertex_count()):
			tool.set_vertex_color(vertex_index, tint)
		tool.commit_to_surface(variant)
	if variant.get_surface_count() == 0:
		return source
	mesh_variants[key] = variant
	return variant


func get_shared_material(part_name: String) -> ShaderMaterial:
	var cached: Variant = shared_materials.get(part_name, null)
	if cached is ShaderMaterial:
		return cached
	var mat := make_material(Color(1, 1, 1, 1), Vector3.ONE, part_name)
	shared_materials[part_name] = mat
	return mat


func make_material(color: Color, size: Vector3, kind: String = "block") -> ShaderMaterial:
	var part_name := _part_kind(kind)
	var source := _scene_material(part_name)
	var mat := source.duplicate(true) as ShaderMaterial
	if mat == null:
		mat = _fallback_material()
	_configure_material(mat, color, size, part_name, Vector3.ZERO)
	return mat


func instantiate_part(part_name: String, color: Color, size: Vector3, tower_offset: Vector3 = Vector3.ZERO) -> Node3D:
	var packed := load_part_scene(part_name)
	var root: Node3D = null
	if packed != null:
		root = packed.instantiate() as Node3D
	if root == null:
		root = Node3D.new()
	root.scale = size * 0.97
	var body := root.get_node_or_null("Body") as MeshInstance3D
	if body != null:
		if body.mesh != null:
			body.set_meta("source_mesh", body.mesh)
		if not OS.has_feature("web"):
			var source := body.material_override as ShaderMaterial
			if source != null:
				var mat := source.duplicate(true) as ShaderMaterial
				if mat != null:
					_configure_material(mat, color, size, part_name, tower_offset)
					body.material_override = mat
	root.set_meta("block_size", size)
	root.set_meta("block_color", color)
	root.set_meta("block_index", -1)
	return root
