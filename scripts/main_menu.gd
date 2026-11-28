# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 跳跃堆塔项目作者
# 本程序为自由软件：可依据 AGPL-3.0 再分发与修改；详见 LICENSE。
# 代码由 opencode/big-pickle 生成；项目实际开始开发时间：2026-11-27 00:46（本地时间）。
extends Control

const ACCENT_COLOR := Color(0.36, 0.64, 0.61, 1.0)

const LOCALE_CONFIG := "user://locale.cfg"
const PRIVACY_CONFIG := "user://privacy.cfg"
const LOCALE_ZH := "zh_CN"
const LOCALE_EN := "en"
const HISTORY_PAGE_SIZE: int = 8
const SKIN_PAGE_SIZE: int = 12
const GAME_SCENE_PATH := "res://scenes/stack_jump.tscn"
const HISTORY_ITEM_SCENE := preload("res://scenes/history_item.tscn")
const HISTORY_SPECIAL_SLOT_SCENE := preload("res://scenes/history_special_slot.tscn")

var intro_nodes: Array[Control] = []
var current_locale: String = LOCALE_ZH
var transition_busy: bool = false
var history_runs: Array = []
var history_item_palette: Dictionary = {}
var history_page: int = 0
var history_mode: String = "runs"
var skin_page: int = 0
var preview_skin_id: String = ""
var preview_instances: Dictionary = {}
var privacy_reopening: bool = false
var settings_reopening: bool = false
var achievement_row_bg: Color = Color(1.0, 1.0, 0.99, 0.68)
var achievement_row_border: Color = Color(0.82, 0.86, 0.85, 0.75)
var achievement_row_text: Color = Color(0.16, 0.19, 0.2, 1.0)

@onready var title_label: Label = $Title
@onready var play_button: Button = $PlayButton
@onready var skin_button: Button = $SkinButton
@onready var history_button: Button = $HistoryButton
@onready var settings_button: Button = $SettingsButton
@onready var background_rect: ColorRect = $Background
@onready var popup_dim: ColorRect = $PopupDim
@onready var settings_popup: Panel = $SettingsPopup
@onready var settings_title_label: Label = $SettingsPopup/SettingsVBox/HeaderHBox/Title
@onready var settings_close_button: Button = $SettingsPopup/SettingsVBox/HeaderHBox/CloseButton
@onready var language_button: Button = $SettingsPopup/SettingsVBox/SettingsRows/LanguageButton
@onready var music_button: Button = $SettingsPopup/SettingsVBox/SettingsRows/MusicButton
@onready var theme_button: Button = $SettingsPopup/SettingsVBox/SettingsRows/ThemeButton
@onready var quality_button: Button = $SettingsPopup/SettingsVBox/SettingsRows/QualityButton
@onready var privacy_button: Button = $SettingsPopup/SettingsVBox/SettingsRows/PrivacyButton
@onready var achievements_button: Button = $AchievementsButton
@onready var achievements_popup: Panel = $AchievementsPopup
@onready var achievements_title_label: Label = $AchievementsPopup/AchievementsVBox/HeaderHBox/Title
@onready var achievements_close_button: Button = $AchievementsPopup/AchievementsVBox/HeaderHBox/CloseButton
@onready var achievements_rows: VBoxContainer = $AchievementsPopup/AchievementsVBox/AchievementsScroll/AchievementsRows
@onready var skin_popup: Panel = $SkinPopup
@onready var skin_grid: GridContainer = $SkinPopup/MainVBox/SkinGrid
@onready var skin_close_button: Button = $SkinPopup/MainVBox/HeaderHBox/CloseButton
@onready var skin_title_label: Label = $SkinPopup/MainVBox/HeaderHBox/Title
@onready var skin_apply_button: Button = $SkinPopup/MainVBox/ApplyButton
@onready var skin_prev_button: Button = $SkinPopup/MainVBox/PagerHBox/PrevButton
@onready var skin_next_button: Button = $SkinPopup/MainVBox/PagerHBox/NextButton
@onready var skin_page_value_label: Label = $SkinPopup/MainVBox/PagerHBox/PageLabel
@onready var preview_base_texture: TextureRect = $SkinPopup/MainVBox/PreviewHBox/BaseSlot/BaseTexture
@onready var preview_block_texture: TextureRect = $SkinPopup/MainVBox/PreviewHBox/BlockSlot/BlockTexture
@onready var preview_tower_texture: TextureRect = $SkinPopup/MainVBox/PreviewHBox/TowerSlot/TowerTexture
@onready var preview_base_viewport: SubViewport = $SkinPopup/MainVBox/PreviewHBox/BaseSlot/BaseViewport
@onready var preview_block_viewport: SubViewport = $SkinPopup/MainVBox/PreviewHBox/BlockSlot/BlockViewport
@onready var preview_tower_viewport: SubViewport = $SkinPopup/MainVBox/PreviewHBox/TowerSlot/TowerViewport
@onready var preview_base_mesh: MeshInstance3D = $SkinPopup/MainVBox/PreviewHBox/BaseSlot/BaseViewport/BaseMesh
@onready var preview_block_mesh: MeshInstance3D = $SkinPopup/MainVBox/PreviewHBox/BlockSlot/BlockViewport/BlockMesh
@onready var preview_tower_mesh: MeshInstance3D = $SkinPopup/MainVBox/PreviewHBox/TowerSlot/TowerViewport/TowerMesh
@onready var preview_base_camera: Camera3D = $SkinPopup/MainVBox/PreviewHBox/BaseSlot/BaseViewport/BaseCamera
@onready var preview_block_camera: Camera3D = $SkinPopup/MainVBox/PreviewHBox/BlockSlot/BlockViewport/BlockCamera
@onready var preview_tower_camera: Camera3D = $SkinPopup/MainVBox/PreviewHBox/TowerSlot/TowerViewport/TowerCamera
@onready var preview_base_label: Label = $SkinPopup/MainVBox/PreviewHBox/BaseSlot/BaseLabel
@onready var preview_block_label: Label = $SkinPopup/MainVBox/PreviewHBox/BlockSlot/BlockLabel
@onready var preview_tower_label: Label = $SkinPopup/MainVBox/PreviewHBox/TowerSlot/TowerLabel
@onready var privacy_popup: Panel = $PrivacyPopup
@onready var privacy_body_label: Label = $PrivacyPopup/Body
@onready var privacy_accept_button: Button = $PrivacyPopup/AcceptButton
@onready var privacy_decline_button: Button = $PrivacyPopup/DeclineButton
@onready var history_popup: Panel = $HistoryPopup
@onready var history_title_label: Label = $HistoryPopup/Title
@onready var history_mode_button: Button = $HistoryPopup/HistoryModeButton
@onready var history_special_slots: HBoxContainer = $HistoryPopup/HistorySpecialSlots
@onready var history_rows: VBoxContainer = $HistoryPopup/HistoryRows
@onready var history_nav: HBoxContainer = $HistoryPopup/HistoryNav
@onready var career_panel: VBoxContainer = $HistoryPopup/CareerPanel
@onready var career_runs: Label = $HistoryPopup/CareerPanel/CareerRuns
@onready var career_score: Label = $HistoryPopup/CareerPanel/CareerScore
@onready var career_blocks: Label = $HistoryPopup/CareerPanel/CareerBlocks
@onready var career_duration: Label = $HistoryPopup/CareerPanel/CareerDuration
@onready var career_best_score: Label = $HistoryPopup/CareerPanel/CareerBestScore
@onready var career_best_rating: Label = $HistoryPopup/CareerPanel/CareerBestRating
@onready var career_best_blocks: Label = $HistoryPopup/CareerPanel/CareerBestBlocks
@onready var career_best_prefix: Label = $HistoryPopup/CareerPanel/CareerBestPrefix
@onready var career_best_focus: Label = $HistoryPopup/CareerPanel/CareerBestFocus
@onready var history_prev_button: Button = $HistoryPopup/HistoryNav/HistoryPrev
@onready var history_page_label: Label = $HistoryPopup/HistoryNav/HistoryPageLabel
@onready var history_next_button: Button = $HistoryPopup/HistoryNav/HistoryNext
@onready var history_close_button: Button = $HistoryPopup/CloseButton
@onready var flash_overlay: ColorRect = $FlashOverlay


