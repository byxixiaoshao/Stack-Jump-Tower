# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 跳跃堆塔项目作者
# 本程序为自由软件：可依据 AGPL-3.0 再分发与修改；详见 LICENSE。
# 代码由 opencode/big-pickle 生成；项目实际开始开发时间：2026-11-27 00:46（本地时间）。
extends Node

signal skin_changed(skin_id)
signal scene_mode_changed(mode: String)
signal debug_mode_changed

const CONFIG_PATH := "user://settings.cfg"
const CONFIG_SECTION := "skin"
const CONFIG_KEY := "current_id"
const CONFIG_VERSION_KEY := "version"
const CONFIG_VERSION := 2
const DEBUG_SECTION := "debug"
const DEBUG_KEY := "enabled"
const SKIN_SCENE_ROOT := "res://scenes/skins/"
const BLANK_SKIN_DIR := "_blank"
const SCENE_MODE_SECTION := "scene"
const SCENE_MODE_KEY := "mode"
const NIGHT_BACKGROUND_COLOR := Color(0.055, 0.075, 0.105, 1.0)
const NIGHT_AMBIENT_COLOR := Color(0.18, 0.25, 0.29, 1.0)
const NIGHT_FOG_COLOR := Color(0.10, 0.16, 0.20, 1.0)
const DAY_BACKGROUND_COLOR := Color(1.0, 1.0, 1.0, 1.0)
const DAY_AMBIENT_COLOR := Color(1.0, 1.0, 1.0, 1.0)
const DAY_FOG_COLOR := Color(0.9703807, 0.9703807, 0.9703807, 1.0)
const DAY_FLASH_COLOR := Color(1.0, 1.0, 1.0, 1.0)
const NIGHT_FLASH_COLOR := Color(0.0, 0.0, 0.0, 1.0)
const DAY_MENU_BACKGROUND := Color(1.0, 1.0, 1.0, 1.0)
const DAY_MENU_GRADIENT_BOTTOM := Color(0.78, 0.80, 0.80, 1.0)
const DAY_MENU_PAPER := Color(1.0, 1.0, 0.99, 0.3)
const DAY_MENU_MINT := Color(0.36, 0.64, 0.61, 0.2)
const DAY_MENU_INK := Color(0.16, 0.19, 0.2, 0.07)
const NIGHT_MENU_BACKGROUND := Color(0.045, 0.055, 0.065, 1.0)
const NIGHT_MENU_GRADIENT_BOTTOM := Color(0.16, 0.18, 0.19, 1.0)
const NIGHT_MENU_PAPER := Color(0.16, 0.24, 0.27, 0.30)
const NIGHT_MENU_MINT := Color(0.28, 0.58, 0.58, 0.24)
const NIGHT_MENU_INK := Color(0.70, 0.82, 0.80, 0.09)

var skins: Array[Dictionary] = []
var current_index: int = 0
var debug_mode: bool = false
var scene_mode: String = "day"
var transition_layer: CanvasLayer
var transition_curtain: ColorRect
var transition_busy: bool = false


