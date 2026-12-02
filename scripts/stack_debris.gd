# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 跳跃堆塔项目作者
# 本程序为自由软件：可依据 AGPL-3.0 再分发与修改；详见 LICENSE。
# 代码由 opencode/big-pickle 生成；项目实际开始开发时间：2026-11-27 00:46（本地时间）。
class_name StackDebris
extends Node3D

const FADE_SECONDS: float = 0.55
const HOLD_SECONDS: float = 0.0
const GRAVITY: float = 9.0
const DEBRIS_FADE_SHADER: Shader = preload("res://assets/shaders/debris_fade.gdshader")

var block_factory: Node3D
var shared_mesh: BoxMesh = null
var pieces: Array[Node3D] = []
var piece_pool: Array[Node3D] = []
var material_pool: Array[ShaderMaterial] = []


func setup(factory: Node3D) -> void:
	block_factory = factory
	shared_mesh = BoxMesh.new()
	shared_mesh.size = Vector3.ONE
	_warmup_shader()


func _make_shader_material(color: Color) -> ShaderMaterial:
	var shader_mat: ShaderMaterial = null
	if material_pool.size() > 0:
		shader_mat = material_pool.pop_back()
	if shader_mat == null:
		shader_mat = ShaderMaterial.new()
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


func make_material(color: Color, _size: Vector3) -> Material:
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


func _acquire_root() -> Node3D:
	if piece_pool.size() > 0:
		return piece_pool.pop_back()
	var root := Node3D.new()
	for i in range(2):
		var body := MeshInstance3D.new()
		body.name = "DebrisBody%d" % i
		body.mesh = shared_mesh
		body.visible = false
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
	var root := _acquire_root()
	add_child(root)
	root.global_position = Vector3(landing.x, center.y, landing.z)
	var mats: Array[Material] = []
	var sign_x: float = 1.0 if landing.x > center.x else -1.0
	var sign_z: float = 1.0 if landing.z > center.z else -1.0
	var body_x := root.get_child(0) as MeshInstance3D
	var body_z := root.get_child(1) as MeshInstance3D
	body_x.visible = false
	body_z.visible = false
	if dx > threshold:
		var size_x := Vector3(dx, block_height, top_size.z)
		var mat_x := make_material(color, size_x)
		mats.append(mat_x)
		body_x.material_override = mat_x
		body_x.scale = size_x * 0.97
		body_x.position = Vector3(sign_x * (top_size.x * 0.5 - dx * 0.5), 0.0, 0.0)
		body_x.visible = true
	if dz > threshold:
		var size_z := Vector3(overlap_x, block_height, dz)
		var mat_z := make_material(color, size_z)
		mats.append(mat_z)
		body_z.material_override = mat_z
		body_z.scale = size_z * 0.97
		body_z.position = Vector3(-sign_x * dx * 0.5, 0.0, sign_z * (top_size.z * 0.5 - dz * 0.5))
		body_z.visible = true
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
			_recycle_piece(piece)
			pieces.remove_at(i)


func clear() -> void:
	for piece in pieces:
		if is_instance_valid(piece):
			_recycle_piece(piece)
	pieces.clear()


func _recycle_piece(piece: Node3D) -> void:
	piece.visible = false
	for child in piece.get_children():
		child.visible = false
	var mats: Array[Material] = piece.get_meta("materials")
	for mat in mats:
		if mat is ShaderMaterial and material_pool.size() < 64:
			material_pool.append(mat)
	piece.set_meta("materials", [])
	if piece.get_parent() != null:
		piece.get_parent().remove_child(piece)
	if piece_pool.size() < 32:
		piece_pool.append(piece)
	else:
		piece.free()
