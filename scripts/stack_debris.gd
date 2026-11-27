# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 跳跃堆塔项目作者
# 本程序为自由软件：可依据 AGPL-3.0 再分发与修改；详见 LICENSE。
# 代码由 opencode/big-pickle 生成；项目实际开始开发时间：2026-11-27 00:46（本地时间）。
# 版权所有 © 2026 跳跃堆塔项目作者。保留所有权利。
# 项目实际开始开发时间：2026-11-27 00:46（本地时间）。
# 未经书面许可禁止商用、再分发、改编或提取素材；详见 LICENSE 与 assets/ASSET_LICENSE.md。
class_name StackDebris
extends Node3D

const FADE_SECONDS: float = 0.55
const HOLD_SECONDS: float = 0.0
const GRAVITY: float = 9.0
const DEBRIS_FADE_SHADER: Shader = preload("res://assets/shaders/debris_fade.gdshader")

var block_factory: Node3D
var shared_mesh: BoxMesh = null
var pieces: Array[Node3D] = []


func setup(factory: Node3D) -> void:
	block_factory = factory
	shared_mesh = BoxMesh.new()
	shared_mesh.size = Vector3.ONE
	_warmup_shader()


func _make_shader_material(color: Color) -> ShaderMaterial:
	var shader_mat := ShaderMaterial.new()
	shader_mat.shader = DEBRIS_FADE_SHADER
	var solid := Color(color.r, color.g, color.b, 1.0)
	shader_mat.set_shader_parameter("tint_color", solid.lightened(0.08))
	shader_mat.set_shader_parameter("shade_color", solid.darkened(0.18))
	shader_mat.set_shader_parameter("debris_alpha", 1.0)
	shader_mat.set_shader_parameter("surface_gloss", 0.35)
	return shader_mat


func _warmup_shader() -> void:
	var mat := _make_shader_material(Color.WHITE)
	mat.set_shader_parameter("debris_alpha", 0.01)
	var warm := MeshInstance3D.new()
	warm.name = "DebrisShaderWarmup"
	warm.mesh = shared_mesh
	warm.material_override = mat
	warm.scale = Vector3(0.0005, 0.0005, 0.0005)
	add_child(warm)
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(warm):
		warm.queue_free()


func make_material(color: Color, size: Vector3) -> Material:
	if DEBRIS_FADE_SHADER != null:
		return _make_shader_material(color)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, 1.0)
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.roughness = 0.38
	mat.metallic = 0.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	mat.stencil_mode = BaseMaterial3D.STENCIL_MODE_DISABLED
	mat.next_pass = null
	return mat


func make_part(size: Vector3, mat: Material) -> Node3D:
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	body.mesh = shared_mesh
	body.material_override = mat
	body.scale = size * 0.97
	root.add_child(body)
	return root


func register(root: Node3D, mats: Array[Material]) -> void:
	root.set_meta("materials", mats)
	root.set_meta("velocity", Vector3.ZERO)
	root.set_meta("spin", Vector3.ZERO)
	root.set_meta("life", 0.0)
	root.set_meta("duration", FADE_SECONDS)
	root.set_meta("fade_started", false)
	pieces.append(root)


func spawn(landing: Vector3, center: Vector3, dx: float, dz: float, overlap_x: float, color: Color, top_size: Vector3, block_height: float) -> void:
	var threshold: float = 0.01
	if dx <= threshold and dz <= threshold:
		return
	var root := Node3D.new()
	add_child(root)
	root.global_position = Vector3(landing.x, center.y, landing.z)
	var mats: Array[Material] = []
	var sign_x: float = 1.0 if landing.x > center.x else -1.0
	var sign_z: float = 1.0 if landing.z > center.z else -1.0
	if dx > threshold:
		var size_x := Vector3(dx, block_height, top_size.z)
		var mat_x := make_material(color, size_x)
		mats.append(mat_x)
		var part_x := make_part(size_x, mat_x)
		part_x.position = Vector3(sign_x * (top_size.x * 0.5 - dx * 0.5), 0.0, 0.0)
		root.add_child(part_x)
	if dz > threshold:
		var size_z := Vector3(overlap_x, block_height, dz)
		var mat_z := make_material(color, size_z)
		mats.append(mat_z)
		var part_z := make_part(size_z, mat_z)
		part_z.position = Vector3(-sign_x * dx * 0.5, 0.0, sign_z * (top_size.z * 0.5 - dz * 0.5))
		root.add_child(part_z)
	register(root, mats)


func set_material_alpha(mat: Material, alpha: float) -> void:
	if mat is StandardMaterial3D:
		var std := mat as StandardMaterial3D
		var c := std.albedo_color
		c.a = alpha
		std.albedo_color = c
	elif mat is ShaderMaterial:
		var shader := mat as ShaderMaterial
		if shader.shader == null:
			return
		shader.set_shader_parameter("debris_alpha", alpha)


func tick(delta: float) -> void:
	for i in range(pieces.size() - 1, -1, -1):
		var piece := pieces[i]
		if not is_instance_valid(piece):
			pieces.remove_at(i)
			continue
		var velocity: Vector3 = piece.get_meta("velocity")
		velocity.y -= GRAVITY * delta
		piece.global_position += velocity * delta
		piece.set_meta("velocity", velocity)
		var life: float = piece.get_meta("life") + delta
		piece.set_meta("life", life)
		var mats: Array[Material] = piece.get_meta("materials")
		var fade_started: bool = piece.get_meta("fade_started")
		if life >= HOLD_SECONDS:
			if not fade_started:
				for mat in mats:
					if mat is StandardMaterial3D:
						var std := mat as StandardMaterial3D
						std.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				fade_started = true
			var alpha: float = 1.0 - clampf((life - HOLD_SECONDS) / FADE_SECONDS, 0.0, 1.0)
			for mat in mats:
				set_material_alpha(mat, alpha)
			piece.set_meta("fade_started", fade_started)
		if life >= HOLD_SECONDS + FADE_SECONDS:
			piece.queue_free()
			pieces.remove_at(i)


func clear() -> void:
	for piece in pieces:
		if is_instance_valid(piece):
			piece.queue_free()
	pieces.clear()