func _ready() -> void:
	intro_nodes = [$Title, $PlayButton, $SkinButton, $HistoryButton, $SettingsButton]
	ResourceLoader.load_threaded_request(GAME_SCENE_PATH)
	current_locale = default_locale()
	load_locale()
	var settings := get_node_or_null("/root/SettingsManager")
	if settings != null:
		current_locale = String(settings.get("current_locale"))
		settings.connect("quality_changed", Callable(self, "_on_quality_changed"))
		settings.connect("locale_changed", Callable(self, "_on_locale_changed"))
	apply_translations()
	var records := get_node_or_null("/root/RunRecords")
	if records != null:
		records.call("stop_replay")
	play_button.pressed.connect(start_game)
	skin_button.pressed.connect(open_skin_popup)
	skin_close_button.pressed.connect(close_skin_popup)
	skin_apply_button.pressed.connect(_on_skin_apply)
	skin_prev_button.pressed.connect(_change_skin_page.bind(-1))
	skin_next_button.pressed.connect(_change_skin_page.bind(1))
	_setup_preview_viewports()
	history_button.pressed.connect(open_history_popup)
	history_mode_button.pressed.connect(toggle_history_mode)
	history_close_button.pressed.connect(close_history_popup)
	history_prev_button.pressed.connect(change_history_page.bind(-1))
	history_next_button.pressed.connect(change_history_page.bind(1))
	settings_button.pressed.connect(open_settings_popup)
	settings_close_button.pressed.connect(close_settings_popup)
	achievements_button.pressed.connect(open_achievements_popup)
	achievements_close_button.pressed.connect(close_achievements_popup)
	var achievement_manager := get_node_or_null("/root/AchievementManager")
	if achievement_manager != null and not achievement_manager.is_connected("achievements_changed", Callable(self, "_on_achievements_changed")):
		achievement_manager.connect("achievements_changed", Callable(self, "_on_achievements_changed"))
	language_button.pressed.connect(toggle_language)
	privacy_button.pressed.connect(open_privacy_popup)
	music_button.pressed.connect(toggle_music)
	theme_button.pressed.connect(toggle_scene_mode)
	quality_button.pressed.connect(cycle_quality)
	var manager := get_node_or_null("/root/SkinManager")
	if manager != null:
		manager.connect("skin_changed", Callable(self, "_on_skin_changed"))
		manager.connect("scene_mode_changed", Callable(self, "_on_scene_mode_changed"))
	privacy_accept_button.pressed.connect(func() -> void: choose_privacy(true))
	privacy_decline_button.pressed.connect(func() -> void: choose_privacy(false))
	var tween := create_tween().set_parallel(true)
	for node in intro_nodes:
		node.modulate.a = 0.0
		tween.tween_property(node, "modulate:a", 1.0, 0.35)
	add_intro_flash()
	maybe_show_privacy()


func _process(delta: float) -> void:
	if skin_popup == null or not skin_popup.visible:
		return
	var settings := get_node_or_null("/root/SettingsManager")
	if settings == null or not bool(settings.call("preview_rotation_enabled")):
		return
	var speed := float(settings.call("preview_rotation_multiplier"))
	var base_instance := preview_instances.get("SkinPreviewBase") as Node3D
	var block_instance := preview_instances.get("SkinPreviewBlock") as Node3D
	var tower_instance := preview_instances.get("SkinPreviewTower") as Node3D
	if base_instance != null:
		base_instance.rotation.y += delta * 0.36 * speed
	if block_instance != null:
		block_instance.rotation.y += delta * 0.32 * speed
	if tower_instance != null:
		tower_instance.rotation.y += delta * 0.28 * speed


func skin_text(zh: String, en: String) -> String:
	return zh if current_locale == LOCALE_ZH else en


func default_locale() -> String:
	return LOCALE_EN if TranslationServer.get_locale().begins_with("en") else LOCALE_ZH


func load_locale() -> void:
	var config := ConfigFile.new()
	if config.load(LOCALE_CONFIG) != OK:
		return
	var saved: String = config.get_value("locale", "current", current_locale)
	if saved == LOCALE_ZH or saved == LOCALE_EN:
		current_locale = saved


func save_locale() -> void:
	var config := ConfigFile.new()
	config.set_value("locale", "current", current_locale)
	config.save(LOCALE_CONFIG)