func _ready() -> void:
	_build_transition_curtain()
	skins = [
		{
			"id": "",
			"shader_path": "res://assets/shaders/skins/blank.gdshader",
			"names": {"zh_CN": "空白", "en": "BLANK"},
			"use_pattern_shader": true,
			"palette": [
				Color(0.97, 0.97, 0.95), Color(0.93, 0.94, 0.92),
				Color(0.88, 0.90, 0.88), Color(0.82, 0.85, 0.84),
				Color(0.91, 0.93, 0.91), Color(0.36, 0.64, 0.61),
			],
			"pattern_scale": 5.0,
			"pattern_strength": 0.18,
			"pattern_rotation": 0.0,
			"pattern_detail": 1.2,
			"surface_gloss": 0.32,
			"opacity": 1.0,
			"base_tint": Color(1, 1, 1, 1),
			"pattern_color": Color(0.72, 0.80, 0.78),
			"accent_color": Color(0.18, 0.22, 0.22),
		},
		{
			"id": "paper",
			"shader_path": "res://assets/shaders/skins/paper.gdshader",
			"names": {"zh_CN": "宣纸", "en": "RICE PAPER"},
			"use_pattern_shader": true,
			"palette": [
				Color(0.99, 0.98, 0.94), Color(0.96, 0.95, 0.90),
				Color(0.92, 0.91, 0.85), Color(0.86, 0.87, 0.81),
				Color(0.94, 0.94, 0.89), Color(0.30, 0.50, 0.46),
			],
			"pattern_scale": 3.0,
			"pattern_strength": 0.34,
			"pattern_rotation": 0.12,
			"pattern_detail": 2.2,
			"surface_gloss": 0.25,
			"opacity": 1.0,
			"base_tint": Color(1, 1, 1, 1),
			"pattern_color": Color(0.72, 0.76, 0.68),
			"accent_color": Color(0.34, 0.32, 0.27),
		},
		{
			"id": "mint",
			"shader_path": "res://assets/shaders/skins/mint.gdshader",
			"names": {"zh_CN": "青瓷", "en": "CELADON"},
			"use_pattern_shader": true,
			"palette": [
				Color(0.74, 0.90, 0.82), Color(0.66, 0.86, 0.76),
				Color(0.56, 0.78, 0.67), Color(0.44, 0.68, 0.58),
				Color(0.62, 0.82, 0.72), Color(0.08, 0.30, 0.24),
			],
			"pattern_scale": 4.4,
			"pattern_strength": 0.72,
			"pattern_rotation": -0.08,
			"pattern_detail": 2.4,
			"surface_gloss": 0.38,
			"opacity": 1.0,
			"ior": 1.52,
			"refraction_strength": 0.32,
			"base_tint": Color(1, 1, 1, 1),
			"pattern_color": Color(0.10, 0.42, 0.34),
			"accent_color": Color(0.12, 0.34, 0.28),
		},
		{
			"id": "clay",
			"shader_path": "res://assets/shaders/skins/clay.gdshader",
			"names": {"zh_CN": "红砖", "en": "BRICK"},
			"use_pattern_shader": true,
			"palette": [
				Color(0.88, 0.55, 0.42), Color(0.82, 0.46, 0.34),
				Color(0.74, 0.38, 0.27), Color(0.65, 0.30, 0.21),
				Color(0.80, 0.44, 0.32), Color(0.94, 0.84, 0.70),
			],
			"pattern_scale": 3.2,
			"pattern_strength": 0.96,
			"pattern_rotation": 0.0,
			"pattern_detail": 2.0,
			"surface_gloss": 0.20,
			"opacity": 1.0,
			"base_tint": Color(1, 1, 1, 1),
			"pattern_color": Color(0.96, 0.86, 0.72),
			"accent_color": Color(0.36, 0.15, 0.10),
		},
		{
			"id": "slate",
			"shader_path": "res://assets/shaders/skins/slate.gdshader",
			"names": {"zh_CN": "板岩", "en": "SLATE"},
			"use_pattern_shader": true,
			"palette": [
				Color(0.48, 0.56, 0.61), Color(0.40, 0.48, 0.54),
				Color(0.33, 0.40, 0.47), Color(0.25, 0.31, 0.38),
				Color(0.38, 0.45, 0.51), Color(0.68, 0.86, 0.88),
			],
			"pattern_scale": 4.2,
			"pattern_strength": 0.58,
			"pattern_rotation": 0.0,
			"pattern_detail": 1.8,
			"surface_gloss": 0.36,
			"opacity": 1.0,
			"base_tint": Color(1, 1, 1, 1),
			"pattern_color": Color(0.66, 0.84, 0.86),
			"accent_color": Color(0.12, 0.17, 0.22),
		},
		{
			"id": "coral",
			"shader_path": "res://assets/shaders/skins/coral.gdshader",
			"names": {"zh_CN": "糖霜", "en": "ICING"},
			"use_pattern_shader": true,
			"palette": [
				Color(0.99, 0.76, 0.78), Color(0.96, 0.66, 0.72),
				Color(0.91, 0.56, 0.65), Color(0.84, 0.46, 0.57),
				Color(0.95, 0.64, 0.70), Color(0.94, 0.90, 0.98),
			],
			"pattern_scale": 3.8,
			"pattern_strength": 0.78,
			"pattern_rotation": -0.35,
			"pattern_detail": 1.6,
			"surface_gloss": 0.68,
			"opacity": 1.0,
			"base_tint": Color(1, 1, 1, 1),
			"pattern_color": Color(0.94, 0.90, 0.98),
			"accent_color": Color(0.52, 0.22, 0.34),
		},
		{
			"id": "berry",
			"shader_path": "res://assets/shaders/skins/berry.gdshader",
			"names": {"zh_CN": "莓果", "en": "BERRY"},
			"use_pattern_shader": true,
			"palette": [
				Color(0.72, 0.44, 0.68), Color(0.64, 0.35, 0.62),
				Color(0.55, 0.27, 0.55), Color(0.45, 0.20, 0.46),
				Color(0.62, 0.32, 0.60), Color(0.98, 0.78, 0.88),
			],
			"pattern_scale": 3.8,
			"pattern_strength": 0.92,
			"pattern_rotation": 0.18,
			"pattern_detail": 2.0,
			"surface_gloss": 0.52,
			"opacity": 1.0,
			"base_tint": Color(1, 1, 1, 1),
			"pattern_color": Color(0.98, 0.78, 0.88),
			"accent_color": Color(0.32, 0.10, 0.32),
		},
		{
			"id": "ocean",
			"shader_path": "res://assets/shaders/skins/ocean.gdshader",
			"names": {"zh_CN": "海浪", "en": "OCEAN"},
			"use_pattern_shader": true,
			"palette": [
				Color(0.38, 0.70, 0.88), Color(0.29, 0.61, 0.82),
				Color(0.21, 0.51, 0.74), Color(0.14, 0.40, 0.64),
				Color(0.27, 0.57, 0.79), Color(0.88, 0.97, 1.0),
			],
			"pattern_scale": 4.4,
			"pattern_strength": 0.96,
			"pattern_rotation": 0.0,
			"pattern_detail": 2.6,
			"surface_gloss": 0.78,
			"opacity": 1.0,
			"base_tint": Color(1, 1, 1, 1),
			"pattern_color": Color(0.86, 0.96, 1.0),
			"accent_color": Color(0.06, 0.22, 0.42),
		},
		{
			"id": "lemon",
			"shader_path": "res://assets/shaders/skins/lemon.gdshader",
			"names": {"zh_CN": "柠纹", "en": "LEMON"},
			"use_pattern_shader": true,
			"palette": [
				Color(0.99, 0.92, 0.50), Color(0.97, 0.85, 0.36),
				Color(0.92, 0.76, 0.24), Color(0.84, 0.64, 0.16),
				Color(0.95, 0.82, 0.30), Color(0.24, 0.26, 0.18),
			],
			"pattern_scale": 4.0,
			"pattern_strength": 0.84,
			"pattern_rotation": 0.22,
			"pattern_detail": 1.8,
			"surface_gloss": 0.58,
			"opacity": 1.0,
			"base_tint": Color(1, 1, 1, 1),
			"pattern_color": Color(0.24, 0.26, 0.18),
			"accent_color": Color(0.99, 0.99, 0.78),
		},
		{
			"id": "forest",
			"shader_path": "res://assets/shaders/skins/forest.gdshader",
			"names": {"zh_CN": "木纹", "en": "WOOD"},
			"use_pattern_shader": true,
			"palette": [
				Color(0.42, 0.60, 0.42), Color(0.34, 0.52, 0.35),
				Color(0.27, 0.43, 0.29), Color(0.20, 0.34, 0.23),
				Color(0.32, 0.49, 0.33), Color(0.72, 0.90, 0.52),
			],
			"pattern_scale": 3.8,
			"pattern_strength": 0.90,
			"pattern_rotation": 0.0,
			"pattern_detail": 2.8,
			"surface_gloss": 0.42,
			"opacity": 1.0,
			"base_tint": Color(1, 1, 1, 1),
			"pattern_color": Color(0.70, 0.88, 0.50),
			"accent_color": Color(0.12, 0.24, 0.16),
		},
		{
			"id": "midnight",
			"shader_path": "res://assets/shaders/skins/midnight.gdshader",
			"names": {"zh_CN": "电路", "en": "CIRCUIT"},
			"use_pattern_shader": true,
			"palette": [
				Color(0.12, 0.27, 0.22), Color(0.09, 0.21, 0.18),
				Color(0.06, 0.15, 0.13), Color(0.035, 0.09, 0.08),
				Color(0.09, 0.19, 0.17), Color(0.98, 0.78, 0.36),
			],
			"pattern_scale": 4.2,
			"pattern_strength": 0.96,
			"pattern_rotation": 0.0,
			"pattern_detail": 2.2,
			"surface_gloss": 0.80,
			"opacity": 1.0,
			"base_tint": Color(1, 1, 1, 1),
			"pattern_color": Color(0.38, 0.92, 0.86),
			"accent_color": Color(0.98, 0.78, 0.36),
		},
		{
			"id": "candy",
			"shader_path": "res://assets/shaders/skins/candy.gdshader",
			"names": {"zh_CN": "漩涡", "en": "SWIRL"},
			"use_pattern_shader": true,
			"palette": [
				Color(0.98, 0.78, 0.86), Color(0.94, 0.68, 0.80),
				Color(0.89, 0.58, 0.74), Color(0.82, 0.48, 0.66),
				Color(0.93, 0.64, 0.78), Color(0.62, 0.88, 0.98),
			],
			"pattern_scale": 4.2,
			"pattern_strength": 0.84,
			"pattern_rotation": 0.0,
			"pattern_detail": 1.9,
			"surface_gloss": 0.78,
			"opacity": 1.0,
			"base_tint": Color(1, 1, 1, 1),
			"pattern_color": Color(0.62, 0.88, 0.98),
			"accent_color": Color(0.38, 0.16, 0.46),
		},
		{
			"id": "sakura",
			"shader_path": "res://assets/shaders/skins/sakura.gdshader",
			"names": {"zh_CN": "花见", "en": "HANAMI"},
			"use_pattern_shader": true,
			"palette": [
				Color(0.98, 0.88, 0.92), Color(0.94, 0.58, 0.74),
				Color(0.78, 0.30, 0.56), Color(0.34, 0.10, 0.29),
				Color(1.0, 0.76, 0.84), Color(1.0, 0.92, 0.74),
			],
			"pattern_scale": 4.4,
			"pattern_strength": 0.76,
			"pattern_rotation": -0.16,
			"pattern_detail": 2.4,
			"surface_gloss": 0.62,
			"opacity": 1.0,
			"base_tint": Color(1, 1, 1, 1),
			"pattern_color": Color(1.0, 0.76, 0.84),
			"accent_color": Color(0.34, 0.10, 0.29),
		},
		{
			"id": "stellar",
			"shader_path": "res://assets/shaders/skins/stellar.gdshader",
			"names": {"zh_CN": "星穹", "en": "STARLIT"},
			"use_pattern_shader": true,
			"palette": [
				Color(0.08, 0.10, 0.26), Color(0.22, 0.26, 0.56),
				Color(0.34, 0.40, 0.74), Color(0.04, 0.05, 0.14),
				Color(0.14, 0.18, 0.40), Color(1.0, 0.84, 0.46),
			],
			"pattern_scale": 4.6,
			"pattern_strength": 0.84,
			"pattern_rotation": 0.22,
			"pattern_detail": 2.7,
			"surface_gloss": 0.74,
			"opacity": 1.0,
			"base_tint": Color(1, 1, 1, 1),
			"pattern_color": Color(0.46, 0.88, 1.0),
			"accent_color": Color(1.0, 0.84, 0.46),
		},
		{
			"id": "voltage",
			"shader_path": "res://assets/shaders/skins/voltage.gdshader",
			"names": {"zh_CN": "轰雷", "en": "THUNDER"},
			"use_pattern_shader": true,
			"palette": [
				Color(0.12, 0.06, 0.22), Color(0.36, 0.10, 0.44),
				Color(0.52, 0.16, 0.58), Color(0.06, 0.03, 0.14),
				Color(0.70, 0.24, 0.44), Color(0.66, 0.96, 1.0),
			],
			"pattern_scale": 4.8,
			"pattern_strength": 0.88,
			"pattern_rotation": -0.28,
			"pattern_detail": 3.0,
			"surface_gloss": 0.78,
			"opacity": 1.0,
			"base_tint": Color(1, 1, 1, 1),
			"pattern_color": Color(1.0, 0.38, 0.58),
			"accent_color": Color(0.66, 0.96, 1.0),
		},
		{
			"id": "aurora",
			"shader_path": "res://assets/shaders/skins/aurora.gdshader",
			"names": {"zh_CN": "极光", "en": "AURORA"},
			"use_pattern_shader": true,
			"palette": [
				Color(0.03, 0.10, 0.13), Color(0.05, 0.22, 0.22),
				Color(0.08, 0.34, 0.30), Color(0.12, 0.08, 0.28),
				Color(0.04, 0.18, 0.24), Color(0.48, 1.0, 0.78),
			],
			"pattern_scale": 4.6,
			"pattern_strength": 0.95,
			"pattern_rotation": 0.12,
			"pattern_detail": 2.6,
			"surface_gloss": 0.72,
			"opacity": 1.0,
			"motion_speed": 1.05,
			"base_tint": Color(1, 1, 1, 1),
			"pattern_color": Color(0.48, 1.0, 0.78),
			"accent_color": Color(0.05, 0.07, 0.20),
		},
		{
			"id": "magma",
			"shader_path": "res://assets/shaders/skins/magma.gdshader",
			"names": {"zh_CN": "熔岩", "en": "MAGMA"},
			"use_pattern_shader": true,
			"palette": [
				Color(0.22, 0.020, 0.015), Color(0.42, 0.030, 0.018),
				Color(0.72, 0.045, 0.018), Color(0.10, 0.008, 0.008),
				Color(0.55, 0.040, 0.015), Color(1.0, 0.88, 0.20),
			],
			"pattern_scale": 3.2,
			"pattern_strength": 1.0,
			"pattern_rotation": -0.16,
			"pattern_detail": 2.6,
			"surface_gloss": 0.34,
			"opacity": 1.0,
			"motion_speed": 0.85,
			"base_tint": Color(1, 1, 1, 1),
			"pattern_color": Color(1.0, 0.88, 0.20),
			"accent_color": Color(0.22, 0.02, 0.015),
		},
		{
			"id": "galaxy",
			"shader_path": "res://assets/shaders/skins/galaxy.gdshader",
			"names": {"zh_CN": "星河", "en": "GALAXY"},
			"use_pattern_shader": true,
			"palette": [
				Color(0.012, 0.016, 0.055), Color(0.02, 0.026, 0.09),
				Color(0.035, 0.04, 0.14), Color(0.008, 0.008, 0.03),
				Color(0.025, 0.03, 0.11), Color(0.92, 0.96, 1.0),
			],
			"pattern_scale": 4.0,
			"pattern_strength": 1.0,
			"pattern_rotation": 0.18,
			"pattern_detail": 3.2,
			"surface_gloss": 0.78,
			"opacity": 1.0,
			"motion_speed": 0.65,
			"base_tint": Color(1, 1, 1, 1),
			"pattern_color": Color(0.92, 0.96, 1.0),
			"accent_color": Color(0.62, 0.40, 0.98),
		},
	]
	load_debug_mode()
	load_current_skin()
	load_scene_mode()


