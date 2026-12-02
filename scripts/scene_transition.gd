# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 跳跃堆塔项目作者
# 本程序为自由软件：可依据 AGPL-3.0 再分发与修改；详见 LICENSE。
# 代码由 opencode/big-pickle 生成；项目实际开始开发时间：2026-11-27 00:46（本地时间）。
extends CanvasLayer

const FADE_DURATION := 0.45

var _overlay: ColorRect
var _tween: Tween
var _busy := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 128
	_overlay = ColorRect.new()
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.color = Color(0.0, 0.0, 0.0, 0.0)
	add_child(_overlay)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func fade_out(duration: float = FADE_DURATION) -> void:
	_ensure_overlay()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_overlay, "color:a", 1.0, max(duration, 0.01))\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func fade_in(duration: float = FADE_DURATION) -> void:
	_ensure_overlay()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_overlay.color.a = 1.0
	_tween = create_tween()
	_tween.tween_property(_overlay, "color:a", 0.0, max(duration, 0.01))\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func fade_to_scene(scene_path: String, duration: float = FADE_DURATION) -> void:
	if _busy:
		return
	_busy = true
	fade_out(duration)
	var out_tween := _tween
	await out_tween.finished
	var packed := load(scene_path) as PackedScene
	if packed == null:
		push_error("SceneTransition: cannot load " + scene_path)
		_busy = false
		fade_in(0.25)
		return
	var error := get_tree().change_scene_to_packed(packed)
	if error != OK:
		push_error("SceneTransition: cannot change scene to " + scene_path)
		_busy = false
		fade_in(0.25)
		return
	await get_tree().process_frame
	fade_in(FADE_DURATION)
	var in_tween := _tween
	await in_tween.finished
	_busy = false


func _ensure_overlay() -> void:
	if _overlay != null and is_instance_valid(_overlay):
		return
	_overlay = ColorRect.new()
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.color = Color(0.0, 0.0, 0.0, 0.0)
	add_child(_overlay)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
