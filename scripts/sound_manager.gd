# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 跳跃堆塔项目作者
# 本程序为自由软件：可依据 AGPL-3.0 再分发与修改；详见 LICENSE。
# 代码由 opencode/big-pickle 生成；项目实际开始开发时间：2026-11-27 00:46（本地时间）。
extends Node

const PLAYER_COUNT := 8
const BGM_PATH := "res://assets/audio/bgm.ogg"
const SFX_DIR := "res://assets/audio/sfx"
const BGM_VOLUME_DB := -14.0
const MUSIC_CONFIG := "user://music.cfg"
const SFX_NAMES: Array[String] = ["ui", "skin", "privacy", "charge", "launch", "perfect", "good", "hit", "fail", "pause", "gameover"]

var streams: Dictionary = {}
var players: Array[AudioStreamPlayer] = []
var bgm_player: AudioStreamPlayer = null
var music_enabled: bool = true
var platform_muted: bool = false
var platform_paused: bool = false
var ad_bgm_position: float = 0.0


func _ready() -> void:
	load_music_preference()
	for sfx_name in SFX_NAMES:
		var stream := load(SFX_DIR + "/" + sfx_name + ".ogg")
		if stream != null:
			streams[sfx_name] = stream
	for _i in range(PLAYER_COUNT):
		var player := AudioStreamPlayer.new()
		player.bus = "Master"
		add_child(player)
		players.append(player)
	setup_bgm()
	if music_enabled and not platform_muted and not platform_paused:
		play_bgm()
	else:
		stop_bgm()


func load_music_preference() -> void:
	var config := ConfigFile.new()
	if config.load(MUSIC_CONFIG) != OK:
		return
	music_enabled = bool(config.get_value("music", "enabled", true))


func set_platform_muted(muted: bool) -> void:
	platform_muted = muted
	_sync_bgm_state()


func set_platform_paused(paused: bool) -> void:
	platform_paused = paused
	_sync_bgm_state()


func _sync_bgm_state() -> void:
	if platform_muted or platform_paused or not music_enabled:
		stop_bgm()
	elif bgm_player != null and not bgm_player.playing:
		play_bgm()


func save_music_preference() -> void:
	var config := ConfigFile.new()
	config.load(MUSIC_CONFIG)
	config.set_value("music", "enabled", music_enabled)
	config.save(MUSIC_CONFIG)
	var platform := get_node_or_null("/root/OYPlayService")
	if platform != null:
		platform.call("notify_local_save")


func is_music_enabled() -> bool:
	return music_enabled


func toggle_music() -> bool:
	music_enabled = not music_enabled
	save_music_preference()
	_sync_bgm_state()
	return music_enabled


func reset_music_preference() -> void:
	music_enabled = true
	save_music_preference()
	_sync_bgm_state()


func setup_bgm() -> void:
	if not ResourceLoader.exists(BGM_PATH):
		push_error("SoundManager: missing BGM " + BGM_PATH)
		return
	var stream: AudioStream = load(BGM_PATH)
	if stream == null:
		push_error("SoundManager: cannot load BGM " + BGM_PATH)
		return
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	bgm_player = AudioStreamPlayer.new()
	bgm_player.bus = "Master"
	bgm_player.stream = stream
	bgm_player.volume_db = BGM_VOLUME_DB
	add_child(bgm_player)


func play_bgm() -> void:
	if platform_muted or platform_paused or not music_enabled:
		return
	if bgm_player == null:
		setup_bgm()
	if bgm_player != null and not bgm_player.playing:
		bgm_player.play()


func stop_bgm() -> void:
	if bgm_player != null:
		bgm_player.stop()


func pause_bgm() -> void:
	if bgm_player != null and bgm_player.playing:
		ad_bgm_position = bgm_player.get_playback_position()
		bgm_player.stop()


func resume_bgm() -> void:
	if platform_muted or platform_paused or not music_enabled:
		return
	if bgm_player == null or bgm_player.playing:
		return
	if ad_bgm_position > 0.0:
		bgm_player.seek(ad_bgm_position)
	ad_bgm_position = 0.0
	bgm_player.play()


func set_bgm_volume(volume_db: float) -> void:
	if bgm_player != null:
		bgm_player.volume_db = volume_db


func play(sound_name: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if not streams.has(sound_name):
		return
	for player in players:
		if player == null or player.playing:
			continue
		player.stream = streams[sound_name]
		player.volume_db = volume_db
		player.pitch_scale = pitch
		player.play()
		return