func _build_transition_curtain() -> void:
	transition_layer = CanvasLayer.new()
	transition_layer.name = "TransitionLayer"
	transition_layer.layer = 200
	add_child(transition_layer)
	transition_curtain = ColorRect.new()
	transition_curtain.name = "Curtain"
	transition_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	transition_curtain.mouse_filter = Control.MOUSE_FILTER_STOP
	transition_curtain.visible = false
	transition_curtain.modulate.a = 0.0
	transition_layer.add_child(transition_curtain)


func _load_transition_scene_async(scene_path: String) -> PackedScene:
	return load(scene_path) as PackedScene


func flash_to_scene(scene_path: String) -> void:
	if transition_busy or transition_curtain == null:
		return
	transition_busy = true
	transition_curtain.color = get_transition_flash_color()
	transition_curtain.move_to_front()
	transition_curtain.visible = true
	transition_curtain.modulate.a = 0.0
	var cover_tween := create_tween()
	cover_tween.tween_property(transition_curtain, "modulate:a", 1.0, 0.16)
	await cover_tween.finished
	var packed := await _load_transition_scene_async(scene_path)
	if packed == null:
		transition_curtain.visible = false
		transition_busy = false
		return
	await swap_and_reveal(packed, scene_path)


func cover_to_scene(scene_path: String) -> void:
	if transition_busy or transition_curtain == null:
		return
	transition_busy = true
	transition_curtain.color = get_transition_flash_color()
	transition_curtain.move_to_front()
	transition_curtain.visible = true
	transition_curtain.modulate.a = 1.0
	var packed := await _load_transition_scene_async(scene_path)
	if packed == null:
		transition_curtain.visible = false
		transition_busy = false
		return
	await swap_and_reveal(packed, scene_path)


