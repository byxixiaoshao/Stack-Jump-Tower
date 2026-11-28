# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 跳跃堆塔项目作者
# 本程序为自由软件：可依据 AGPL-3.0 再分发与修改；详见 LICENSE。
# 代码由 opencode/big-pickle 生成；项目实际开始开发时间：2026-11-27 00:46（本地时间）。
extends Control

const MAIN_MENU_PATH := "res://scenes/main_menu.tscn"
const AUDIO_PATH := "res://assets/audio/sfx/Bicy.wav"
const TITLE_TEXT := "Bicy Studio"
const TYPE_INTERVAL := 0.08
const SKIP_FADE_SECONDS := 0.18

var _tween: Tween
var _finished := false
var _transitioning := false
var _sound_fading := false

@onready var _studio_logo: TextureRect = $Center/StudioLogo
@onready var _title: Label = $Center/Title
@onready var _godot: Label = $GodotLabel
@onready var _fade: ColorRect = $Fade
@onready var _type_sound: AudioStreamPlayer = $TypeSound


func _ready() -> void:
	_studio_logo.modulate.a = 0.0
	_studio_logo.pivot_offset_ratio = Vector2(0.5, 0.5)
	_studio_logo.scale = Vector2(0.90, 0.90)
	_title.text = TITLE_TEXT
	_title.visible_characters = 0
	_godot.modulate.a = 0.0
	_fade.color = Color(0.0, 0.0, 0.0, 0.0)
	var stream := load(AUDIO_PATH) as AudioStream
	if stream != null:
		_type_sound.stream = stream
	_play_intro()


func _play_intro() -> void:
	var character_count := TITLE_TEXT.length()
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(_studio_logo, "modulate:a", 1.0, 0.75)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_studio_logo, "scale", Vector2.ONE, 0.90)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(_play_type_sound).set_delay(0.30)
	_tween.tween_property(_title, "visible_characters", character_count, character_count * TYPE_INTERVAL)\
		.set_delay(0.30).set_trans(Tween.TRANS_LINEAR)
	_tween.tween_property(_godot, "modulate:a", 1.0, 0.50)\
		.set_delay(1.20).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.chain().tween_interval(0.90)
	_tween.chain().tween_callback(_fade_out_sound)
	_tween.chain().tween_property(_fade, "color:a", 1.0, 0.55)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.chain().tween_callback(_finish)


func _play_type_sound() -> void:
	if not _type_sound.playing:
		_type_sound.play()


func _stop_type_sound() -> void:
	if _type_sound.playing:
		_type_sound.stop()


func _fade_out_sound() -> void:
	if _sound_fading or not _type_sound.playing:
		return
	_sound_fading = true
	var tween := create_tween()
	tween.tween_property(_type_sound, "volume_db", -60.0, SKIP_FADE_SECONDS)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_callback(_stop_type_sound)


func _input(event: InputEvent) -> void:
	if _finished:
		return
	var pressed := false
	if event is InputEventKey:
		pressed = event.pressed and not event.echo
	elif event is InputEventMouseButton:
		pressed = event.pressed
	elif event is InputEventScreenTouch:
		pressed = event.pressed
	elif event is InputEventJoypadButton:
		pressed = event.pressed
	if pressed:
		_skip()


func _skip() -> void:
	if _finished:
		return
	_finished = true
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_fade_out_sound()
	_title.visible_characters = -1
	_studio_logo.modulate.a = 1.0
	_godot.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_property(_fade, "color:a", 1.0, SKIP_FADE_SECONDS)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(_finish)


func _finish() -> void:
	if _transitioning:
		return
	_transitioning = true
	_stop_type_sound()
	get_tree().change_scene_to_file(MAIN_MENU_PATH)
