# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 跳跃堆塔项目作者
# 本程序为自由软件：可依据 AGPL-3.0 再分发与修改；详见 LICENSE。
# 代码由 opencode/big-pickle 生成；项目实际开始开发时间：2026-11-27 00:46（本地时间）。
class_name StackUI
extends CanvasLayer

signal restart_requested
signal menu_requested
signal pause_toggled
signal flash_peak
signal flash_finished
signal tutorial_dismissed
signal revive_requested
signal revive_declined
signal settings_opened
signal settings_closed

const FLASH_IN_SECONDS: float = 0.16
const FLASH_OUT_SECONDS: float = 0.26
const RESULT_BUTTON_RISE: float = 120.0

@onready var time_caption: Label = $Header/TimeCaption
@onready var score_caption: Label = $Header/ScoreCaption
@onready var score_value: Label = $Header/ScoreValue
@onready var time_value: Label = $Header/TimeValue
@onready var pause_button: Button = $Header/PauseButton
@onready var settings_button: Button = $Header/SettingsButton
@onready var settings_popup: Control = $SettingsPopup
@onready var settings_title: Label = $SettingsPopup/Card/SettingsVBox/HeaderHBox/Title
@onready var settings_close_button: Button = $SettingsPopup/Card/SettingsVBox/HeaderHBox/CloseButton
@onready var settings_language_button: Button = $SettingsPopup/Card/SettingsVBox/SettingsRows/LanguageButton
@onready var settings_music_button: Button = $SettingsPopup/Card/SettingsVBox/SettingsRows/MusicButton
@onready var settings_theme_button: Button = $SettingsPopup/Card/SettingsVBox/SettingsRows/ThemeButton
@onready var settings_quality_button: Button = $SettingsPopup/Card/SettingsVBox/SettingsRows/QualityButton
@onready var charge_caption: Label = $ChargeHud/ChargeCaption
@onready var charge_hint: Label = $ChargeHud/ChargeHint
@onready var charge_hud: Panel = $ChargeHud
@onready var charge_bar: ProgressBar = $ChargeHud/ChargeBar
@onready var charge_marker: ColorRect = $ChargeHud/ChargeBar/ChargeMarker
@onready var perfect_start_top: Label = $ChargeHud/ChargeBar/PerfectStartTop
@onready var perfect_end_top: Label = $ChargeHud/ChargeBar/PerfectEndTop
@onready var perfect_start_bottom: Label = $ChargeHud/ChargeBar/PerfectStartBottom
@onready var perfect_end_bottom: Label = $ChargeHud/ChargeBar/PerfectEndBottom
@onready var hint_label: Label = $HintBg/HintLabel
@onready var feedback_label: Label = $FeedbackLabel
@onready var game_over_panel: Control = $GameOverPanel
@onready var retry_button: Button = $GameOverPanel/RetryButton
@onready var menu_button: Button = $GameOverPanel/MenuButton
@onready var revive_panel: Control = $RevivePanel
@onready var revive_title: Label = $RevivePanel/Card/Title
@onready var revive_body: Label = $RevivePanel/Card/Body
@onready var revive_button: Button = $RevivePanel/Card/ReviveButton
@onready var revive_decline_button: Button = $RevivePanel/Card/DeclineButton
@onready var flash_layer: ColorRect = $FlashLayer
@onready var tutorial_panel: Control = $TutorialPanel
@onready var tutorial_dim: ColorRect = $TutorialPanel/Dim
@onready var tutorial_title: Label = $TutorialPanel/Card/Title
@onready var tutorial_body: Label = $TutorialPanel/Card/Body
@onready var tutorial_button: Button = $TutorialPanel/Card/GotItButton

var result_buttons: Array[Button] = []
var scene_palette: Dictionary = {}
var night_mode: bool = false
var feedback_timer: float = 0.0
var time_blink_time: float = 0.0
var paused_state: bool = false
var replay_mode: bool = false
var replay_restore_skin: bool = false
var charge_suppressed: bool = false
var charge_hud_base_y: float = 0.0
var charge_tween: Tween = null