func swap_and_reveal(packed: PackedScene, scene_path: String = "") -> void:
	var prewarm := get_node_or_null("/root/ScenePrewarm")
	var instance: Node = null
	if prewarm != null:
		instance = prewarm.call("take_game_instance", scene_path) as Node
	if instance != null:
		_swap_to_instance(instance)
	else:
		get_tree().change_scene_to_packed(packed)
	await get_tree().process_frame
	await get_tree().process_frame
	var reveal_tween := create_tween()
	reveal_tween.tween_property(transition_curtain, "modulate:a", 0.0, 0.28)
	await reveal_tween.finished
	transition_curtain.visible = false
	transition_busy = false


func _swap_to_instance(instance: Node) -> void:
	var tree := get_tree()
	var current := tree.current_scene
	if instance.get_parent() != null:
		instance.get_parent().remove_child(instance)
	tree.root.add_child(instance)
	tree.current_scene = instance
	if current != null and current != instance:
		current.queue_free()


func get_current_skin() -> Dictionary:
	if skins.is_empty():
		return {}
	return skins[current_index]


func get_skin(skin_id: String) -> Dictionary:
	for skin in skins:
		if String(skin.get("id", "")) == skin_id:
			return skin
	return {}


func get_skin_scene_dir(skin_id: String) -> String:
	return BLANK_SKIN_DIR if skin_id.is_empty() else skin_id


