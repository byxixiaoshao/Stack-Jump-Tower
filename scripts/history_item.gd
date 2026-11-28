# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 跳跃堆塔项目作者
# 本程序为自由软件：可依据 AGPL-3.0 再分发与修改；详见 LICENSE。
# 代码由 opencode/big-pickle 生成；项目实际开始开发时间：2026-11-27 00:46（本地时间）。
extends Button

var index_label: Label = null
var title_label: Label = null
var best_badge: PanelContainer = null
var best_badge_label: Label = null
var revived_badge: PanelContainer = null
var revived_badge_label: Label = null
var detail_label: Label = null
var view_label: Label = null

var normal_style: StyleBoxFlat = null
var pressed_style: StyleBoxFlat = null
var hover_style: StyleBoxFlat = null
var best_badge_style: StyleBoxFlat = null
var revived_badge_style: StyleBoxFlat = null


func configure(data: Dictionary, palette: Dictionary) -> void:
	_resolve_nodes()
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
	_apply_palette(palette)


func _resolve_nodes() -> void:
	if index_label == null:
		index_label = get_node_or_null("Content/HBox/IndexLabel") as Label
	if title_label == null:
		title_label = get_node_or_null("Content/HBox/InfoVBox/TitleHBox/TitleLabel") as Label
	if best_badge == null:
		best_badge = get_node_or_null("Content/HBox/InfoVBox/TitleHBox/BestBadge") as PanelContainer
	if best_badge_label == null:
		best_badge_label = get_node_or_null("Content/HBox/InfoVBox/TitleHBox/BestBadge/BestBadgeLabel") as Label
	if revived_badge == null:
		revived_badge = get_node_or_null("Content/HBox/InfoVBox/TitleHBox/RevivedBadge") as PanelContainer
	if revived_badge_label == null:
		revived_badge_label = get_node_or_null("Content/HBox/InfoVBox/TitleHBox/RevivedBadge/RevivedBadgeLabel") as Label
	if detail_label == null:
		detail_label = get_node_or_null("Content/HBox/InfoVBox/DetailLabel") as Label
	if view_label == null:
		view_label = get_node_or_null("Content/HBox/ViewLabel") as Label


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
	if best_badge_style == null and best_badge != null:
		best_badge_style = best_badge.get_theme_stylebox("panel") as StyleBoxFlat
	if revived_badge_style == null and revived_badge != null:
		revived_badge_style = revived_badge.get_theme_stylebox("panel") as StyleBoxFlat
	var bg: Color = palette.get("ui_panel_bg", Color(1.0, 1.0, 0.99, 0.92))
	var border: Color = palette.get("ui_panel_border", Color(0.82, 0.86, 0.85, 0.75))
	var text: Color = palette.get("ui_text", Color(0.16, 0.19, 0.2, 1.0))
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


func _set_color(label: Label, color: Color) -> void:
	if label != null:
		label.add_theme_color_override("font_color", color)