func _ready() -> void:
	var settings := get_node_or_null("/root/SettingsManager")
	if settings != null:
		settings.connect("locale_changed", Callable(self, "_on_locale_changed"))
		settings.connect("quality_changed", Callable(self, "_on_quality_changed"))


func setup() -> void:
	apply_translations()
	charge_hud_base_y = charge_hud.position.y
	result_buttons = [retry_button, menu_button]
	for button in result_buttons:
		button.set_meta("base_offset_top", button.offset_top)
		button.set_meta("base_offset_bottom", button.offset_bottom)
	retry_button.pressed.connect(func() -> void: restart_requested.emit())
	menu_button.pressed.connect(func() -> void: menu_requested.emit())
	revive_button.pressed.connect(func() -> void: revive_requested.emit())
	revive_decline_button.pressed.connect(func() -> void: revive_declined.emit())
	pause_button.pressed.connect(func() -> void: pause_toggled.emit())
	settings_button.pressed.connect(open_settings_popup)
	settings_close_button.pressed.connect(close_settings_popup)
	settings_language_button.pressed.connect(toggle_language)
	settings_music_button.pressed.connect(toggle_music)
	settings_theme_button.pressed.connect(toggle_scene_mode)
	settings_quality_button.pressed.connect(cycle_quality)
	tutorial_button.pressed.connect(func() -> void: tutorial_dismissed.emit())


func apply_translations() -> void:
	time_caption.text = tr("ui.time")
	score_caption.text = tr("ui.score")
	charge_caption.text = tr("ui.charge")
	charge_hint.text = tr("ui.band_perfect")
	retry_button.text = tr("ui.retry")
	menu_button.text = tr("ui.main_menu")
	revive_title.text = tr("ui.revive_title")
	revive_body.text = tr("ui.revive_body")
	revive_button.text = tr("ui.revive")
	revive_decline_button.text = tr("ui.revive_decline")
	tutorial_title.text = tr("tutorial.title")
	tutorial_body.text = tr("tutorial.body")
	tutorial_button.text = tr("tutorial.got_it")
	update_settings_ui()
	set_pause_display(paused_state, replay_mode, replay_restore_skin)


func _is_zh() -> bool:
	var settings := get_node_or_null("/root/SettingsManager")
	if settings != null:
		return String(settings.get("current_locale")) != "en"
	return TranslationServer.get_locale().begins_with("zh")


func update_settings_ui() -> void:
	var zh := _is_zh()
	settings_button.text = "设置" if zh else "SETTINGS"
	settings_title.text = "设置" if zh else "SETTINGS"
	settings_close_button.text = "关闭" if zh else "CLOSE"
	settings_language_button.text = "EN" if zh else "中文"
	var music_enabled := true
	var sound := get_node_or_null("/root/SoundManager")
	if sound != null:
		music_enabled = bool(sound.call("is_music_enabled"))
	settings_music_button.text = ("音乐：开" if music_enabled else "音乐：关") if zh else ("MUSIC: ON" if music_enabled else "MUSIC: OFF")
	var night := false
	var skin := get_node_or_null("/root/SkinManager")
	if skin != null:
		night = bool(skin.call("is_night_mode"))
	settings_theme_button.text = ("暗夜模式" if night else "日间模式") if zh else ("MODE: NIGHT" if night else "MODE: DAY")
	var level := 1
	var settings := get_node_or_null("/root/SettingsManager")
	if settings != null:
		level = int(settings.get("quality"))
	var quality_names_zh := ["低", "中", "高"]
	var quality_names_en := ["LOW", "MEDIUM", "HIGH"]
	var names := quality_names_zh if zh else quality_names_en
	settings_quality_button.text = ("画质: %s" if zh else "QUALITY: %s") % names[clampi(level, 0, 2)]


func open_settings_popup() -> void:
	if settings_popup == null:
		return
	update_settings_ui()
	settings_popup.visible = true
	settings_popup.move_to_front()
	settings_opened.emit()


