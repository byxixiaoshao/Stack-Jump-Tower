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
	if music_enabled:
		play_bgm()
	else:
		stop_bgm()


func load_music_preference() -> void:
	var config := ConfigFile.new()
	if config.load(MUSIC_CONFIG) != OK:
		return
	music_enabled = bool(config.get_value("music", "enabled", true))


func save_music_preference() -> void:
	var config := ConfigFile.new()
	config.load(MUSIC_CONFIG)
	config.set_value("music", "enabled", music_enabled)
	config.save(MUSIC_CONFIG)


func is_music_enabled() -> bool:
	return music_enabled


func toggle_music() -> bool:
	music_enabled = not music_enabled
	save_music_preference()
	if music_enabled:
		play_bgm()
	else:
		stop_bgm()
	return music_enabled


func reset_music_preference() -> void:
	music_enabled = true
	save_music_preference()
	play_bgm()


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
	if not music_enabled:
		return
	if bgm_player == null:
		setup_bgm()
	if bgm_player != null and not bgm_player.playing:
		bgm_player.play()


func stop_bgm() -> void:
	if bgm_player != null:
		bgm_player.stop()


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