func tr_key(key: String) -> String:
	var fallback := {
		"history.title_runs": ["游戏记录", "RUN HISTORY"],
		"history.title_career": ["生涯记录", "CAREER"],
		"history.mode_runs": ["游戏记录", "RUN HISTORY"],
		"history.mode_career": ["生涯记录", "CAREER"],
		"career.runs": ["总局数 %d", "RUNS %d"],
		"career.score": ["总分 %d", "TOTAL SCORE %d"],
		"career.blocks": ["总块数 %d", "TOTAL BLOCKS %d"],
		"career.duration": ["总用时 %s", "TOTAL TIME %s"],
		"career.best_score": ["最高分 %d", "BEST SCORE %d"],
		"career.best_rating": ["最佳综合 %d", "BEST RATING %d"],
		"career.best_blocks": ["最多块数 %d", "BEST BLOCKS %d"],
		"career.best_prefix": ["最长完美前缀 %d", "BEST PERFECT PREFIX %d"],
		"career.best_focus": ["最长专注连击 %d", "BEST FOCUS STREAK %d"]
	}
	if fallback.has(key):
		var pair: Array = fallback[key]
		return String(pair[0] if current_locale == LOCALE_ZH else pair[1])
	return tr(key)


func apply_translations() -> void:
	TranslationServer.set_locale(current_locale)
	if title_label != null:
		title_label.text = tr_key("menu.title")
	if play_button != null:
		play_button.text = tr_key("menu.play")
	if settings_button != null:
		settings_button.text = skin_text("设置", "SETTINGS")
	if settings_title_label != null:
		settings_title_label.text = skin_text("设置", "SETTINGS")
	if settings_close_button != null:
		settings_close_button.text = skin_text("关闭", "CLOSE")
	if achievements_button != null:
		achievements_button.text = skin_text("成就", "ACHIEVEMENTS")
	if achievements_title_label != null:
		achievements_title_label.text = skin_text("成就", "ACHIEVEMENTS")
	if achievements_close_button != null:
		achievements_close_button.text = skin_text("关闭", "CLOSE")
	if language_button != null:
		language_button.text = tr_key("menu.language")
	if skin_title_label != null:
		skin_title_label.text = tr_key("menu.skin_title") + "  ·  " + skin_text("预览后点应用", "PREVIEW THEN APPLY")
	if skin_apply_button != null:
		skin_apply_button.text = skin_text("应用", "APPLY")
	if preview_base_label != null:
		preview_base_label.text = skin_text("基底", "BASE")
	if preview_block_label != null:
		preview_block_label.text = skin_text("方块", "BLOCK")
	if preview_tower_label != null:
		preview_tower_label.text = skin_text("塔块", "TOWER")
	if skin_close_button != null:
		skin_close_button.text = tr_key("menu.close_skin")
	if history_button != null:
		history_button.text = tr_key("menu.history")
	if privacy_button != null:
		privacy_button.text = tr_key("menu.privacy")
	if history_title_label != null:
		history_title_label.text = tr_key("history.title_career") if history_mode == "career" else tr_key("history.title_runs")
	if history_mode_button != null:
		history_mode_button.text = tr_key("history.mode_runs") if history_mode == "career" else tr_key("history.mode_career")
	if history_close_button != null:
		history_close_button.text = tr_key("history.close")
	update_privacy_labels()
	update_music_ui()
	update_scene_mode_ui()
	update_quality_ui()
	update_skin_ui()
	if skin_popup != null and skin_popup.visible:
		refresh_skin_grid()
	if history_popup != null and history_popup.visible:
		refresh_history()


func toggle_language() -> void:
	var settings := get_node_or_null("/root/SettingsManager")
	if settings != null:
		settings.call("toggle_locale")
		return
	play_sound("ui")
	current_locale = LOCALE_EN if current_locale == LOCALE_ZH else LOCALE_ZH
	save_locale()
	apply_translations()


func open_settings_popup() -> void:
	if settings_popup == null:
		return
	play_sound("ui")
	show_popup(settings_popup)
	update_music_ui()
	update_scene_mode_ui()
	update_quality_ui()


func close_settings_popup() -> void:
	if settings_popup == null:
		return
	play_sound("ui")
	hide_popup(settings_popup)


func open_achievements_popup() -> void:
	if achievements_popup == null:
		return
	play_sound("ui")
	show_popup(achievements_popup)
	refresh_achievements()


func close_achievements_popup() -> void:
	if achievements_popup == null:
		return
	play_sound("ui")
	hide_popup(achievements_popup)


func refresh_achievements() -> void:
	if achievements_rows == null:
		return
	for child in achievements_rows.get_children():
		child.queue_free()
	var manager := get_node_or_null("/root/AchievementManager")
	if manager == null:
		return
	var definitions: Dictionary = manager.call("get_definitions")
	var snapshot: Dictionary = manager.call("get_snapshot")
	for id in definitions:
		var definition: Dictionary = definitions[id]
		var unlocked := bool(snapshot.get(id, false))
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(0.0, 76.0)
		var style := StyleBoxFlat.new()
		style.bg_color = achievement_row_bg
		style.border_color = achievement_row_border
		style.set_border_width_all(1)
		style.set_corner_radius_all(12)
		style.set_content_margin_all(12)
		panel.add_theme_stylebox_override("panel", style)
		var label := Label.new()
		var title := _achievement_text(definition, "zh", "en")
		var hint := _achievement_text(definition, "hint_zh", "hint_en")
		label.text = "%s\n%s：%s" % [title, skin_text("已解锁", "UNLOCKED") if unlocked else skin_text("未解锁", "LOCKED"), hint]
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.custom_minimum_size = Vector2(420.0, 0.0)
		label.add_theme_font_size_override("font_size", 17)
		label.add_theme_color_override("font_color", achievement_row_text)
		panel.add_child(label)
		achievements_rows.add_child(panel)


func _achievement_text(definition: Dictionary, zh_key: String, en_key: String) -> String:
	if current_locale == LOCALE_ZH:
		return String(definition.get(zh_key, ""))
	return String(definition.get(en_key, ""))


func _on_achievements_changed(_snapshot: Dictionary) -> void:
	if achievements_popup != null and achievements_popup.visible:
		refresh_achievements()


func cycle_quality() -> void:
	var settings := get_node_or_null("/root/SettingsManager")
	if settings == null:
		return
	settings.call("cycle_quality")


func update_quality_ui() -> void:
	if quality_button == null:
		return
	var level := 1
	var settings := get_node_or_null("/root/SettingsManager")
	if settings != null:
		level = int(settings.get("quality"))
	var names := [skin_text("低", "LOW"), skin_text("中", "MEDIUM"), skin_text("高", "HIGH")]
	quality_button.text = "%s: %s" % [skin_text("画质", "QUALITY"), names[clampi(level, 0, 2)]]


func _on_quality_changed(_level: int) -> void:
	update_quality_ui()
	_apply_preview_quality()