func close_settings_popup() -> void:
	if settings_popup == null or not settings_popup.visible:
		return
	settings_popup.visible = false
	settings_closed.emit()


func toggle_language() -> void:
	var settings := get_node_or_null("/root/SettingsManager")
	if settings != null:
		settings.call("toggle_locale")
		return
	if _is_zh():
		TranslationServer.set_locale("en")
	else:
		TranslationServer.set_locale("zh_CN")
	apply_translations()


func toggle_music() -> void:
	var settings := get_node_or_null("/root/SettingsManager")
	if settings != null:
		settings.call("toggle_music")
	else:
		var sound := get_node_or_null("/root/SoundManager")
		if sound != null:
			sound.call("toggle_music")
	update_settings_ui()


func toggle_scene_mode() -> void:
	var settings := get_node_or_null("/root/SettingsManager")
	if settings != null:
		settings.call("toggle_scene_mode")
	else:
		var skin := get_node_or_null("/root/SkinManager")
		if skin != null:
			skin.call("toggle_scene_mode")
	update_settings_ui()


func cycle_quality() -> void:
	var settings := get_node_or_null("/root/SettingsManager")
	if settings != null:
		settings.call("cycle_quality")
	update_settings_ui()


func _on_locale_changed(_locale: String) -> void:
	apply_translations()


func _on_quality_changed(_level: int) -> void:
	update_settings_ui()


func _unhandled_input(event: InputEvent) -> void:
	if settings_popup == null or not settings_popup.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close_settings_popup()
		get_viewport().set_input_as_handled()