func get_skin_scene_path(skin_id: String, part_name: String) -> String:
	return SKIN_SCENE_ROOT + get_skin_scene_dir(skin_id) + "/" + part_name + ".tscn"


func load_skin_scene(skin_id: String, part_name: String) -> PackedScene:
	var packed := ResourceLoader.load(get_skin_scene_path(skin_id, part_name)) as PackedScene
	if packed == null and not skin_id.is_empty():
		packed = ResourceLoader.load(get_skin_scene_path("", part_name)) as PackedScene
	return packed


func get_skin_id() -> String:
	return String(get_current_skin().get("id", ""))


func get_display_name(locale: String) -> String:
	return get_skin_display_name(get_skin_id(), locale)


func get_skin_display_name(skin_id: String, locale: String = "") -> String:
	var name_id := skin_id if not skin_id.is_empty() else "blank"
	var key := "skin.name." + name_id
	var translated := tr(key)
	if translated != key:
		return translated
	var names: Dictionary = get_skin(skin_id).get("names", {})
	var target: String = locale if not locale.is_empty() else String(TranslationServer.get_locale())
	return String(names.get(target, names.get("en", skin_id)))


func get_catalog() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for skin in skins:
		result.append(skin)
	return result


func get_block_palette() -> Array[Color]:
	var result: Array[Color] = []
	var skin_id := "" if OS.has_feature("web") else get_skin_id()
	var source: Array = get_skin(skin_id).get("palette", [])
	for color in source:
		result.append(color)
	return result


