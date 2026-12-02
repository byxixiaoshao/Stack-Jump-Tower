# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 跳跃堆塔项目作者
# 本程序为自由软件：可依据 AGPL-3.0 再分发与修改；详见 LICENSE。
# 代码由 opencode/big-pickle 生成；项目实际开始开发时间：2026-11-27 00:46（本地时间）。
extends Node

signal quality_changed(level: int)
signal locale_changed(locale: String)

const SETTINGS_CONFIG := "user://settings.cfg"
const LOCALE_CONFIG := "user://locale.cfg"
const LOCALE_ZH := "zh_CN"
const LOCALE_EN := "en"
const QUALITY_LOW: int = 0
const QUALITY_MEDIUM: int = 1
const QUALITY_HIGH: int = 2

var quality: int = QUALITY_MEDIUM
var current_locale: String = LOCALE_ZH


func _ready() -> void:
	load_locale()
	load_quality()
	apply_locale()


func default_locale() -> String:
	return LOCALE_EN if TranslationServer.get_locale().begins_with("en") else LOCALE_ZH


func load_locale() -> void:
	var config := ConfigFile.new()
	current_locale = default_locale()
	if config.load(LOCALE_CONFIG) != OK:
		return
	var saved := String(config.get_value("locale", "current", current_locale))
	if saved == LOCALE_ZH or saved == LOCALE_EN:
		current_locale = saved


func save_locale() -> void:
	var config := ConfigFile.new()
	config.load(LOCALE_CONFIG)
	config.set_value("locale", "current", current_locale)
	config.save(LOCALE_CONFIG)
	var platform := get_node_or_null("/root/OYPlayService")
	if platform != null:
		platform.call("notify_local_save")


func apply_locale() -> void:
	TranslationServer.set_locale(current_locale)
	locale_changed.emit(current_locale)


func toggle_locale() -> void:
	play_ui()
	current_locale = LOCALE_EN if current_locale == LOCALE_ZH else LOCALE_ZH
	save_locale()
	apply_locale()


func load_quality() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_CONFIG)
	quality = clampi(int(config.get_value("quality", "level", QUALITY_MEDIUM)), QUALITY_LOW, QUALITY_HIGH)


func save_quality() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_CONFIG)
	config.set_value("quality", "level", quality)
	config.save(SETTINGS_CONFIG)
	var platform := get_node_or_null("/root/OYPlayService")
	if platform != null:
		platform.call("notify_local_save")


func set_quality(level: int) -> void:
	var next := clampi(level, QUALITY_LOW, QUALITY_HIGH)
	if next == quality:
		return
	quality = next
	save_quality()
	quality_changed.emit(quality)


func cycle_quality() -> void:
	play_ui()
	set_quality((quality + 1) % 3)


func quality_label() -> String:
	if quality == QUALITY_LOW:
		return "QUALITY: LOW"
	if quality == QUALITY_HIGH:
		return "QUALITY: HIGH"
	return "QUALITY: MEDIUM"


func toggle_music() -> void:
	play_ui()
	var manager := get_node_or_null("/root/SoundManager")
	if manager != null:
		manager.call("toggle_music")


func toggle_scene_mode() -> void:
	play_ui()
	var manager := get_node_or_null("/root/SkinManager")
	if manager != null:
		manager.call("toggle_scene_mode")


func reset_after_privacy_clear() -> void:
	quality = QUALITY_MEDIUM
	save_quality()
	quality_changed.emit(quality)
	current_locale = default_locale()
	save_locale()
	apply_locale()


func configure_viewport(viewport: Viewport) -> void:
	if viewport == null:
		return
	var scale_value := 1.0
	if quality == QUALITY_LOW:
		scale_value = 0.75
	elif quality == QUALITY_MEDIUM:
		scale_value = 0.85
	viewport.scaling_3d_scale = scale_value


func shader_detail_multiplier() -> float:
	if quality == QUALITY_LOW:
		return 0.45
	if quality == QUALITY_MEDIUM:
		return 0.75
	return 1.0


func blur_max_multiplier() -> float:
	if quality == QUALITY_LOW:
		return 0.0
	if quality == QUALITY_MEDIUM:
		return 0.5
	return 1.0


func fog_enabled() -> bool:
	return quality != QUALITY_LOW


func fog_grain_multiplier() -> float:
	if quality == QUALITY_LOW:
		return 0.0
	if quality == QUALITY_MEDIUM:
		return 0.35
	return 1.0


func background_towers_enabled() -> bool:
	return quality != QUALITY_LOW


func background_slot_count() -> int:
	if quality == QUALITY_LOW:
		return 0
	if quality == QUALITY_MEDIUM:
		return 3
	return 5


func preview_update_mode() -> int:
	if quality == QUALITY_LOW:
		return SubViewport.UPDATE_ONCE
	return SubViewport.UPDATE_WHEN_VISIBLE


func preview_rotation_enabled() -> bool:
	return quality != QUALITY_LOW


func preview_rotation_multiplier() -> float:
	if quality == QUALITY_MEDIUM:
		return 0.5
	return 1.0


func play_ui() -> void:
	var manager := get_node_or_null("/root/SoundManager")
	if manager != null:
		manager.call("play", "ui")