func apply_scene_palette(palette: Dictionary, night: bool) -> void:
	scene_palette = palette.duplicate()
	night_mode = night
	var panel_bg: Color = palette.get("ui_panel_bg", Color(1.0, 1.0, 0.99, 0.92))
	var panel_border: Color = palette.get("ui_panel_border", Color(0.82, 0.86, 0.85, 0.75))
	var text_color: Color = palette.get("ui_text", Color(0.16, 0.19, 0.2, 1.0))
	var caption_color: Color = palette.get("ui_caption", Color(0.42, 0.46, 0.47, 1.0))
	var accent_color: Color = palette.get("ui_accent", Color(0.36, 0.64, 0.61, 1.0))
	var bar_bg: Color = palette.get("ui_bar_bg", Color(0.88, 0.91, 0.9, 0.96))
	var hint_bg: Color = palette.get("ui_hint_bg", Color(0.16, 0.19, 0.2, 0.84))
	var hint_text: Color = palette.get("ui_hint_text", Color(1.0, 1.0, 1.0, 1.0))
	var dim_color: Color = palette.get("ui_dim", Color(0.08, 0.1, 0.1, 0.62))
	var accent_hover := accent_color.lightened(0.14)
	var accent_deep := accent_color.lightened(0.14) if night else accent_color.darkened(0.18)
	var panel_border_soft := Color(panel_border.r, panel_border.g, panel_border.b, 0.75)
	var bar_border := Color(accent_color.r, accent_color.g, accent_color.b, 0.55)
	var hint_border := Color(hint_text.r, hint_text.g, hint_text.b, 0.12 if night else 0.08)
	var pressed_bg := Color(accent_color.r, accent_color.g, accent_color.b, 0.96)
	var hover_bg := Color(accent_hover.r, accent_hover.g, accent_hover.b, 0.96)
	var retry_bg := Color(hint_bg.r, hint_bg.g, hint_bg.b, 1.0)
	var outline_color := Color(dim_color.r, dim_color.g, dim_color.b, 0.62)
	_set_style($Header.get_theme_stylebox("panel") as StyleBoxFlat, panel_bg, panel_border)
	_set_style($ChargeHud.get_theme_stylebox("panel") as StyleBoxFlat, panel_bg, panel_border)
	_set_style($TutorialPanel/Card.get_theme_stylebox("panel") as StyleBoxFlat, panel_bg, panel_border)
	_set_style($RevivePanel/Card.get_theme_stylebox("panel") as StyleBoxFlat, panel_bg, panel_border)
	_set_style(pause_button.get_theme_stylebox("normal") as StyleBoxFlat, panel_bg, panel_border_soft)
	_set_style(pause_button.get_theme_stylebox("pressed") as StyleBoxFlat, pressed_bg, accent_color)
	_set_style(pause_button.get_theme_stylebox("hover") as StyleBoxFlat, hover_bg, accent_color)
	_set_style(charge_bar.get_theme_stylebox("background") as StyleBoxFlat, bar_bg, bar_border)
	_set_style(charge_bar.get_theme_stylebox("fill") as StyleBoxFlat, accent_color, accent_color)
	var hint_parent := hint_label.get_parent() as Control
	if hint_parent != null:
		_set_style(hint_parent.get_theme_stylebox("panel") as StyleBoxFlat, hint_bg, hint_border)
	for button in [retry_button, tutorial_button, revive_decline_button]:
		_set_style(button.get_theme_stylebox("normal") as StyleBoxFlat, retry_bg, retry_bg)
		_set_style(button.get_theme_stylebox("pressed") as StyleBoxFlat, accent_color, accent_color)
		_set_style(button.get_theme_stylebox("hover") as StyleBoxFlat, accent_hover, accent_hover)
	for button in [menu_button, revive_button]:
		_set_style(button.get_theme_stylebox("normal") as StyleBoxFlat, panel_bg, panel_border_soft)
		_set_style(button.get_theme_stylebox("pressed") as StyleBoxFlat, pressed_bg, accent_color)
		_set_style(button.get_theme_stylebox("hover") as StyleBoxFlat, hover_bg, accent_color)
	_set_label_color(time_caption, caption_color)
	_set_label_color(score_caption, caption_color)
	_set_label_color(time_value, text_color)
	_set_label_color(score_value, text_color)
	_set_label_color(charge_caption, text_color)
	_set_label_color(charge_hint, caption_color)
	_set_label_color(hint_label, hint_text)
	_set_label_color(feedback_label, hint_text)
	_set_label_color(tutorial_title, text_color)
	_set_label_color(tutorial_body, caption_color)
	_set_label_color(revive_title, text_color)
	_set_label_color(revive_body, caption_color)
	for triangle in [perfect_start_top, perfect_end_top, perfect_start_bottom, perfect_end_bottom]:
		_set_label_color(triangle, accent_deep)
	_set_button_colors(pause_button, text_color, accent_hover)
	_set_button_colors(retry_button, hint_text, hint_text)
	_set_button_colors(menu_button, text_color, text_color)
	_set_button_colors(revive_button, text_color, text_color)
	_set_button_colors(revive_decline_button, hint_text, hint_text)
	_set_button_colors(tutorial_button, hint_text, hint_text)
	feedback_label.add_theme_color_override("font_outline_color", outline_color)
	charge_marker.color = Color(accent_color.r, accent_color.g, accent_color.b, 0.42)
	if tutorial_dim != null:
		tutorial_dim.color = dim_color
	var revive_dim := $RevivePanel/Dim as ColorRect
	if revive_dim != null:
		revive_dim.color = dim_color


func _set_style(style: StyleBoxFlat, bg: Color, border: Color) -> void:
	if style == null:
		return
	style.bg_color = bg
	style.border_color = border


func _set_label_color(label: Label, color: Color) -> void:
	if label != null:
		label.add_theme_color_override("font_color", color)


func _set_button_colors(button: Button, color: Color, hover: Color) -> void:
	if button == null:
		return
	button.add_theme_color_override("font_color", color)
	button.add_theme_color_override("font_pressed_color", color)
	button.add_theme_color_override("font_hover_color", hover)


