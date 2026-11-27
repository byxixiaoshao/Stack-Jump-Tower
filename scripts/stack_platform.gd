# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 跳跃堆塔项目作者
# 本程序为自由软件：可依据 AGPL-3.0 再分发与修改；详见 LICENSE。
# 代码由 opencode/big-pickle 生成；项目实际开始开发时间：2026-11-27 00:46（本地时间）。
# 版权所有 © 2026 跳跃堆塔项目作者。保留所有权利。
# 项目实际开始开发时间：2026-11-27 00:46（本地时间）。
# 未经书面许可禁止商用、再分发、改编或提取素材；详见 LICENSE 与 assets/ASSET_LICENSE.md。
class_name StackPlatform
extends Node3D

const MOVE_SECONDS: float = 0.85
const FADE_SECONDS: float = 0.70

@onready var body: MeshInstance3D = $PlatformBody

var base_offset: Vector3 = Vector3.ZERO
var target_position: Vector3 = Vector3.ZERO
var move_from: Vector3 = Vector3.ZERO
var move_goal: Vector3 = Vector3.ZERO
var move_elapsed: float = 0.0
var moving: bool = false
var fade_meshes: Array[MeshInstance3D] = []
var fade_originals: Array[Material] = []
var fade_copies: Array[Material] = []
var fade_visibles: Array[bool] = []
var fade_time: float = 0.0
var fading: bool = false


func setup_visual(body_mat: Material, outline_mat: Material = null) -> void:
	body.material_override = body_mat
	body.material_overlay = outline_mat
	body.scale = Vector3.ONE * 0.97


func setup(origin: Vector3) -> void:
	base_offset = global_position - origin
	target_position = global_position
	move_from = global_position
	move_goal = global_position
	move_elapsed = 0.0
	moving = false


func get_axis() -> Vector2:
	var axis := Vector2(base_offset.x, base_offset.z)
	if axis.length_squared() < 0.0001:
		return Vector2(0.0, -1.0)
	return axis.normalized()


func get_base_distance() -> float:
	return Vector2(base_offset.x, base_offset.z).length()


func reset_position(origin: Vector3) -> void:
	restore_materials()
	global_position = origin + base_offset
	target_position = global_position
	move_from = global_position
	move_goal = global_position
	move_elapsed = 0.0
	moving = false


func set_target(top_center: Vector3, radial_jitter: float) -> void:
	var axis := get_axis()
	var distance: float = maxf(0.8, get_base_distance() + radial_jitter)
	target_position = Vector3(
		top_center.x + axis.x * distance,
		top_center.y,
		top_center.z + axis.y * distance
	)


func tick(delta: float, _top_center: Vector3) -> void:
	if target_position.distance_squared_to(move_goal) > 0.000001:
		move_from = global_position
		move_goal = target_position
		move_elapsed = 0.0
		moving = true
	if moving:
		move_elapsed += delta
		var t: float = clampf(move_elapsed / MOVE_SECONDS, 0.0, 1.0)
		global_position = move_from.lerp(move_goal, smooth_curve(t))
		if t >= 1.0:
			moving = false
	if fading:
		tick_fade(delta)


func smooth_curve(t: float) -> float:
	var u: float = 1.0 - t
	return 1.0 - u * u * u * u * u


func begin_fade() -> void:
	restore_materials()
	fade_time = 0.0
	fading = true
	add_fade_mesh(body)


func add_fade_mesh(mesh: MeshInstance3D) -> void:
	if mesh == null or mesh.material_override == null:
		return
	var original: Material = mesh.material_override
	var copy: Material = original.duplicate()
	if copy is StandardMaterial3D:
		var std := copy as StandardMaterial3D
		std.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if std.next_pass != null:
			std.next_pass = std.next_pass.duplicate()
	fade_meshes.append(mesh)
	fade_originals.append(original)
	fade_copies.append(copy)
	fade_visibles.append(mesh.visible)
	mesh.material_override = copy


func set_material_alpha(mat: Material, alpha: float, depth: int = 0) -> void:
	if depth > 4:
		return
	if mat is StandardMaterial3D:
		var std := mat as StandardMaterial3D
		var c := std.albedo_color
		c.a = alpha
		std.albedo_color = c
		if std.next_pass != null:
			set_material_alpha(std.next_pass, alpha, depth + 1)


func tick_fade(delta: float) -> void:
	if not fading:
		return
	fade_time += delta
	var alpha: float = 1.0 - clampf(fade_time / FADE_SECONDS, 0.0, 1.0)
	for mat in fade_copies:
		set_material_alpha(mat, alpha)
	if fade_time >= FADE_SECONDS:
		for mesh in fade_meshes:
			if is_instance_valid(mesh):
				mesh.visible = false
		fading = false


func restore_materials() -> void:
	for i in range(fade_meshes.size()):
		var mesh := fade_meshes[i]
		if is_instance_valid(mesh):
			mesh.material_override = fade_originals[i]
			mesh.visible = fade_visibles[i]
	fade_meshes.clear()
	fade_originals.clear()
	fade_copies.clear()
	fade_visibles.clear()
	fade_time = 0.0
	fading = false