func get_skin_index(skin_id: String) -> int:
	for i in range(skins.size()):
		if String(skins[i].get("id", "")) == skin_id:
			return i
	return -1


func is_skin_valid(skin_id: String) -> bool:
	return get_skin_index(skin_id) >= 0


func is_debug_mode() -> bool:
	return debug_mode


func set_debug_mode(enabled: bool, persist: bool = true) -> void:
	if debug_mode == enabled:
		return
	debug_mode = enabled
	if persist:
		save_debug_mode()
	debug_mode_changed.emit()


func toggle_debug_mode() -> bool:
	set_debug_mode(not debug_mode)
	return debug_mode


func load_debug_mode() -> void:
	var config := ConfigFile.new()
	if config.load(CONFIG_PATH) == OK:
		debug_mode = bool(config.get_value(DEBUG_SECTION, DEBUG_KEY, false))


func save_debug_mode() -> void:
	var config := ConfigFile.new()
	config.load(CONFIG_PATH)
	config.set_value(DEBUG_SECTION, DEBUG_KEY, debug_mode)
	config.save(CONFIG_PATH)
	var platform := get_node_or_null("/root/OYPlayService")
	if platform != null:
		platform.call("notify_local_save")


func can_use_skin(skin_id: String) -> bool:
	if not (skin_id.is_empty() or is_skin_valid(skin_id)):
		return false
	var platform := get_node_or_null("/root/OYPlayService")
	if platform != null and platform.has_method("owns_skin"):
		return bool(platform.call("owns_skin", skin_id))
	return true


