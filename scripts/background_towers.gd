# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 跳跃堆塔项目作者
# 本程序为自由软件：可依据 AGPL-3.0 再分发与修改；详见 LICENSE。
# 代码由 opencode/big-pickle 生成；项目实际开始开发时间：2026-11-27 00:46（本地时间）。
extends Node3D

const BLANK_SHADER_PATH := "res://assets/shaders/skins/blank.gdshader"
const FOG_SHADER_PATH := "res://assets/shaders/background_fog.gdshader"
const TOWER_SCALE: float = 0.42
const BLOCK_SHRINK: float = 0.97
const MAX_BACKGROUND_BLOCKS: int = 80
const GROUND_Y: float = -0.75
const BACKGROUND_BASE_WIDTH: float = 1.55
const BACKGROUND_BASE_HEIGHT: float = 0.75
const TOWER_VIEW_SLOTS: Array[Vector3] = [
	Vector3(0.0, 0.0, 13.5),
	Vector3(-3.1, 0.0, 14.2),
	Vector3(3.1, 0.0, 14.2),
	Vector3(-1.55, 0.0, 16.2),
	Vector3(1.55, 0.0, 16.2),
]
const FOG_HEIGHTS: Array[float] = [2.6, 2.4, 2.5, 2.3, 2.4]
const FOG_SIZES: Array[Vector2] = [
	Vector2(9.0, 9.0),
	Vector2(8.0, 8.0),
	Vector2(8.0, 8.0),
	Vector2(8.0, 8.0),
	Vector2(8.0, 8.0),
]
const FOG_ALPHAS: Array[float] = [0.30, 0.26, 0.26, 0.24, 0.24]
const FOG_SCALES: Array[float] = [2.2, 3.1, 2.6, 2.8, 3.3]
const FOG_SPEEDS: Array[float] = [0.018, 0.026, 0.022, 0.03, 0.024]
const FOG_DEPTH_OFFSETS: Array[float] = [1.2, 1.4, 1.3, 1.5, 1.4]

var _mesh: BoxMesh
var _material: Material
var _base_material: Material
var _towers: Array[MultiMeshInstance3D] = []
var _bases: Array[MultiMeshInstance3D] = []
var _fog_layers: Array[MeshInstance3D] = []
var _outline_reference: int = 1
var active_slot_count: int = TOWER_VIEW_SLOTS.size()


func _ready() -> void:
	_mesh = BoxMesh.new()
	_mesh.size = Vector3.ONE
	_material = _make_blank_material()
	_base_material = _make_base_material()


func setup(records: Node) -> void:
	clear()
	if records == null:
		return
	var runs := _collect_runs(records)
	var bases := _build_bases(mini(runs.size(), active_slot_count))
	if bases != null:
		add_child(bases)
		_bases.append(bases)
	for i in range(runs.size()):
		var tower := _build_tower(runs[i], i)
		if tower == null:
			continue
		add_child(tower)
		_towers.append(tower)
	_build_fog()
	_refresh_placement()
	set_enabled(true)


func set_quality_slots(count: int) -> void:
	active_slot_count = clampi(count, 0, TOWER_VIEW_SLOTS.size())
	_refresh_placement()


func clear() -> void:
	for tower in _towers:
		tower.queue_free()
	_towers.clear()
	for base in _bases:
		base.queue_free()
	_bases.clear()
	for layer in _fog_layers:
		layer.queue_free()
	_fog_layers.clear()


func set_enabled(enabled: bool) -> void:
	visible = enabled


func _process(_delta: float) -> void:
	if not visible:
		return
	_refresh_placement()


func _collect_runs(records: Node) -> Array:
	var result: Array = []
	var best: Dictionary = records.call("get_best_run")
	var best_id := String(best.get("run_id", ""))
	if not best.is_empty():
		result.append(best)
	var seen: Dictionary = {}
	if not best_id.is_empty():
		seen[best_id] = true
	var run_list: Variant = records.call("get_runs")
	if not (run_list is Array):
		return result
	for entry in run_list:
		if result.size() >= 5:
			break
		if not (entry is Dictionary):
			continue
		var run: Dictionary = entry
		var run_id := String(run.get("run_id", ""))
		if run_id.is_empty() or seen.has(run_id):
			continue
		seen[run_id] = true
		result.append(run)
	return result