func reset(keep_flash: bool = false) -> void:
	paused_state = false
	replay_mode = false
	replay_restore_skin = false
	if charge_tween != null and charge_tween.is_valid():
		charge_tween.kill()
	charge_suppressed = false
	charge_hud.position.y = charge_hud_base_y
	charge_hud.modulate.a = 1.0
	charge_hud.visible = true
	set_score(0)
	set_time(0)
	time_value.modulate.a = 1.0
	time_blink_time = 0.0
	set_pause_display(false, false, false)
	charge_bar.visible = true
	charge_bar.value = 0.0
	set_charge_marker(0.0, 0.0)
	set_hint_text(tr("ui.charge_hint"))
	set_hint_visible(true)
	feedback_label.text = ""
	feedback_label.visible = false
	feedback_label.modulate.a = 1.0
	feedback_timer = 0.0
	game_over_panel.visible = false
	hide_revive_panel()
	revive_button.disabled = true
	prepare_result_buttons()
	if not keep_flash:
		hide_flash()


func set_score(value: int) -> void:
	score_value.text = "%02d" % value


func set_time(msec: int) -> void:
	var clamped: int = maxi(msec, 0)
	var minutes: int = clamped / 60000
	var seconds: int = (clamped / 1000) % 60
	var millis: int = clamped % 1000
	time_value.text = "%02d:%02d.%03d" % [minutes, seconds, millis]


func tick_time_blink(delta: float, blinking: bool, speed: float = 6.0) -> void:
	time_blink_time += delta
	var alpha: float = 1.0
	if blinking:
		var wave: float = (sin(time_blink_time * speed) + 1.0) * 0.5
		alpha = lerpf(0.32, 1.0, wave)
	time_value.modulate.a = alpha


func set_pause_text(paused: bool) -> void:
	set_pause_display(paused, replay_mode, replay_restore_skin)


func set_pause_display(paused: bool, replay: bool = false, restore_skin: bool = false) -> void:
	paused_state = paused
	replay_mode = replay
	replay_restore_skin = restore_skin
	if replay:
		pause_button.text = tr("replay.skin_original" if restore_skin else "replay.skin_current")
	else:
		pause_button.text = tr("ui.resume" if paused else "ui.pause")


func set_charge_suppressed(value: bool, immediate: bool = false) -> void:
	if charge_hud == null or value == charge_suppressed:
		return
	charge_suppressed = value
	if charge_tween != null and charge_tween.is_valid():
		charge_tween.kill()
	if value:
		charge_hud.visible = true
		charge_hud.position.y = charge_hud_base_y
		charge_hud.modulate.a = 1.0
		if immediate:
			charge_hud.visible = false
			return
		charge_tween = create_tween()
		charge_tween.tween_property(charge_hud, "modulate:a", 0.0, 0.18)
		charge_tween.parallel().tween_property(charge_hud, "position:y", charge_hud_base_y + 28.0, 0.18)
		charge_tween.tween_callback(_finish_charge_suppression)
	else:
		charge_hud.position.y = charge_hud_base_y
		charge_hud.modulate.a = 1.0
		charge_hud.visible = true


func _finish_charge_suppression() -> void:
	if charge_suppressed and charge_hud != null:
		charge_hud.visible = false


func set_charge_value(value: float) -> void:
	if charge_suppressed:
		return
	charge_bar.value = value


func set_charge_marker(required: float, half_window: float) -> void:
	var start: float = clampf(required - half_window, 0.0, 1.0)
	var end: float = clampf(required + half_window, 0.0, 1.0)
	charge_marker.anchor_left = start
	charge_marker.anchor_right = end
	charge_marker.offset_left = 0.0
	charge_marker.offset_right = 0.0
	place_perfect_triangle(perfect_start_top, start)
	place_perfect_triangle(perfect_end_top, end)
	place_perfect_triangle(perfect_start_bottom, start)
	place_perfect_triangle(perfect_end_bottom, end)


func place_perfect_triangle(node: Control, ratio: float) -> void:
	if node == null:
		return
	node.anchor_left = ratio
	node.anchor_right = ratio


func set_hint_text(value: String) -> void:
	hint_label.text = value


func set_hint_visible(value: bool) -> void:
	hint_label.get_parent().visible = value


