# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 跳跃堆塔项目作者
# 本程序为自由软件：可依据 AGPL-3.0 再分发与修改；详见 LICENSE。
# 代码由 opencode/big-pickle 生成；项目实际开始开发时间：2026-11-27 00:46（本地时间）。
extends Button

@onready var index_label: Label = $Content/HBox/IndexLabel
@onready var title_label: Label = $Content/HBox/InfoVBox/TitleHBox/TitleLabel
@onready var best_badge: PanelContainer = $Content/HBox/InfoVBox/TitleHBox/BestBadge
@onready var best_badge_label: Label = $Content/HBox/InfoVBox/TitleHBox/BestBadge/BestBadgeLabel
@onready var revived_badge: PanelContainer = $Content/HBox/InfoVBox/TitleHBox/RevivedBadge
@onready var revived_badge_label: Label = $Content/HBox/InfoVBox/TitleHBox/RevivedBadge/RevivedBadgeLabel
@onready var detail_label: Label = $Content/HBox/InfoVBox/DetailLabel
@onready var view_label: Label = $Content/HBox/ViewLabel

var normal_style: StyleBoxFlat = null
var pressed_style: StyleBoxFlat = null
var hover_style: StyleBoxFlat = null
var best_badge_style: StyleBoxFlat = null
var revived_badge_style: StyleBoxFlat = null


func configure(data: Dictionary, palette: Dictionary) -> void:
	index_label.text = String(data.get("index", ""))
	title_label.text = String(data.get("title", ""))
	detail_label.text = String(data.get("detail", ""))
	var best_text: String = String(data.get("best", ""))
	best_badge_label.text = best_text
	best_badge.visible = not best_text.is_empty()
	var revived_text: String = String(data.get("revived", ""))
	revived_badge_label.text = revived_text
	revived_badge.visible = not revived_text.is_empty()
	view_label.text = String(data.get("view", ""))
	_apply_palette(palette)


func _apply_palette(palette: Dictionary) -> void:
	if normal_style == null:
		normal_style = get_theme_stylebox("normal") as StyleBoxFlat
	if pressed_style == null:
		pressed_style = get_theme_stylebox("pressed") as StyleBoxFlat
	if hover_style == null:
		hover_style = get_theme_stylebox("hover") as StyleBoxFlat
	if best_badge_style == null:
		best_badge_style = best_badge.get_theme_stylebox("panel") as StyleBoxFlat
	if revived_badge_style == null:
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
	index_label.add_theme_color_override("font_color", accent)
	title_label.add_theme_color_override("font_color", text)
	detail_label.add_theme_color_override("font_color", caption)
	view_label.add_theme_color_override("font_color", accent)
	best_badge_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	revived_badge_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