func _build_tower(run: Dictionary, slot: int) -> MultiMeshInstance3D:
	if _mesh == null:
		_mesh = BoxMesh.new()
		_mesh.size = Vector3.ONE
	var block_list: Variant = run.get("final_blocks", [])
	if not (block_list is Array) or (block_list as Array).is_empty():
		block_list = run.get("blocks", [])
	if not (block_list is Array):
		return null
	var blocks: Array = block_list
	if blocks.is_empty():
		return null
	var base_value: Variant = run.get("tower_base_transform", {})
	var base_dict: Dictionary = {}
	if base_value is Dictionary:
		base_dict = base_value
	var base_origin := _vec3_from(base_dict.get("origin", {}))
	var count := mini(blocks.size(), MAX_BACKGROUND_BLOCKS)
	var multimesh := MultiMesh.new()
	multimesh.mesh = _mesh
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.instance_count = count
	var transforms: Array[Transform3D] = []
	var lowest_bottom: float = 1000000.0
	for i in range(count):
		var entry: Variant = blocks[i]
		if not (entry is Dictionary):
			transforms.append(Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
			continue
		var block: Dictionary = entry
		var local_position := _vec3_from(block.get("position", {})) - base_origin
		var block_size := _vec3_from(block.get("scale", {}))
		if block_size.x <= 0.01 or block_size.y <= 0.01 or block_size.z <= 0.01:
			block_size = Vector3(2.4, 0.6, 2.4)
		var rotation_euler := _vec3_from(block.get("rotation", {}))
		var block_basis := Basis.from_euler(rotation_euler)
		block_basis = block_basis.scaled(block_size * BLOCK_SHRINK * TOWER_SCALE)
		var origin := local_position * TOWER_SCALE
		transforms.append(Transform3D(block_basis, origin))
		var half_height: float = block_size.y * BLOCK_SHRINK * TOWER_SCALE * 0.5
		lowest_bottom = minf(lowest_bottom, origin.y - half_height)
	var ground_shift: float = 0.0
	if lowest_bottom < 999999.0:
		ground_shift = -lowest_bottom
	for i in range(count):
		var instance_transform: Transform3D = transforms[i]
		instance_transform.origin.y += ground_shift
		multimesh.set_instance_transform(i, instance_transform)
	var instance := MultiMeshInstance3D.new()
	instance.name = "BestRunTower" if slot == 0 else "RecentRunTower%d" % slot
	instance.multimesh = multimesh
	instance.material_override = _material
	instance.material_overlay = _make_outline_material()
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.set_meta("tower_slot", slot)
	return instance


func _make_blank_material() -> Material:
	var shader := load(BLANK_SHADER_PATH) as Shader
	if shader == null:
		var fallback := StandardMaterial3D.new()
		fallback.albedo_color = Color(0.94, 0.95, 0.93)
		fallback.roughness = 0.9
		return fallback
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("color_a", Color(0.97, 0.97, 0.95))
	mat.set_shader_parameter("color_b", Color(0.88, 0.92, 0.89))
	mat.set_shader_parameter("accent_color", Color(0.18, 0.22, 0.22))
	mat.set_shader_parameter("detail_color", Color(0.72, 0.80, 0.78))
	mat.set_shader_parameter("pattern_scale", 5.0)
	mat.set_shader_parameter("pattern_strength", 0.18)
	mat.set_shader_parameter("pattern_rotation", 0.0)
	mat.set_shader_parameter("pattern_detail", 1.2)
	mat.set_shader_parameter("surface_gloss", 0.32)
	mat.set_shader_parameter("pattern_offset", Vector2.ZERO)
	mat.set_shader_parameter("block_size", Vector3(2.4, 0.6, 2.4))
	return mat


func _make_base_material() -> Material:
	if _material == null:
		var fallback := StandardMaterial3D.new()
		fallback.albedo_color = Color(0.72, 0.76, 0.74)
		fallback.roughness = 0.9
		return fallback
	var mat: Material = _material.duplicate()
	if mat is ShaderMaterial:
		var shader_mat := mat as ShaderMaterial
		shader_mat.set_shader_parameter("color_a", Color(0.74, 0.78, 0.76))
		shader_mat.set_shader_parameter("color_b", Color(0.62, 0.67, 0.65))
		shader_mat.set_shader_parameter("accent_color", Color(0.28, 0.32, 0.31))
		shader_mat.set_shader_parameter("detail_color", Color(0.54, 0.60, 0.58))
		shader_mat.set_shader_parameter("pattern_strength", 0.08)
		shader_mat.set_shader_parameter("surface_gloss", 0.2)
	elif mat is StandardMaterial3D:
		var std := mat as StandardMaterial3D
		std.albedo_color = Color(0.72, 0.76, 0.74)
		std.roughness = 0.9
	return mat


func _make_outline_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.16, 0.19, 0.2, 0.0)
	mat.stencil_mode = BaseMaterial3D.STENCIL_MODE_OUTLINE
	mat.stencil_color = Color(0.16, 0.19, 0.2, 1)
	mat.stencil_outline_thickness = 0.012
	_outline_reference = _outline_reference % 200 + 1
	mat.stencil_reference = _outline_reference
	return mat


func _build_fog() -> void:
	for i in range(TOWER_VIEW_SLOTS.size()):
		var quad := QuadMesh.new()
		quad.size = FOG_SIZES[i]
		var layer := MeshInstance3D.new()
		layer.name = "BackgroundFog%d" % i
		layer.mesh = quad
		layer.material_override = _make_fog_material(FOG_ALPHAS[i], FOG_SCALES[i], FOG_SPEEDS[i])
		layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		layer.set_meta("fog_slot", i)
		add_child(layer)
		_fog_layers.append(layer)