func show_feedback(text: String, color: Color) -> void:
	feedback_label.text = text
	feedback_label.modulate = _feedback_color(color)
	feedback_label.visible = true
	feedback_timer = 0.85


func _feedback_color(color: Color) -> Color:
	if not night_mode:
		return color
	var bright := color.lightened(0.58)
	if bright.get_luminance() < 0.62:
		var accent: Color = scene_palette.get("ui_accent", Color(0.55, 0.86, 0.82, 1.0))
		bright = accent
	return Color(bright.r, bright.g, bright.b, color.a)


func tick_feedback(delta: float) -> void:
	if feedback_timer <= 0.0:
		return
	feedback_timer = max(feedback_timer - delta, 0.0)
	feedback_label.modulate.a = clampf(feedback_timer / 0.35, 0.0, 1.0)
	if feedback_timer <= 0.0:
		feedback_label.visible = false


func hide_feedback() -> void:
	feedback_label.visible = false
	feedback_label.text = ""
	feedback_label.modulate.a = 1.0
	feedback_timer = 0.0


func prepare_result_buttons() -> void:
	game_over_panel.visible = false
	for button in result_buttons:
		var top: float = button.get_meta("base_offset_top")
		var bottom: float = button.get_meta("base_offset_bottom")
		button.offset_top = top + RESULT_BUTTON_RISE
		button.offset_bottom = bottom + RESULT_BUTTON_RISE
		button.modulate.a = 0.0


func show_result_buttons() -> void:
	if settings_popup != null:
		settings_popup.visible = false
	game_over_panel.visible = true


func show_pause_buttons() -> void:
	game_over_panel.visible = true
	set_result_progress(1.0)


func hide_result_panel() -> void:
	game_over_panel.visible = false


func set_revive_available(enabled: bool) -> void:
	revive_button.disabled = not enabled
	revive_button.tooltip_text = "" if enabled else tr("ui.revive_unavailable")


func show_revive_choice(enabled: bool) -> void:
	if settings_popup != null:
		settings_popup.visible = false
	game_over_panel.visible = false
	revive_panel.visible = true
	revive_button.disabled = not enabled
	revive_decline_button.disabled = false
	revive_button.tooltip_text = "" if enabled else tr("ui.revive_unavailable")


func hide_revive_panel() -> void:
	revive_panel.visible = false


func set_result_progress(progress: float) -> void:
	for button in result_buttons:
		var top: float = button.get_meta("base_offset_top")
		var bottom: float = button.get_meta("base_offset_bottom")
		button.offset_top = lerpf(top + RESULT_BUTTON_RISE, top, progress)
		button.offset_bottom = lerpf(bottom + RESULT_BUTTON_RISE, bottom, progress)
		button.modulate.a = progress


func show_tutorial() -> void:
	if tutorial_panel == null:
		return
	tutorial_panel.visible = true


func hide_tutorial() -> void:
	if tutorial_panel != null:
		tutorial_panel.visible = false


func is_tutorial_visible() -> bool:
	return tutorial_panel != null and tutorial_panel.visible


func hide_flash() -> void:
	flash_layer.visible = false
	flash_layer.modulate.a = 0.0


func show_intro_flash(color: Color = Color(1, 1, 1, 1)) -> void:
	flash_layer.color = color
	flash_layer.visible = true
	flash_layer.modulate.a = 1.0
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var tween := create_tween()
	tween.tween_property(flash_layer, "modulate:a", 0.0, 0.28)


func play_flash() -> void:
	flash_layer.visible = true
	flash_layer.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(flash_layer, "modulate:a", 1.0, FLASH_IN_SECONDS)
	tween.tween_callback(_emit_flash_peak)
	tween.tween_interval(0.05)
	tween.tween_property(flash_layer, "modulate:a", 0.0, FLASH_OUT_SECONDS)
	tween.tween_callback(_emit_flash_finished)


func _emit_flash_peak() -> void:
	flash_peak.emit()


func _emit_flash_finished() -> void:
	flash_finished.emit()