func _on_locale_changed(locale: String) -> void:
	current_locale = locale
	apply_translations()
	if history_popup != null and history_popup.visible:
		render_history_page()


func _apply_preview_quality() -> void:
	var settings := get_node_or_null("/root/SettingsManager")
	if settings == null:
		return
	var mode := int(settings.call("preview_update_mode"))
	for viewport in [preview_base_viewport, preview_block_viewport, preview_tower_viewport]:
		viewport.render_target_update_mode = mode


func show_popup(popup: Control) -> void:
	close_all_popups()
	popup_dim.visible = true
	popup.visible = true
	popup.move_to_front()


func hide_popup(popup: Control) -> void:
	popup.visible = false
	if not settings_popup.visible and not achievements_popup.visible and not skin_popup.visible and not privacy_popup.visible and not history_popup.visible:
		popup_dim.visible = false


func close_all_popups() -> void:
	settings_popup.visible = false
	achievements_popup.visible = false
	skin_popup.visible = false
	privacy_popup.visible = false
	history_popup.visible = false
	popup_dim.visible = false


func open_skin_popup() -> void:
	if skin_popup == null:
		return
	var manager := get_node_or_null("/root/SkinManager")
	if manager != null:
		preview_skin_id = manager.call("get_skin_id")
	skin_page = 0
	play_sound("ui")
	show_popup(skin_popup)
	refresh_skin_grid()
	update_skin_preview()


func close_skin_popup() -> void:
	if skin_popup == null:
		return
	var manager := get_node_or_null("/root/SkinManager")
	if manager != null:
		preview_skin_id = manager.call("get_skin_id")
	hide_popup(skin_popup)


func update_skin_ui() -> void:
	var manager := get_node_or_null("/root/SkinManager")
	if manager == null:
		return
	if skin_button != null:
		var label: String = tr_key("menu.skin")
		var skin_name: String = manager.call("get_display_name", current_locale)
		skin_button.text = "%s: %s" % [label, skin_name]


func refresh_skin_grid() -> void:
	if skin_grid == null:
		return
	var manager := get_node_or_null("/root/SkinManager")
	if manager == null:
		return
	for child in skin_grid.get_children():
		skin_grid.remove_child(child)
		child.queue_free()
	var catalog: Array[Dictionary] = manager.call("get_catalog")
	var page_count: int = _skin_page_count(catalog.size())
	skin_page = clampi(skin_page, 0, page_count - 1)
	var start: int = skin_page * SKIN_PAGE_SIZE
	var end: int = mini(start + SKIN_PAGE_SIZE, catalog.size())
	var applied_id: String = manager.call("get_skin_id")
	for i in range(start, end):
		var skin: Dictionary = catalog[i]
		var skin_id: String = String(skin.get("id", ""))
		var palette_colors: Array = skin.get("palette", [])
		var base_color: Color = palette_colors[0] if not palette_colors.is_empty() else Color(0.8, 0.8, 0.8, 1)
		var pattern_color: Color = skin.get("pattern_color", ACCENT_COLOR)
		var button := Button.new()
		var display_name: String = manager.call("get_skin_display_name", skin_id, current_locale)
		var prefix: String = "● " if skin_id == applied_id else ("○ " if skin_id == preview_skin_id else "")
		button.text = prefix + display_name
		button.custom_minimum_size = Vector2(160, 92)
		button.add_theme_font_size_override("font_size", 18)
		button.add_theme_color_override("font_color", readable_text_color(base_color))
		button.add_theme_color_override("font_hover_color", readable_text_color(base_color))
		button.add_theme_color_override("font_pressed_color", readable_text_color(base_color))
		button.add_theme_stylebox_override("normal", make_skin_style(base_color, pattern_color, skin_id == preview_skin_id, false))
		button.add_theme_stylebox_override("hover", make_skin_style(base_color, pattern_color, skin_id == preview_skin_id, true))
		button.add_theme_stylebox_override("pressed", make_skin_style(base_color.darkened(0.12), pattern_color, skin_id == preview_skin_id, true))
		button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		button.pressed.connect(_on_skin_selected.bind(skin_id))
		skin_grid.add_child(button)
	_update_skin_pager(page_count)