func _current_fog_color() -> Color:
	var manager := get_node_or_null("/root/SkinManager")
	if manager != null and bool(manager.call("is_night_mode")):
		var palette: Dictionary = manager.call("get_night_scene_palette")
		var night_color: Color = palette.get("fog_light_color", Color(0.10, 0.16, 0.20, 1.0))
		return night_color
	return Color(0.78, 0.84, 0.82, 1.0)


func _make_fog_material(alpha: float, fog_scale: float, speed: float) -> Material:
	var fog_color := _current_fog_color()
	var shader := load(FOG_SHADER_PATH) as Shader
	if shader == null:
		var fallback := StandardMaterial3D.new()
		fallback.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fallback.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fallback.albedo_color = Color(fog_color.r, fog_color.g, fog_color.b, alpha * 0.6)
		return fallback
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("fog_color", fog_color)
	mat.set_shader_parameter("fog_alpha", alpha)
	mat.set_shader_parameter("noise_scale", fog_scale)
	mat.set_shader_parameter("flow_speed", speed)
	return mat


func _refresh_placement() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	for tower in _towers:
		var slot := int(tower.get_meta("tower_slot", 0))
		tower.visible = slot < active_slot_count
		tower.global_position = _slot_world_position(slot, camera)
	for base in _bases:
		_place_bases(base, camera)
	for layer in _fog_layers:
		var slot := int(layer.get_meta("fog_slot", 0))
		layer.visible = slot < active_slot_count
		_place_fog(layer, slot, camera)


func _camera_right_on_ground(camera: Camera3D) -> Vector3:
	var right := camera.global_transform.basis.x
	right.y = 0.0
	if right.length_squared() < 0.0001:
		return Vector3.RIGHT
	return right.normalized()


func _camera_forward_on_ground(camera: Camera3D) -> Vector3:
	var forward := -camera.global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.0001:
		return Vector3.FORWARD
	return forward.normalized()


func _slot_world_position(slot: int, camera: Camera3D) -> Vector3:
	var layout: Vector3 = TOWER_VIEW_SLOTS[slot % TOWER_VIEW_SLOTS.size()]
	var right := _camera_right_on_ground(camera)
	var forward := _camera_forward_on_ground(camera)
	return right * layout.x + forward * layout.z


func _place_bases(base: MultiMeshInstance3D, camera: Camera3D) -> void:
	if base.multimesh == null:
		return
	var full_count := int(base.get_meta("full_instance_count", base.multimesh.instance_count))
	base.set_meta("full_instance_count", full_count)
	var count := mini(full_count, active_slot_count)
	base.multimesh.instance_count = count
	var base_basis := Basis().scaled(Vector3(BACKGROUND_BASE_WIDTH, BACKGROUND_BASE_HEIGHT, BACKGROUND_BASE_WIDTH))
	for i in range(count):
		var origin := to_local(_slot_world_position(i, camera))
		var center_offset := GROUND_Y + BACKGROUND_BASE_HEIGHT * 0.5
		base.multimesh.set_instance_transform(i, Transform3D(base_basis, origin + Vector3(0.0, center_offset, 0.0)))


func _place_fog(layer: MeshInstance3D, slot: int, camera: Camera3D) -> void:
	var index := slot % TOWER_VIEW_SLOTS.size()
	var layout: Vector3 = TOWER_VIEW_SLOTS[index]
	var right := _camera_right_on_ground(camera)
	var forward := _camera_forward_on_ground(camera)
	var fog_depth: float = layout.z - FOG_DEPTH_OFFSETS[index]
	var world_pos := right * layout.x + forward * fog_depth
	world_pos.y = GROUND_Y + FOG_HEIGHTS[index]
	layer.global_position = world_pos
	layer.transform.basis = camera.global_transform.basis


func _build_bases(count: int) -> MultiMeshInstance3D:
	if count <= 0 or _mesh == null:
		return null
	var multimesh := MultiMesh.new()
	multimesh.mesh = _mesh
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.instance_count = count
	var base_basis := Basis().scaled(Vector3(BACKGROUND_BASE_WIDTH, BACKGROUND_BASE_HEIGHT, BACKGROUND_BASE_WIDTH))
	var center_offset := GROUND_Y + BACKGROUND_BASE_HEIGHT * 0.5
	for i in range(count):
		multimesh.set_instance_transform(i, Transform3D(base_basis, Vector3(0.0, center_offset, 0.0)))
	var instance := MultiMeshInstance3D.new()
	instance.name = "BackgroundTowerBases"
	instance.multimesh = multimesh
	instance.material_override = _base_material
	instance.material_overlay = _make_outline_material()
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance


func _vec3_from(value: Variant) -> Vector3:
	if not (value is Dictionary):
		return Vector3.ZERO
	var data: Dictionary = value
	return Vector3(float(data.get("x", 0.0)), float(data.get("y", 0.0)), float(data.get("z", 0.0)))
