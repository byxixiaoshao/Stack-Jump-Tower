# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 跳跃堆塔项目作者
# 本程序为自由软件：可依据 AGPL-3.0 再分发与修改；详见 LICENSE。
# 代码由 opencode/big-pickle 生成；项目实际开始开发时间：2026-11-27 00:46（本地时间）。
extends PanelContainer

signal replay_requested(run_id: String)
signal delete_requested(run_id: String)

var run_id: String = ""
var replay_button: Button = null
var delete_button: Button = null
var index_label: Label = null
var title_label: Label = null
var best_badge: PanelContainer = null
var best_badge_label: Label = null
var revived_badge: PanelContainer = null
var revived_badge_label: Label = null
var detail_label: Label = null
var view_label: Label = null
var panel_style: StyleBoxFlat = null
var replay_normal_style: StyleBoxFlat = null
var replay_pressed_style: StyleBoxFlat = null
var replay_hover_style: StyleBoxFlat = null
var delete_style: StyleBoxFlat = null
var best_badge_style: StyleBoxFlat = null
var revived_badge_style: StyleBoxFlat = null


func _ready() -> void:
	_resolve_nodes()
	if replay_button != null and not replay_button.pressed.is_connected(_on_replay_pressed):
		replay_button.pressed.connect(_on_replay_pressed)
	if delete_button != null and not delete_button.pressed.is_connected(_on_delete_pressed):
		delete_button.pressed.connect(_on_delete_pressed)


func configure(data: Dictionary, palette: Dictionary) -> void:
	_resolve_nodes()
	run_id = String(data.get("run_id", ""))
	_set_text(index_label, String(data.get("index", "")))
	_set_text(title_label, String(data.get("title", "")))
	_set_text(detail_label, String(data.get("detail", "")))
	var best_text: String = String(data.get("best", ""))
	_set_text(best_badge_label, best_text)
	if best_badge != null:
		best_badge.visible = not best_text.is_empty()
	var revived_text: String = String(data.get("revived", ""))
	_set_text(revived_badge_label, revived_text)
	if revived_badge != null:
		revived_badge.visible = not revived_text.is_empty()
	_set_text(view_label, String(data.get("view", "")))
	_set_text(delete_button, String(data.get("delete", "")))
	_apply_palette(palette)


func _resolve_nodes() -> void:
	if replay_button == null:
		replay_button = get_node_or_null("MainHBox/ReplayButton") as Button
	if delete_button == null:
		delete_button = get_node_or_null("MainHBox/DeleteButton") as Button
	if index_label == null:
		index_label = get_node_or_null("MainHBox/ReplayButton/Content/HBox/IndexLabel") as Label
	if title_label == null:
		title_label = get_node_or_null("MainHBox/ReplayButton/Content/HBox/InfoVBox/TitleHBox/TitleLabel") as Label
	if best_badge == null:
		best_badge = get_node_or_null("MainHBox/ReplayButton/Content/HBox/InfoVBox/TitleHBox/BestBadge") as PanelContainer
	if best_badge_label == null:
		best_badge_label = get_node_or_null("MainHBox/ReplayButton/Content/HBox/InfoVBox/TitleHBox/BestBadge/BestBadgeLabel") as Label
	if revived_badge == null:
		revived_badge = get_node_or_null("MainHBox/ReplayButton/Content/HBox/InfoVBox/TitleHBox/RevivedBadge") as PanelContainer
	if revived_badge_label == null:
		revived_badge_label = get_node_or_null("MainHBox/ReplayButton/Content/HBox/InfoVBox/TitleHBox/RevivedBadge/RevivedBadgeLabel") as Label
	if detail_label == null:
		detail_label = get_node_or_null("MainHBox/ReplayButton/Content/HBox/InfoVBox/DetailLabel") as Label
	if view_label == null:
		view_label = get_node_or_null("MainHBox/ReplayButton/Content/HBox/ViewLabel") as Label


func _set_text(node: Node, value: String) -> void:
	if node == null:
		return
	if node is Label:
		(node as Label).text = value
	elif node is Button:
		(node as Button).text = value


func _on_replay_pressed() -> void:
	if not run_id.is_empty():
		replay_requested.emit(run_id)


func _on_delete_pressed() -> void:
	if not run_id.is_empty():
		delete_requested.emit(run_id)


func _apply_palette(palette: Dictionary) -> void:
	if panel_style == null:
		panel_style = get_theme_stylebox("panel") as StyleBoxFlat
	if replay_button != null:
		if replay_normal_style == null:
			replay_normal_style = replay_button.get_theme_stylebox("normal") as StyleBoxFlat
		if replay_pressed_style == null:
			replay_pressed_style = replay_button.get_theme_stylebox("pressed") as StyleBoxFlat
		if replay_hover_style == null:
			replay_hover_style = replay_button.get_theme_stylebox("hover") as StyleBoxFlat
	if delete_button != null and delete_style == null:
		delete_style = delete_button.get_theme_stylebox("normal") as StyleBoxFlat
	if best_badge_style == null and best_badge != null:
		best_badge_style = best_badge.get_theme_stylebox("panel") as StyleBoxFlat
	if revived_badge_style == null and revived_badge != null:
		revived_badge_style = revived_badge.get_theme_stylebox("panel") as StyleBoxFlat
	var bg: Color = palette.get("ui_panel_bg", Color(1.0, 1.0, 0.99, 0.92))
	var border: Color = palette.get("ui_panel_border", Color(0.82, 0.86, 0.85, 0.75))
	var text: Color = palette.get("ui_text", Color(0.16, 0.19, 0.2, 1.0))
	var caption: Color = palette.get("ui_caption", Color(0.42, 0.46, 0.47, 1.0))
	var accent: Color = palette.get("ui_accent", Color(0.36, 0.64, 0.61, 1.0))
	if panel_style != null:
		panel_style.bg_color = bg
		panel_style.border_color = border
	if replay_pressed_style != null:
		replay_pressed_style.bg_color = Color(accent.r, accent.g, accent.b, 0.18)
	if replay_hover_style != null:
		replay_hover_style.bg_color = Color(text.r, text.g, text.b, 0.08)
	if delete_style != null:
		delete_style.bg_color = caption
	if best_badge_style != null:
		best_badge_style.bg_color = accent
	if revived_badge_style != null:
		revived_badge_style.bg_color = caption
	_set_color(index_label, accent)
	_set_color(title_label, text)
	_set_color(detail_label, caption)
	_set_color(view_label, accent)
	_set_color(best_badge_label, Color(1.0, 1.0, 1.0, 1.0))
	_set_color(revived_badge_label, Color(1.0, 1.0, 1.0, 1.0))
	if delete_button != null:
		delete_button.add_theme_color_override("font_color", text)


func _set_color(label: Label, color: Color) -> void:
	if label != null:
		label.add_theme_color_override("font_color", color)
