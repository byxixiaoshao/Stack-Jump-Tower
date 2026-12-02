# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 跳跃堆塔项目作者
# 本程序为自由软件：可依据 AGPL-3.0 再分发与修改；详见 LICENSE。
# 代码由 opencode/big-pickle 生成；项目实际开始开发时间：2026-11-27 00:46（本地时间）。
extends Node

signal achievement_unlocked(id: String, definition: Dictionary)
signal achievements_changed(snapshot: Dictionary)

const SAVE_PATH := "user://achievements.json"
const VERSION: int = 1
const ACHIEVEMENTS: Dictionary = {
	"true_starry_sky": {
		"zh": "真的有星空？",
		"en": "IS IT REALLY A STARRY SKY?",
		"hint_zh": "单局堆叠 240 块",
		"hint_en": "Stack 240 blocks in one run"
	},
	"extreme_focus": {
		"zh": "极致专注",
		"en": "EXTREME FOCUS",
		"hint_zh": "小面积下连续完美 30 层",
		"hint_en": "30 consecutive perfect stacks on a tiny top"
	},
	"super_assembly": {
		"zh": "超级拼装",
		"en": "SUPER ASSEMBLY",
		"hint_zh": "单局综合评分达到 100",
		"hint_en": "Reach a run rating of 100"
	},
	"infinite": {
		"zh": "无限大！",
		"en": "INFINITE!",
		"hint_zh": "5 分钟内 100 层全部完美",
		"hint_en": "100 perfect blocks within 5 minutes"
	},
	"hello_tower_guardian": {
		"zh": "你好，守塔人",
		"en": "HELLO, TOWER GUARDIAN",
		"hint_zh": "首次启动游戏",
		"hint_en": "Launch the game for the first time"
	}
}

var unlocked: Dictionary = {}
var _first_launch_recorded: bool = false


func _ready() -> void:
	load_data()
	var records := get_node_or_null("/root/RunRecords")
	if records != null and not records.is_connected("run_finished", Callable(self, "_on_run_finished")):
		records.connect("run_finished", Callable(self, "_on_run_finished"))
	call_deferred("_check_first_launch")


func load_data() -> void:
	unlocked.clear()
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not (parsed is Dictionary):
		return
	var loaded: Dictionary = parsed
	_first_launch_recorded = bool(loaded.get("first_launch_recorded", false))
	if int(loaded.get("version", 0)) != VERSION:
		return
	var stored: Variant = loaded.get("unlocked", {})
	if not (stored is Dictionary):
		return
	var entries: Dictionary = stored
	for id in ACHIEVEMENTS:
		if bool(entries.get(id, false)):
			unlocked[id] = true


func save_data() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return
	var payload := {
		"version": VERSION,
		"first_launch_recorded": _first_launch_recorded,
		"unlocked": unlocked
	}
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	var platform := get_node_or_null("/root/OYPlayService")
	if platform != null:
		platform.call("notify_local_save")


func _check_first_launch() -> void:
	if _first_launch_recorded:
		return
	_first_launch_recorded = true
	save_data()
	unlock("hello_tower_guardian")


func get_definitions() -> Dictionary:
	return ACHIEVEMENTS


func get_snapshot() -> Dictionary:
	var snapshot: Dictionary = {}
	for id in ACHIEVEMENTS:
		snapshot[id] = bool(unlocked.get(id, false))
	return snapshot


func reset_all() -> void:
	unlocked.clear()
	_first_launch_recorded = true
	save_data()
	achievements_changed.emit(get_snapshot())


func _on_run_finished(run: Dictionary) -> void:
	evaluate_run(run)


func evaluate_run(run: Dictionary) -> void:
	var blocks_count := int(run.get("blocks_count", 0))
	var rating := int(run.get("rating", 0))
	var duration_ms := int(run.get("duration_ms", 0))
	var perfect_prefix := int(run.get("perfect_prefix", 0))
	var max_focus_streak := int(run.get("max_focus_streak", 0))
	if blocks_count >= 240:
		unlock("true_starry_sky")
	if max_focus_streak >= 30:
		unlock("extreme_focus")
	if rating >= 100:
		unlock("super_assembly")
	if perfect_prefix >= 100 and blocks_count >= 100 and duration_ms <= 300000:
		unlock("infinite")


func unlock(id: String) -> void:
	if unlocked.has(id) or not ACHIEVEMENTS.has(id):
		return
	unlocked[id] = true
	save_data()
	var definition: Dictionary = ACHIEVEMENTS[id]
	var toast := get_node_or_null("/root/AchievementToast")
	if toast != null:
		toast.call("show_achievement", definition)
	achievement_unlocked.emit(id, definition)
	achievements_changed.emit(get_snapshot())
