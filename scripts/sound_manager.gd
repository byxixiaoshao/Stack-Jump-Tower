# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 跳跃堆塔项目作者
# 本程序为自由软件：可依据 AGPL-3.0 再分发与修改；详见 LICENSE。
# 代码由 opencode/big-pickle 生成；项目实际开始开发时间：2026-11-27 00:46（本地时间）。
# 版权所有 © 2026 跳跃堆塔项目作者。保留所有权利。
# 项目实际开始开发时间：2026-11-27 00:46（本地时间）。
# 未经书面许可禁止商用、再分发、改编或提取素材；详见 LICENSE 与 assets/ASSET_LICENSE.md。
extends Node

const MIX_RATE := 22050
const PLAYER_COUNT := 8
const BGM_PATH := "res://assets/audio/bgm.ogg"
const BGM_VOLUME_DB := -14.0
const MUSIC_CONFIG := "user://music.cfg"

var streams: Dictionary = {}
var players: Array[AudioStreamPlayer] = []
var bgm_player: AudioStreamPlayer = null
var music_enabled: bool = true


func _ready() -> void:
	load_music_preference()
	streams["ui"] = make_tone(660.0, 880.0, 0.08, 0.20, 0.0)
	streams["skin"] = make_chord([784.0, 1046.0], 0.18, 0.18)
	streams["privacy"] = make_chord([523.0, 659.0, 784.0], 0.22, 0.16)
	streams["charge"] = make_tone(240.0, 430.0, 0.12, 0.16, 0.0)
	streams["launch"] = make_tone(320.0, 760.0, 0.18, 0.26, 0.03)
	streams["perfect"] = make_chord([880.0, 1174.0, 1568.0], 0.30, 0.20)
	streams["good"] = make_tone(520.0, 620.0, 0.12, 0.17, 0.0)
	streams["hit"] = make_tone(180.0, 120.0, 0.16, 0.24, 0.08)
	streams["fail"] = make_tone(220.0, 70.0, 0.42, 0.28, 0.12)
	streams["pause"] = make_tone(420.0, 300.0, 0.12, 0.16, 0.0)
	streams["gameover"] = make_chord([440.0, 330.0, 220.0], 0.55, 0.18)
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


func make_tone(start_freq: float, end_freq: float, duration: float, gain: float, noise: float) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	var data := PackedByteArray()
	var steps: int = int(float(MIX_RATE) * duration)
	var phase: float = 0.0
	for i in range(steps):
		var u: float = float(i) / float(maxi(steps - 1, 1))
		var freq: float = lerpf(start_freq, end_freq, u)
		phase += 6.283185307179586 * freq / float(MIX_RATE)
		var attack: float = clampf(u / 0.08, 0.0, 1.0)
		var decay: float = pow(1.0 - u, 2.0)
		var envelope: float = attack * decay
		var sample: float = sin(phase) * gain
		if noise > 0.0:
			sample += (randf() * 2.0 - 1.0) * noise
		append_sample(data, sample * envelope)
	stream.data = data
	return stream


func make_chord(frequencies: Array, duration: float, gain: float) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	var data := PackedByteArray()
	var steps: int = int(float(MIX_RATE) * duration)
	var count: float = maxf(float(frequencies.size()), 1.0)
	for i in range(steps):
		var u: float = float(i) / float(maxi(steps - 1, 1))
		var t: float = float(i) / float(MIX_RATE)
		var attack: float = clampf(u / 0.06, 0.0, 1.0)
		var decay: float = pow(1.0 - u, 2.4)
		var envelope: float = attack * decay
		var sample: float = 0.0
		for frequency in frequencies:
			sample += sin(6.283185307179586 * float(frequency) * t + u * 0.7)
		append_sample(data, sample / count * gain * envelope)
	stream.data = data
	return stream


func append_sample(data: PackedByteArray, sample: float) -> void:
	var word: int = int(clampf(sample, -1.0, 1.0) * 32767.0)
	if word < 0:
		word += 65536
	data.append(word & 0xFF)
	data.append((word >> 8) & 0xFF)