func make_skin_style(base_color: Color, edge_color: Color, selected: bool, hover: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = base_color.lightened(0.08) if hover else base_color
	style.border_color = edge_color if selected else Color(0.72, 0.77, 0.76, 1)
	style.set_border_width_all(4 if selected else 2)
	style.set_corner_radius_all(16)
	return style


func readable_text_color(color: Color) -> Color:
	var brightness: float = color.r * 0.299 + color.g * 0.587 + color.b * 0.114
	return Color(0.08, 0.10, 0.10, 1) if brightness > 0.55 else Color(0.98, 0.98, 0.97, 1)


func _on_skin_selected(skin_id: String) -> void:
	preview_skin_id = skin_id
	play_sound("skin")
	refresh_skin_grid()
	update_skin_preview()


func _on_skin_apply() -> void:
	var manager := get_node_or_null("/root/SkinManager")
	if manager == null or preview_skin_id.is_empty():
		return
	manager.call("select_skin", preview_skin_id)
	play_sound("skin")
	update_skin_ui()
	refresh_skin_grid()
	update_skin_preview()


func _change_skin_page(delta: int) -> void:
	var manager := get_node_or_null("/root/SkinManager")
	if manager == null:
		return
	var catalog: Array[Dictionary] = manager.call("get_catalog")
	var page_count: int = _skin_page_count(catalog.size())
	skin_page = clampi(skin_page + delta, 0, page_count - 1)
	refresh_skin_grid()


func _skin_page_count(skin_count: int) -> int:
	return maxi(1, ceili(float(skin_count) / float(SKIN_PAGE_SIZE)))


func _update_skin_pager(page_count: int) -> void:
	if skin_page_value_label != null:
		skin_page_value_label.text = "%d / %d" % [skin_page + 1, page_count]
	if skin_prev_button != null:
		skin_prev_button.disabled = skin_page <= 0
	if skin_next_button != null:
		skin_next_button.disabled = skin_page >= page_count - 1


func _setup_preview_viewports() -> void:
	preview_base_texture.texture = preview_base_viewport.get_texture()
	preview_block_texture.texture = preview_block_viewport.get_texture()
	preview_tower_texture.texture = preview_tower_viewport.get_texture()
	for viewport in [preview_base_viewport, preview_block_viewport, preview_tower_viewport]:
		viewport.world_3d = World3D.new()
		viewport.own_world_3d = true
		var key_light := DirectionalLight3D.new()
		key_light.light_color = Color(1.0, 0.99, 0.96, 1.0)
		key_light.light_energy = 1.05
		key_light.rotation_degrees = Vector3(-35.0, -35.0, 0.0)
		key_light.shadow_enabled = false
		viewport.add_child(key_light)
	for camera in [preview_base_camera, preview_block_camera, preview_tower_camera]:
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.position = Vector3(0.0, 1.15, 4.2)
		camera.look_at(Vector3(0.0, 0.1, 0.0), Vector3.UP)
	preview_base_camera.size = 2.6
	preview_block_camera.size = 3.0
	preview_tower_camera.size = 5.0
	_apply_preview_quality()


func _replace_preview_part(viewport: SubViewport, factory: StackBlockFactory, part_name: String, color: Color, block_size: Vector3, instance_name: String) -> void:
	var previous := viewport.get_node_or_null(instance_name)
	if previous != null:
		viewport.remove_child(previous)
		previous.free()
	preview_instances.erase(instance_name)
	var root: Node3D = factory.call("instantiate_part", part_name, color, block_size, Vector3.ZERO)
	root.name = instance_name
	var body := root.get_node_or_null("Body") as MeshInstance3D
	if body != null:
		var outline := factory.call("make_outline_material") as StandardMaterial3D
		outline.stencil_color = Color.BLACK
		body.material_overlay = outline
	viewport.add_child(root)
	preview_instances[instance_name] = root


func update_skin_preview() -> void:
	var manager := get_node_or_null("/root/SkinManager")
	if manager == null:
		return
	if preview_skin_id.is_empty():
		preview_skin_id = manager.call("get_skin_id")
	var skin: Dictionary = manager.call("get_skin", preview_skin_id)
	var factory := StackBlockFactory.new()
	factory.apply_skin(skin)
	factory.pattern_offset = Vector2.ZERO
	var palette: Array = skin.get("palette", [])
	var base_color: Color = palette[0] if palette.size() > 0 else Color(0.9, 0.9, 0.88)
	var block_color: Color = palette[1] if palette.size() > 1 else base_color
	var tower_color: Color = palette[2] if palette.size() > 2 else base_color
	preview_base_mesh.visible = false
	preview_block_mesh.visible = false
	preview_tower_mesh.visible = false
	_replace_preview_part(preview_base_viewport, factory, "base", base_color, Vector3(2.0, 1.1, 2.0), "SkinPreviewBase")
	_replace_preview_part(preview_block_viewport, factory, "block", block_color, Vector3(2.0, 2.0, 2.0), "SkinPreviewBlock")
	_replace_preview_part(preview_tower_viewport, factory, "tower_block", tower_color, Vector3(2.0, 4.0, 2.0), "SkinPreviewTower")


func _on_skin_changed(skin_id: String) -> void:
	preview_skin_id = skin_id
	update_skin_ui()
	if skin_popup != null and skin_popup.visible:
		refresh_skin_grid()
		update_skin_preview()


func open_history_popup() -> void:
	if history_popup == null:
		return
	play_sound("ui")
	show_popup(history_popup)
	refresh_history()


func close_history_popup() -> void:
	if history_popup != null:
		hide_popup(history_popup)


func refresh_history() -> void:
	history_runs = []
	history_page = 0
	var records := get_node_or_null("/root/RunRecords")
	if records != null:
		records.call("load_data")
		var records_value: Variant = records.call("get_runs")
		if records_value is Array:
			history_runs = records_value
	if history_runs.is_empty():
		var fallback: Array = load_runs_from_disk()
		if not fallback.is_empty():
			history_runs = fallback
	apply_history_mode()
	if history_mode == "career":
		render_career_panel()
	else:
		render_special_slots()
		render_history_page()


func toggle_history_mode() -> void:
	play_sound("ui")
	history_mode = "career" if history_mode == "runs" else "runs"
	history_page = 0
	refresh_history()


func apply_history_mode() -> void:
	var career_mode: bool = history_mode == "career"
	if history_special_slots != null:
		history_special_slots.visible = not career_mode
	if history_rows != null:
		history_rows.visible = not career_mode
	if history_nav != null:
		history_nav.visible = not career_mode
	if career_panel != null:
		career_panel.visible = career_mode
	if history_title_label != null:
		history_title_label.text = tr_key("history.title_career") if career_mode else tr_key("history.title_runs")
	if history_mode_button != null:
		history_mode_button.text = tr_key("history.mode_runs") if career_mode else tr_key("history.mode_career")


func render_career_panel() -> void:
	var records := get_node_or_null("/root/RunRecords")
	var stats: Dictionary = {}
	if records != null:
		stats = records.call("get_career_stats")
	if career_runs != null:
		career_runs.text = tr_key("career.runs") % [maxi(int(stats.get("runs", 0)), 0)]
	if career_score != null:
		career_score.text = tr_key("career.score") % [maxi(int(stats.get("score", 0)), 0)]
	if career_blocks != null:
		career_blocks.text = tr_key("career.blocks") % [maxi(int(stats.get("blocks", 0)), 0)]
	if career_duration != null:
		career_duration.text = tr_key("career.duration") % [format_duration(maxi(int(stats.get("duration_ms", 0)), 0))]
	if career_best_score != null:
		career_best_score.text = tr_key("career.best_score") % [maxi(int(stats.get("best_score", 0)), 0)]
	if career_best_rating != null:
		career_best_rating.text = tr_key("career.best_rating") % [maxi(int(stats.get("best_rating", 0)), 0)]
	if career_best_blocks != null:
		career_best_blocks.text = tr_key("career.best_blocks") % [maxi(int(stats.get("best_blocks", 0)), 0)]
	if career_best_prefix != null:
		career_best_prefix.text = tr_key("career.best_prefix") % [maxi(int(stats.get("best_prefix", 0)), 0)]
	if career_best_focus != null:
		career_best_focus.text = tr_key("career.best_focus") % [maxi(int(stats.get("best_focus", 0)), 0)]


func render_special_slots() -> void:
	if history_special_slots == null:
		return
	for child in history_special_slots.get_children():
		history_special_slots.remove_child(child)
		child.queue_free()
	var records := get_node_or_null("/root/RunRecords")
	if records == null:
		return
	var slots: Dictionary = records.call("get_special_slots")
	var titles: Dictionary = {
		"rating": skin_text("综合最高", "TOP RATING"),
		"blocks": skin_text("块数最高", "TOP BLOCKS"),
		"score": skin_text("分数最高", "TOP SCORE"),
	}
	for slot_value in ["rating", "blocks", "score"]:
		var slot_id: String = String(slot_value)
		var run: Variant = slots.get(slot_id, {})
		var run_id: String = ""
		var value_text: String = "—"
		var detail_text: String = tr_key("history.empty")
		if run is Dictionary:
			var entry: Dictionary = run
			run_id = String(entry.get("run_id", ""))
			if not run_id.is_empty():
				var score: int = int(entry.get("score", 0))
				var count: int = run_blocks_count(entry)
				var rating: int = run_rating(entry)
				if slot_id == "rating":
					value_text = "%d" % rating
				elif slot_id == "blocks":
					value_text = "%d" % count
				else:
					value_text = "%d" % score
				detail_text = "%s  ·  %d %s" % [format_duration(int(entry.get("duration_ms", 0))), count, skin_text("块", "BLOCKS")]
		var slot: Button = HISTORY_SPECIAL_SLOT_SCENE.instantiate() as Button
		var slot_data: Dictionary = {
			"title": String(titles.get(slot_id, "")),
			"value": value_text,
			"detail": detail_text,
			"disabled": run_id.is_empty(),
		}
		history_special_slots.add_child(slot)
		slot.call("configure", slot_data, history_item_palette)
		slot.pressed.connect(Callable(self, "on_history_run_pressed").bind(run_id))


func special_badge_text(run_id: String, slots: Dictionary) -> String:
	if run_id.is_empty():
		return ""
	var tags: Array[String] = []
	for slot_value in ["rating", "blocks", "score"]:
		var slot_id: String = String(slot_value)
		var run: Variant = slots.get(slot_id, {})
		if run is Dictionary and String((run as Dictionary).get("run_id", "")) == run_id:
			if slot_id == "rating":
				tags.append(skin_text("综合最高", "TOP RATING"))
			elif slot_id == "blocks":
				tags.append(skin_text("块数最高", "TOP BLOCKS"))
			else:
				tags.append(skin_text("分数最高", "TOP SCORE"))
	if tags.is_empty():
		return ""
	return " · ".join(tags)


func history_page_count() -> int:
	return maxi(1, int(ceil(float(history_runs.size()) / float(HISTORY_PAGE_SIZE))))


func render_history_page() -> void:
	var records := get_node_or_null("/root/RunRecords")
	var slots: Dictionary = {}
	if records != null:
		var slots_value: Variant = records.call("get_special_slots")
		if slots_value is Dictionary:
			slots = slots_value
	for child in history_rows.get_children():
		history_rows.remove_child(child)
		child.queue_free()
	var page_count := history_page_count()
	history_page = clampi(history_page, 0, page_count - 1)
	history_page_label.text = "%d/%d" % [history_page + 1, page_count]
	history_prev_button.disabled = history_page <= 0
	history_next_button.disabled = history_page >= page_count - 1
	if history_runs.is_empty():
		var empty_button := Button.new()
		empty_button.disabled = true
		empty_button.text = tr_key("history.empty")
		history_rows.add_child(empty_button)
		return
	var start := history_page * HISTORY_PAGE_SIZE
	var end := mini(start + HISTORY_PAGE_SIZE, history_runs.size())
	for i in range(start, end):
		var run: Variant = history_runs[i]
		if not (run is Dictionary):
			continue
		var entry: Dictionary = run
		var score: int = int(entry.get("score", 0))
		var duration: String = format_duration(int(entry.get("duration_ms", 0)))
		var count: int = run_blocks_count(entry)
		var rating: int = run_rating(entry)
		var run_id: String = String(entry.get("run_id", ""))
		var revived_text: String = tr_key("history.item_revived") if bool(entry.get("revived", false)) else ""
		var item: PanelContainer = HISTORY_ITEM_SCENE.instantiate() as PanelContainer
		var item_data: Dictionary = {
			"run_id": run_id,
			"index": "#%d" % (i + 1),
			"title": skin_text("%d 分", "%d PTS") % score,
			"detail": tr_key("history.item_detail") % [duration, count, rating],
			"best": special_badge_text(run_id, slots),
			"revived": revived_text,
			"view": skin_text("查看", "VIEW"),
			"delete": skin_text("删除", "DELETE"),
		}
		history_rows.add_child(item)
		item.call("configure", item_data, history_item_palette)
		item.connect("replay_requested", Callable(self, "on_history_run_pressed"))
		item.connect("delete_requested", Callable(self, "delete_history_run"))


func change_history_page(delta: int) -> void:
	history_page = clampi(history_page + delta, 0, history_page_count() - 1)
	render_history_page()


func on_history_run_pressed(run_id: String) -> void:
	if run_id.is_empty():
		return
	var manager := get_node_or_null("/root/RunRecords")
	if manager != null:
		manager.call("start_replay", run_id)
	flash_to_scene("res://scenes/stack_jump.tscn")


func delete_history_run(run_id: String) -> void:
	if run_id.is_empty():
		return
	play_sound("ui")
	var manager := get_node_or_null("/root/RunRecords")
	if manager != null:
		manager.call("delete_run", run_id)
	refresh_history()


func open_best_replay() -> void:
	var manager := get_node_or_null("/root/RunRecords")
	if manager == null:
		return
	var run_id: String = String(manager.call("get_best_run_id"))
	if run_id.is_empty():
		return
	manager.call("start_replay", run_id)
	flash_to_scene("res://scenes/stack_jump.tscn")


func load_runs_from_disk() -> Array:
	var record_file := "user://run_records.json"
	if not FileAccess.file_exists(record_file):
		return []
	var file := FileAccess.open(record_file, FileAccess.READ)
	if file == null:
		return []
	var text := file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return []
	var source: Variant = (parsed as Dictionary).get("runs", [])
	if not (source is Array):
		return []
	var result: Array = []
	for entry in source:
		if entry is Dictionary:
			result.append(entry)
	return result


func run_blocks_count(entry: Dictionary) -> int:
	var count: int = int(entry.get("blocks_count", 0))
	if count > 0:
		return count
	var block_entries: Variant = entry.get("blocks", [])
	if block_entries is Array:
		return (block_entries as Array).size()
	return 0


func run_rating(entry: Dictionary) -> int:
	var stored: int = int(entry.get("rating", -1))
	if stored >= 0:
		return stored
	var records := get_node_or_null("/root/RunRecords")
	if records == null:
		return 0
	return int(records.call(
		"calculate_rating",
		int(entry.get("score", 0)),
		run_blocks_count(entry),
		int(entry.get("duration_ms", 0))
	))


func format_duration(msec: int) -> String:
	var total: int = maxi(0, int(float(msec) / 1000.0))
	var minutes: int = floori(float(total) / 60.0)
	return "%02d:%02d" % [minutes, total % 60]


func play_sound(sound_name: String) -> void:
	var manager := get_node_or_null("/root/SoundManager")
	if manager != null:
		manager.call("play", sound_name)


func update_music_ui() -> void:
	if music_button == null:
		return
	var enabled := true
	var manager := get_node_or_null("/root/SoundManager")
	if manager != null:
		enabled = bool(manager.call("is_music_enabled"))
	music_button.text = tr_key("menu.music_on" if enabled else "menu.music_off")


func toggle_music() -> void:
	var settings := get_node_or_null("/root/SettingsManager")
	if settings != null:
		settings.call("toggle_music")
		return
	play_sound("ui")
	var manager := get_node_or_null("/root/SoundManager")
	if manager != null:
		manager.call("toggle_music")
	update_music_ui()


func toggle_scene_mode() -> void:
	var settings := get_node_or_null("/root/SettingsManager")
	if settings != null:
		settings.call("toggle_scene_mode")
		return
	play_sound("ui")
	var manager := get_node_or_null("/root/SkinManager")
	if manager != null:
		manager.call("toggle_scene_mode")
	update_scene_mode_ui()


func _on_scene_mode_changed(_mode: String) -> void:
	update_scene_mode_ui()


func update_scene_mode_ui() -> void:
	if theme_button == null:
		return
	var manager := get_node_or_null("/root/SkinManager")
	if manager == null:
		return
	var night := bool(manager.call("is_night_mode"))
	theme_button.text = tr_key("menu.theme_night" if night else "menu.theme_day")
	var palette: Dictionary = manager.call("get_night_scene_palette" if night else "get_day_menu_palette")
	history_item_palette = palette.duplicate()
	var panel_bg: Color = palette.get("ui_panel_bg", Color(1.0, 1.0, 0.99, 0.92))
	var panel_border: Color = palette.get("ui_panel_border", Color(0.82, 0.86, 0.85, 0.75))
	var ui_text_color: Color = palette.get("ui_text", Color(0.16, 0.19, 0.2, 1.0))
	achievement_row_bg = panel_bg
	achievement_row_border = panel_border
	achievement_row_text = ui_text_color
	var caption_color: Color = palette.get("ui_caption", Color(0.42, 0.46, 0.47, 1.0))
	var hint_text: Color = palette.get("ui_hint_text", Color(1.0, 1.0, 1.0, 1.0))
	var accent_color: Color = palette.get("ui_accent", ACCENT_COLOR)
	var accent_pressed := accent_color.darkened(0.12) if not night else accent_color.lightened(0.04)
	var accent_hover := accent_color.lightened(0.12)
	var guide_bg: Color = palette.get("ui_guide_bg", Color(0.78, 0.82, 0.81, 1.0))
	var guide_pressed: Color = palette.get("ui_guide_pressed", Color(0.69, 0.74, 0.73, 1.0))
	var guide_hover: Color = palette.get("ui_guide_hover", Color(0.84, 0.87, 0.86, 1.0))
	var lang_bg: Color = palette.get("ui_lang_bg", Color(0.91, 0.93, 0.92, 1.0))
	var lang_pressed: Color = palette.get("ui_lang_pressed", Color(0.84, 0.88, 0.87, 1.0))
	var lang_hover: Color = palette.get("ui_lang_hover", Color(0.96, 0.97, 0.96, 1.0))
	var bg_material := background_rect.material as ShaderMaterial
	if bg_material != null:
		bg_material.set_shader_parameter("base_color", palette.get("menu_background", Color(0.95, 0.96, 0.95, 1)))
		bg_material.set_shader_parameter("gradient_bottom", palette.get("menu_gradient_bottom", Color(0.88, 0.90, 0.90, 1)))
		bg_material.set_shader_parameter("paper_color", palette.get("menu_paper", Color(1, 1, 0.99, 0.3)))
		bg_material.set_shader_parameter("mint_color", palette.get("menu_mint", Color(0.36, 0.64, 0.61, 0.2)))
		bg_material.set_shader_parameter("ink_color", palette.get("menu_ink", Color(0.16, 0.19, 0.2, 0.07)))
	var rect_color: Color = palette.get("menu_background", Color(0.95, 0.96, 0.95, 1))
	background_rect.color = rect_color
	popup_dim.color = palette.get("ui_dim", Color(0.08, 0.1, 0.1, 0.62))
	for panel in [settings_popup, achievements_popup, skin_popup, privacy_popup, history_popup]:
		_set_style(panel.get_theme_stylebox("panel") as StyleBoxFlat, panel_bg, panel_border)
	for button in [play_button, privacy_accept_button]:
		_set_button_style(button, accent_color, accent_pressed, accent_hover, accent_color)
	for button in [skin_button, history_button, quality_button, skin_apply_button, history_mode_button, history_close_button, privacy_decline_button]:
		_set_button_style(button, guide_bg, guide_pressed, guide_hover, panel_border)
	for button in [settings_button, settings_close_button, achievements_button, achievements_close_button, language_button, privacy_button, music_button, theme_button, skin_close_button, skin_prev_button, skin_next_button, history_prev_button, history_next_button]:
		_set_button_style(button, lang_bg, lang_pressed, lang_hover, panel_border)
	for button in [play_button, privacy_accept_button, skin_apply_button]:
		_set_button_text(button, hint_text)
	for button in [skin_button, history_button, settings_button, settings_close_button, achievements_button, achievements_close_button, language_button, privacy_button, music_button, theme_button, quality_button, skin_close_button, skin_prev_button, skin_next_button, history_mode_button, history_close_button, history_prev_button, history_next_button, privacy_decline_button]:
		_set_button_text(button, ui_text_color)
	var disabled_text := Color(ui_text_color.r, ui_text_color.g, ui_text_color.b, ui_text_color.a * 0.45)
	for button in [skin_prev_button, skin_next_button, history_prev_button, history_next_button]:
		button.add_theme_color_override("font_disabled_color", disabled_text)
	_set_font_color(title_label, ui_text_color)
	_set_font_color(settings_title_label, caption_color)
	_set_font_color(achievements_title_label, caption_color)
	_set_font_color(skin_title_label, caption_color)
	_set_font_color(privacy_body_label, caption_color)
	_set_font_color(history_title_label, caption_color)
	_set_font_color(history_page_label, caption_color)
	for label in [career_runs, career_score, career_blocks, career_duration, career_best_score, career_best_rating, career_best_blocks, career_best_prefix, career_best_focus]:
		_set_font_color(label, caption_color)
	_set_font_color(skin_page_value_label, caption_color)
	_set_font_color(preview_base_label, caption_color)
	_set_font_color(preview_block_label, caption_color)
	_set_font_color(preview_tower_label, caption_color)
	if achievements_popup != null and achievements_popup.visible:
		refresh_achievements()
	if history_popup != null and history_popup.visible:
		refresh_history()


func _set_style(style: StyleBoxFlat, bg: Color, border: Color) -> void:
	if style == null:
		return
	style.bg_color = bg
	style.border_color = border


func _set_button_style(button: Button, normal_bg: Color, pressed_bg: Color, hover_bg: Color, border: Color) -> void:
	if button == null:
		return
	_set_style(button.get_theme_stylebox("normal") as StyleBoxFlat, normal_bg, border)
	_set_style(button.get_theme_stylebox("pressed") as StyleBoxFlat, pressed_bg, border)
	_set_style(button.get_theme_stylebox("hover") as StyleBoxFlat, hover_bg, border)


func _set_font_color(control: Control, color: Color) -> void:
	if control != null:
		control.add_theme_color_override("font_color", color)


func _set_button_text(button: Button, color: Color) -> void:
	if button == null:
		return
	button.add_theme_color_override("font_color", color)
	button.add_theme_color_override("font_pressed_color", color)
	button.add_theme_color_override("font_hover_color", color)


func update_privacy_labels() -> void:
	if privacy_body_label != null:
		privacy_body_label.text = tr_key("privacy.title") + "\n\n" + tr_key("privacy.body")
	if privacy_accept_button != null:
		privacy_accept_button.text = tr_key("privacy.keep" if privacy_reopening else "privacy.accept")
	if privacy_decline_button != null:
		privacy_decline_button.text = tr_key("privacy.withdraw" if privacy_reopening else "privacy.decline")


func maybe_show_privacy() -> void:
	var config := ConfigFile.new()
	if config.load(PRIVACY_CONFIG) == OK and config.has_section_key("privacy", "choice"):
		return
	if privacy_popup == null:
		return
	privacy_reopening = false
	settings_reopening = false
	update_privacy_labels()
	show_popup(privacy_popup)
	play_sound("privacy")


func open_privacy_popup() -> void:
	if privacy_popup == null:
		return
	play_sound("ui")
	var config := ConfigFile.new()
	privacy_reopening = config.load(PRIVACY_CONFIG) == OK and config.has_section_key("privacy", "choice")
	settings_reopening = settings_popup != null and settings_popup.visible
	update_privacy_labels()
	show_popup(privacy_popup)


func choose_privacy(accepted: bool) -> void:
	var withdrawing := privacy_reopening and not accepted
	if withdrawing:
		clear_local_data()
		var settings := get_node_or_null("/root/SettingsManager")
		if settings != null:
			settings.call("reset_after_privacy_clear")
	var config := ConfigFile.new()
	config.load(PRIVACY_CONFIG)
	config.set_value("privacy", "accepted", accepted)
	config.set_value("privacy", "choice", "accepted" if accepted else "declined")
	config.save(PRIVACY_CONFIG)
	privacy_reopening = false
	if privacy_popup != null:
		hide_popup(privacy_popup)
	if settings_reopening and settings_popup != null:
		settings_reopening = false
		popup_dim.visible = true
		settings_popup.visible = true
		settings_popup.move_to_front()
	else:
		settings_reopening = false
	play_sound("ui")


func clear_local_data() -> void:
	var records := get_node_or_null("/root/RunRecords")
	if records != null:
		records.call("clear_all_data")
	var achievements := get_node_or_null("/root/AchievementManager")
	if achievements != null:
		achievements.call("reset_all")
	var sound := get_node_or_null("/root/SoundManager")
	if sound != null:
		sound.call("reset_music_preference")
	var manager := get_node_or_null("/root/SkinManager")
	if manager != null:
		manager.call("select_skin", "")
	for path in ["user://locale.cfg", "user://settings.cfg", "user://tutorial.cfg", "user://music.cfg"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	current_locale = default_locale()
	TranslationServer.set_locale(current_locale)
	apply_translations()


func get_transition_flash_color() -> Color:
	var manager := get_node_or_null("/root/SkinManager")
	if manager != null:
		return manager.call("get_transition_flash_color")
	return Color(1, 1, 1, 1)


func load_game_scene(scene_path: String) -> PackedScene:
	var packed := ResourceLoader.load_threaded_get(scene_path) as PackedScene
	if packed == null:
		packed = load(scene_path) as PackedScene
	return packed


func add_intro_flash() -> void:
	flash_overlay.color = get_transition_flash_color()
	flash_overlay.move_to_front()
	flash_overlay.visible = true
	flash_overlay.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_property(flash_overlay, "modulate:a", 0.0, 0.28)


func flash_to_scene(scene_path: String) -> void:
	if transition_busy:
		return
	var manager := get_node_or_null("/root/SkinManager")
	if manager != null:
		transition_busy = true
		manager.call("flash_to_scene", scene_path)
		return
	var packed := load_game_scene(scene_path)
	if packed == null:
		return
	play_sound("ui")
	transition_busy = true
	flash_overlay.color = get_transition_flash_color()
	flash_overlay.move_to_front()
	flash_overlay.visible = true
	flash_overlay.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(flash_overlay, "modulate:a", 1.0, 0.16)
	tween.tween_callback(go_to_scene.bind(packed))


func go_to_scene(packed: PackedScene) -> void:
	get_tree().change_scene_to_packed(packed)


func start_game() -> void:
	flash_to_scene(GAME_SCENE_PATH)


func _unhandled_input(event: InputEvent) -> void:
	if privacy_popup != null and privacy_popup.visible:
		if privacy_reopening and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			privacy_reopening = false
			hide_popup(privacy_popup)
		return
	if settings_popup != null and settings_popup.visible:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			close_settings_popup()
		return
	if achievements_popup != null and achievements_popup.visible:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			close_achievements_popup()
		return
	if history_popup != null and history_popup.visible:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			close_history_popup()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if skin_popup != null and skin_popup.visible:
			if event.keycode == KEY_ESCAPE:
				close_skin_popup()
			return
		if event.keycode == KEY_ENTER:
			start_game()