func save_progress() -> void:
	var config := ConfigFile.new()
	config.load(CONFIG_PATH)
	config.set_value(CONFIG_SECTION, CONFIG_VERSION_KEY, CONFIG_VERSION)
	config.set_value(CONFIG_SECTION, CONFIG_KEY, get_skin_id())
	config.save(CONFIG_PATH)
	var platform := get_node_or_null("/root/OYPlayService")
	if platform != null:
		platform.call("notify_local_save")


func select_skin(skin_id: String) -> void:
	if not can_use_skin(skin_id):
		return
	for i in range(skins.size()):
		if String(skins[i].get("id", "")) == skin_id:
			current_index = i
			save_progress()
			skin_changed.emit(get_skin_id())
			return


func load_current_skin() -> void:
	var config := ConfigFile.new()
	if config.load(CONFIG_PATH) != OK:
		return
	if int(config.get_value(CONFIG_SECTION, CONFIG_VERSION_KEY, 0)) != CONFIG_VERSION:
		return
	var skin_id := String(config.get_value(CONFIG_SECTION, CONFIG_KEY, ""))
	if not can_use_skin(skin_id):
		skin_id = ""
	select_skin(skin_id)


func save_current_skin() -> void:
	save_progress()


func get_scene_mode() -> String:
	return scene_mode


func is_night_mode() -> bool:
	return scene_mode == "night"


func get_transition_flash_color() -> Color:
	return NIGHT_FLASH_COLOR if is_night_mode() else DAY_FLASH_COLOR


func toggle_scene_mode() -> String:
	scene_mode = "day" if is_night_mode() else "night"
	save_scene_mode()
	scene_mode_changed.emit(scene_mode)
	return scene_mode


func load_scene_mode() -> void:
	var config := ConfigFile.new()
	if config.load(CONFIG_PATH) != OK:
		return
	var saved := String(config.get_value(SCENE_MODE_SECTION, SCENE_MODE_KEY, "day"))
	scene_mode = "night" if saved == "night" else "day"


func save_scene_mode() -> void:
	var config := ConfigFile.new()
	config.load(CONFIG_PATH)
	config.set_value(SCENE_MODE_SECTION, SCENE_MODE_KEY, scene_mode)
	config.save(CONFIG_PATH)
	var platform := get_node_or_null("/root/OYPlayService")
	if platform != null:
		platform.call("notify_local_save")


