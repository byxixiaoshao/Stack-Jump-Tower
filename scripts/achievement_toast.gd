# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 跳跃堆塔项目作者
# 本程序为自由软件：可依据 AGPL-3.0 再分发与修改；详见 LICENSE。
# 代码由 opencode/big-pickle 生成；项目实际开始开发时间：2026-11-27 00:46（本地时间）。
extends CanvasLayer

const DISPLAY_SECONDS: float = 2.6

var _root: Control
var _panel: PanelContainer
var _title_label: Label
var _hint_label: Label
var _queue: Array[Dictionary] = []
var _busy: bool = false


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_panel.offset_left = -360.0
	_panel.offset_top = 24.0
	_panel.offset_right = -24.0
	_panel.offset_bottom = 112.0
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.modulate.a = 0.0
	_panel.visible = false
	_root.add_child(_panel)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.045, 0.070, 0.085, 0.88)
	style.border_color = Color(0.36, 0.64, 0.61, 0.92)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(12)
	_panel.add_theme_stylebox_override("panel", style)
	var rows := VBoxContainer.new()
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override("separation", 4)
	_panel.add_child(rows)
	_title_label = Label.new()
	_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_label.add_theme_font_size_override("font_size", 18)
	_title_label.add_theme_color_override("font_color", Color(0.82, 0.95, 0.92, 1.0))
	rows.add_child(_title_label)
	_hint_label = Label.new()
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_label.add_theme_font_size_override("font_size", 13)
	_hint_label.add_theme_color_override("font_color", Color(0.62, 0.72, 0.72, 1.0))
	rows.add_child(_hint_label)


func show_achievement(definition: Dictionary) -> void:
	_queue.append(definition.duplicate(true))
	if not _busy:
		_show_next()


func _show_next() -> void:
	if _queue.is_empty():
		_busy = false
		_panel.visible = false
		return
	_busy = true
	var definition: Dictionary = _queue.pop_front()
	_title_label.text = _prefix() + _text(definition, "zh", "en")
	_hint_label.text = _text(definition, "hint_zh", "hint_en")
	_panel.visible = true
	_panel.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(_panel, "modulate:a", 1.0, 0.18)
	tween.tween_interval(DISPLAY_SECONDS)
	tween.tween_property(_panel, "modulate:a", 0.0, 0.35)
	tween.tween_callback(_show_next)


func _text(definition: Dictionary, zh_key: String, en_key: String) -> String:
	var locale := TranslationServer.get_locale()
	if locale.begins_with("zh"):
		return String(definition.get(zh_key, ""))
	return String(definition.get(en_key, ""))


func _prefix() -> String:
	if TranslationServer.get_locale().begins_with("zh"):
		return "成就解锁："
	return "ACHIEVEMENT UNLOCKED: "
