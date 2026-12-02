# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 跳跃堆塔项目作者
# 本程序为自由软件：可依据 AGPL-3.0 再分发与修改；详见 LICENSE。
# 代码由 opencode/big-pickle 生成；项目实际开始开发时间：2026-11-27 00:46（本地时间）。
extends Button

var title_label: Label = null
var value_label: Label = null
var detail_label: Label = null
var normal_style: StyleBoxFlat = null
var pressed_style: StyleBoxFlat = null
var hover_style: StyleBoxFlat = null
var disabled_style: StyleBoxFlat = null


func configure(data: Dictionary, palette: Dictionary) -> void:
	_resolve_nodes()
	_set_text(title_label, String(data.get("title", "")))
	_set_text(value_label, String(data.get("value", "")))
	_set_text(detail_label, String(data.get("detail", "")))
	disabled = bool(data.get("disabled", false))
	_apply_palette(palette)


func _resolve_nodes() -> void:
	if title_label == null:
		title_label = get_node_or_null("Content/TitleLabel") as Label
	if value_label == null:
		value_label = get_node_or_null("Content/ValueLabel") as Label
	if detail_label == null:
		detail_label = get_node_or_null("Content/DetailLabel") as Label


func _set_text(label: Label, value: String) -> void:
	if label != null:
		label.text = value


func _apply_palette(palette: Dictionary) -> void:
	if normal_style == null:
		normal_style = get_theme_stylebox("normal") as StyleBoxFlat
	if pressed_style == null:
		pressed_style = get_theme_stylebox("pressed") as StyleBoxFlat
	if hover_style == null:
		hover_style = get_theme_stylebox("hover") as StyleBoxFlat
	if disabled_style == null or not has_theme_stylebox_override("disabled"):
		if has_theme_stylebox_override("disabled"):
			disabled_style = get_theme_stylebox("disabled") as StyleBoxFlat
		if disabled_style == null:
			var source_style := get_theme_stylebox("normal") as StyleBoxFlat
			if source_style != null:
				disabled_style = source_style.duplicate() as StyleBoxFlat
			else:
				disabled_style = StyleBoxFlat.new()
				disabled_style.set_border_width_all(1)
				disabled_style.set_corner_radius_all(14)
			add_theme_stylebox_override("disabled", disabled_style)
	var bg: Color = palette.get("ui_panel_bg", Color(1.0, 1.0, 0.99, 0.92))
	var border: Color = palette.get("ui_panel_border", Color(0.82, 0.86, 0.85, 0.75))
	var text_color: Color = palette.get("ui_text", Color(0.16, 0.19, 0.2, 1.0))
	var caption: Color = palette.get("ui_caption", Color(0.42, 0.46, 0.47, 1.0))
	var accent: Color = palette.get("ui_accent", Color(0.36, 0.64, 0.61, 1.0))
	if normal_style != null:
		normal_style.bg_color = bg
		normal_style.border_color = border
	if pressed_style != null:
		pressed_style.bg_color = bg.darkened(0.08)
		pressed_style.border_color = border
	if hover_style != null:
		hover_style.bg_color = bg.lightened(0.06)
		hover_style.border_color = accent
	if disabled_style != null:
		disabled_style.bg_color = bg.darkened(0.12)
		disabled_style.border_color = border
	add_theme_color_override("font_disabled_color", caption)
	if disabled:
		_set_color(title_label, caption)
		_set_color(value_label, caption)
		_set_color(detail_label, caption)
		return
	_set_color(title_label, caption)
	_set_color(value_label, accent)
	_set_color(detail_label, text_color)


func _set_color(label: Label, color: Color) -> void:
	if label != null:
		label.add_theme_color_override("font_color", color)