func get_night_scene_palette() -> Dictionary:
	return {
		"background_color": NIGHT_BACKGROUND_COLOR,
		"ambient_light_color": NIGHT_AMBIENT_COLOR,
		"fog_light_color": NIGHT_FOG_COLOR,
		"sky_top": NIGHT_MENU_BACKGROUND,
		"sky_bottom": NIGHT_MENU_GRADIENT_BOTTOM,
		"menu_background": NIGHT_MENU_BACKGROUND,
		"menu_gradient_bottom": NIGHT_MENU_GRADIENT_BOTTOM,
		"menu_paper": NIGHT_MENU_PAPER,
		"menu_mint": NIGHT_MENU_MINT,
		"menu_ink": NIGHT_MENU_INK,
		"ui_panel_bg": Color(0.045, 0.055, 0.065, 0.92),
		"ui_panel_border": Color(0.28, 0.58, 0.58, 0.75),
		"ui_text": Color(0.78, 0.88, 0.86, 1.0),
		"ui_caption": Color(0.72, 0.82, 0.80, 1.0),
		"ui_accent": Color(0.55, 0.86, 0.82, 1.0),
		"ui_bar_bg": Color(0.10, 0.16, 0.18, 0.96),
		"ui_hint_bg": Color(0.10, 0.18, 0.20, 0.88),
		"ui_hint_text": Color(0.88, 0.95, 0.93, 1.0),
		"ui_guide_bg": Color(0.10, 0.16, 0.18, 1.0),
		"ui_guide_pressed": Color(0.16, 0.34, 0.35, 1.0),
		"ui_guide_hover": Color(0.20, 0.44, 0.44, 1.0),
		"ui_lang_bg": Color(0.045, 0.055, 0.065, 1.0),
		"ui_lang_pressed": Color(0.10, 0.22, 0.24, 1.0),
		"ui_lang_hover": Color(0.14, 0.30, 0.31, 1.0),
		"ui_dim": Color(0.02, 0.03, 0.04, 0.72),
	}


func get_day_scene_palette() -> Dictionary:
	return {
		"background_color": DAY_BACKGROUND_COLOR,
		"ambient_light_color": DAY_AMBIENT_COLOR,
		"fog_light_color": DAY_FOG_COLOR,
		"sky_top": DAY_MENU_BACKGROUND,
		"sky_bottom": DAY_MENU_GRADIENT_BOTTOM,
		"menu_background": DAY_MENU_BACKGROUND,
		"menu_gradient_bottom": DAY_MENU_GRADIENT_BOTTOM,
		"menu_paper": DAY_MENU_PAPER,
		"menu_mint": DAY_MENU_MINT,
		"menu_ink": DAY_MENU_INK,
		"ui_panel_bg": Color(1.0, 1.0, 0.99, 0.92),
		"ui_panel_border": Color(0.82, 0.86, 0.85, 0.75),
		"ui_text": Color(0.16, 0.19, 0.2, 1.0),
		"ui_caption": Color(0.42, 0.46, 0.47, 1.0),
		"ui_accent": Color(0.36, 0.64, 0.61, 1.0),
		"ui_bar_bg": Color(0.88, 0.91, 0.9, 0.96),
		"ui_hint_bg": Color(0.16, 0.19, 0.2, 0.84),
		"ui_hint_text": Color(1.0, 1.0, 1.0, 1.0),
		"ui_guide_bg": Color(0.78, 0.82, 0.81, 1.0),
		"ui_guide_pressed": Color(0.69, 0.74, 0.73, 1.0),
		"ui_guide_hover": Color(0.84, 0.87, 0.86, 1.0),
		"ui_lang_bg": Color(0.91, 0.93, 0.92, 1.0),
		"ui_lang_pressed": Color(0.84, 0.88, 0.87, 1.0),
		"ui_lang_hover": Color(0.96, 0.97, 0.96, 1.0),
		"ui_dim": Color(0.08, 0.1, 0.1, 0.62),
	}


func get_day_menu_palette() -> Dictionary:
	return get_day_scene_palette()
