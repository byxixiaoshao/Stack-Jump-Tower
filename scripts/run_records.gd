# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 跳跃堆塔项目作者
# 本程序为自由软件：可依据 AGPL-3.0 再分发与修改；详见 LICENSE。
# 代码由 opencode/big-pickle 生成；项目实际开始开发时间：2026-11-27 00:46（本地时间）。
extends Node

signal data_changed(data: Dictionary)
signal run_finished(run: Dictionary)

const RECORD_FILE := "user://run_records.json"
const VERSION: int = 6
const MAX_RUNS: int = 32
const SPECIAL_SLOT_IDS := ["rating", "blocks", "score"]
const MAX_BLOCKS: int = 80
const SCORE_RECOVERY_FACTOR: float = 100.0
const SCORE_RECOVERY_VERSION: int = 5
const SCORE_REPAIR_FLAG: String = "score_repair_v1"
const SCORE_CORRUPTION_FACTOR: int = 100
const RATING_BLOCK_REFERENCE: float = 60.0
const RATING_TIME_REFERENCE: float = 120.0
const RATING_QUALITY_REFERENCE: float = 8.0
const RATING_BLOCK_EXPONENT: float = 0.25
const RATING_TIME_EXPONENT: float = 0.12
const RATING_BLOCK_MIN: float = 0.60
const RATING_BLOCK_MAX: float = 1.35
const RATING_TIME_MIN: float = 0.75
const RATING_TIME_MAX: float = 1.25
const RATING_QUALITY_MIN: float = 0.70
const RATING_QUALITY_MAX: float = 1.25
const RATING_SCALE: float = 2.1
const RATING_MIN: float = 0.01

var data: Dictionary = {}
var current_run: Dictionary = {}
var selected_run_id: String = ""
var replay_run_id: String = ""


func _ready() -> void:
	load_data()


func load_data() -> void:
	data = {
		"version": VERSION,
		"best_score": 0,
		"best_run_id": "",
		"runs": [],
		"special": {},
		"career": make_empty_career(),
		SCORE_REPAIR_FLAG: true
	}
	if not FileAccess.file_exists(RECORD_FILE):
		return
	var file := FileAccess.open(RECORD_FILE, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not (parsed is Dictionary):
		return
	var loaded: Dictionary = parsed
	var loaded_version: int = int(loaded.get("version", VERSION))
	data["version"] = loaded_version
	var loaded_best_value: Variant = loaded.get("best_score", 0)
	var loaded_best: float = float(loaded_best_value)
	if loaded_version < SCORE_RECOVERY_VERSION and loaded_best_value is float:
		loaded_best = float(int(round(loaded_best * SCORE_RECOVERY_FACTOR)))
	data["best_score"] = maxi(int(loaded_best), 0)
	data["best_run_id"] = String(loaded.get("best_run_id", ""))
	var runs: Variant = loaded.get("runs", [])
	if runs is Array:
		data["runs"] = runs

	var changed := false
	var needs_score_repair: bool = not bool(loaded.get(SCORE_REPAIR_FLAG, false))
	var loaded_special: Variant = loaded.get("special", {})
	if loaded_special is Dictionary:
		var specs: Dictionary = {}
		for slot_id in (loaded_special as Dictionary):
			var slot_run: Variant = (loaded_special as Dictionary).get(slot_id, {})
			if slot_run is Dictionary:
				specs[slot_id] = (slot_run as Dictionary).duplicate(true)
		data["special"] = specs
	if needs_score_repair:
		changed = repair_corrupted_scores() or changed
		data[SCORE_REPAIR_FLAG] = true
		changed = true
	var run_list: Variant = data.get("runs", [])
	if run_list is Array:
		for entry in run_list:
			if entry is Dictionary:
				changed = migrate_run(entry) or changed
	var specials: Variant = data.get("special", {})
	if specials is Dictionary:
		for slot_id in (specials as Dictionary):
			var slot_run: Variant = (specials as Dictionary).get(slot_id, {})
			if slot_run is Dictionary:
				changed = migrate_run(slot_run) or changed
	changed = _refresh_special_slots(data.get("runs", [])) or changed
	changed = refresh_ratings() or changed
	var loaded_career: Variant = loaded.get("career", {})
	if loaded_version < VERSION or needs_score_repair or not (loaded_career is Dictionary):
		data["career"] = build_career_from_runs()
		changed = true
	else:
		data["career"] = normalize_career(loaded_career)
	data["version"] = VERSION
	_refresh_best_run(data.get("runs", []))
	if changed:
		save_data()


func calculate_rating(score: int, blocks_count: int, duration_ms: int) -> int:
	var safe_score: float = maxf(float(score), 0.0)
	var score_pressure: float = log(1.0 + safe_score)
	var safe_blocks: float = maxf(float(blocks_count), 1.0)
	var block_factor: float = clampf(
		pow(safe_blocks / RATING_BLOCK_REFERENCE, RATING_BLOCK_EXPONENT),
		RATING_BLOCK_MIN,
		RATING_BLOCK_MAX
	)
	var time_seconds: float = maxf(float(duration_ms) / 1000.0, 1.0)
	var time_factor: float = clampf(
		pow(time_seconds / RATING_TIME_REFERENCE, RATING_TIME_EXPONENT),
		RATING_TIME_MIN,
		RATING_TIME_MAX
	)
	var quality_factor: float = clampf(
		(safe_score / safe_blocks) / RATING_QUALITY_REFERENCE,
		RATING_QUALITY_MIN,
		RATING_QUALITY_MAX
	)
	return int(round(maxf(RATING_MIN, RATING_SCALE * score_pressure * score_pressure * block_factor * time_factor * quality_factor)))


func refresh_ratings() -> bool:
	var changed := false
	var runs: Variant = data.get("runs", [])
	if runs is Array:
		for entry in runs:
			if entry is Dictionary:
				changed = _refresh_run_rating(entry) or changed
	var specials: Variant = data.get("special", {})
	if specials is Dictionary:
		for slot_id in (specials as Dictionary):
			var run: Variant = (specials as Dictionary).get(slot_id, {})
			if run is Dictionary:
				changed = _refresh_run_rating(run) or changed
	return changed


func _refresh_run_rating(run: Dictionary) -> bool:
	var rating: int = calculate_rating(
		maxi(int(run.get("score", 0)), 0),
		_run_block_count(run),
		int(run.get("duration_ms", 0))
	)
	if int(run.get("rating", -1)) == rating:
		return false
	run["rating"] = rating
	return true


func recover_score_value(value: Variant) -> int:
	if value is float:
		return int(round(float(value) * SCORE_RECOVERY_FACTOR))
	return int(value)


func repair_corrupted_scores() -> bool:
	var changed := false
	var runs: Variant = data.get("runs", [])
	if runs is Array:
		for entry in runs:
			if entry is Dictionary:
				changed = _repair_run_score(entry) or changed
	var specials: Variant = data.get("special", {})
	if specials is Dictionary:
		for slot_id in (specials as Dictionary):
			var run: Variant = (specials as Dictionary).get(slot_id, {})
			if run is Dictionary:
				changed = _repair_run_score(run) or changed
	return changed


func _repair_run_score(run: Dictionary) -> bool:
	var blocks_value: Variant = run.get("blocks", [])
	if not (blocks_value is Array):
		return false
	var gains: Array = []
	for entry in blocks_value:
		if not (entry is Dictionary):
			continue
		var landing_value: Variant = entry.get("landing", {})
		if landing_value is Dictionary:
			var gain_value: Variant = landing_value.get("gain", 0)
			if gain_value is int or gain_value is float:
				var gain := int(gain_value)
				if gain > 0:
					gains.append(gain)
	if gains.is_empty():
		return false
	var factor: int = 1
	var passes: int = 0
	while passes < 6:
		var all_scaled := true
		for gain_value in gains:
			var gain := int(gain_value)
			if gain <= 0 or gain % SCORE_CORRUPTION_FACTOR != 0:
				all_scaled = false
				break
		if not all_scaled:
			break
		factor *= SCORE_CORRUPTION_FACTOR
		for i in range(gains.size()):
			gains[i] = floori(float(int(gains[i])) / float(SCORE_CORRUPTION_FACTOR))
		passes += 1
	if factor == 1:
		return false
	run["score"] = int(round(float(int(run.get("score", 0))) / float(factor)))
	for entry in blocks_value:
		if not (entry is Dictionary):
			continue
		var landing_value: Variant = entry.get("landing", {})
		if landing_value is Dictionary:
			var landing: Dictionary = landing_value
			for key in ["gain", "score"]:
				var value: Variant = landing.get(key, 0)
				if value is int or value is float:
					landing[key] = int(round(float(int(value)) / float(factor)))
	run["rating"] = calculate_rating(
		maxi(int(run.get("score", 0)), 0),
		_run_block_count(run),
		int(run.get("duration_ms", 0))
	)
	return true


func _refresh_best_run(runs: Variant) -> void:
	var preferred_id := String(data.get("best_run_id", ""))
	var best_id := ""
	var best_score := -1
	if runs is Array:
		for entry in runs:
			if not (entry is Dictionary):
				continue
			var run: Dictionary = entry
			var run_id := String(run.get("run_id", ""))
			var score := maxi(int(run.get("score", 0)), 0)
			if score > best_score or (score == best_score and run_id == preferred_id):
				best_score = score
				best_id = run_id
	var specials: Variant = data.get("special", {})
	if specials is Dictionary:
		var score_slot: Variant = (specials as Dictionary).get("score", {})
		if score_slot is Dictionary:
			var special_run: Dictionary = score_slot
			var special_id: String = String(special_run.get("run_id", ""))
			var special_score: int = maxi(int(special_run.get("score", 0)), 0)
			if not special_id.is_empty() and special_score >= best_score:
				best_score = special_score
				best_id = special_id
	if best_score < 0:
		data["best_score"] = 0
		data["best_run_id"] = ""
		return
	data["best_score"] = best_score
	data["best_run_id"] = best_id


func migrate_run(run: Dictionary) -> bool:
	var changed := false
	var source_version: int = int(run.get("version", VERSION))
	if source_version < SCORE_RECOVERY_VERSION:
		var score_value: Variant = run.get("score", 0)
		var recovered_score: int = recover_score_value(score_value)
		if recovered_score != int(score_value):
			run["score"] = recovered_score
		var recalculated_rating: int = calculate_rating(
			recovered_score,
			int(run.get("blocks_count", 0)),
			int(run.get("duration_ms", 0))
		)
		if int(run.get("rating", 0)) != recalculated_rating:
			run["rating"] = recalculated_rating
		var blocks_value: Variant = run.get("blocks", [])
		if blocks_value is Array:
			for entry in blocks_value:
				if not (entry is Dictionary):
					continue
				var landing_value: Variant = entry.get("landing", {})
				if landing_value is Dictionary:
					var landing: Dictionary = landing_value
					var gain_value: Variant = landing.get("gain", 0)
					var landing_score_value: Variant = landing.get("score", 0)
					if gain_value is float:
						landing["gain"] = recover_score_value(gain_value)
					if landing_score_value is float:
						landing["score"] = recover_score_value(landing_score_value)
		changed = true
	run["version"] = VERSION
	if not run.has("revived"):
		run["revived"] = false
		changed = true
	if not run.has("revive_count"):
		run["revive_count"] = 0
		changed = true
	var count: int = int(run.get("blocks_count", 0))
	if count <= 0:
		var blocks_value: Variant = run.get("blocks", [])
		if blocks_value is Array:
			count = (blocks_value as Array).size()
	if int(run.get("blocks_count", 0)) != count:
		run["blocks_count"] = count
		changed = true
	var rating: int = calculate_rating(int(run.get("score", 0)), count, int(run.get("duration_ms", 0)))
	if int(run.get("rating", -1)) != rating:
		run["rating"] = rating
		changed = true
	return changed


func _run_block_count(run: Dictionary) -> int:
	var count: int = int(run.get("blocks_count", 0))
	if count > 0:
		return count
	var blocks: Variant = run.get("blocks", [])
	if blocks is Array:
		return (blocks as Array).size()
	return 0


func _special_metric(run: Dictionary, slot_id: String) -> int:
	if slot_id == "blocks":
		return _run_block_count(run)
	return maxi(int(run.get(slot_id, 0)), 0)


func _refresh_special_slots(runs: Variant) -> bool:
	var changed := false
	var specials: Variant = data.get("special", {})
	if not (specials is Dictionary):
		specials = {}
		data["special"] = specials
		changed = true
	var slots: Dictionary = specials
	for slot_value in SPECIAL_SLOT_IDS:
		var slot_id := String(slot_value)
		if not slots.has(slot_id):
			slots[slot_id] = {}
			changed = true
	if not (runs is Array):
		return changed
	for entry in runs:
		if not (entry is Dictionary):
			continue
		var run: Dictionary = entry
		var run_id := String(run.get("run_id", ""))
		if run_id.is_empty():
			continue
		for slot_value in SPECIAL_SLOT_IDS:
			var slot_id := String(slot_value)
			var current_value := -1
			var current: Variant = slots.get(slot_id, {})
			if current is Dictionary:
				current_value = _special_metric(current, slot_id)
			var metric: int = _special_metric(run, slot_id)
			if metric > current_value:
				var stored: Dictionary = run.duplicate(true)
				stored["blocks_count"] = _run_block_count(run)
				slots[slot_id] = stored
				changed = true
	return changed


func get_special_slots() -> Dictionary:
	var specials: Variant = data.get("special", {})
	if specials is Dictionary:
		return (specials as Dictionary).duplicate(true)
	return {}


func get_special_run(slot_id: String) -> Dictionary:
	var specials: Dictionary = get_special_slots()
	var run: Variant = specials.get(slot_id, {})
	if run is Dictionary:
		return (run as Dictionary).duplicate(true)
	return {}


func make_empty_career() -> Dictionary:
	return {
		"runs": 0,
		"score": 0,
		"blocks": 0,
		"duration_ms": 0,
		"best_score": 0,
		"best_rating": 0,
		"best_blocks": 0,
		"best_prefix": 0,
		"best_focus": 0
	}


func normalize_career(value: Variant) -> Dictionary:
	var career := make_empty_career()
	if not (value is Dictionary):
		return career
	for key in career.keys():
		career[key] = maxi(int((value as Dictionary).get(key, 0)), 0)
	return career


func _accumulate_career_run(career: Dictionary, run: Dictionary) -> void:
	var blocks: int = maxi(_run_block_count(run), 0)
	career["runs"] = maxi(int(career.get("runs", 0)), 0) + 1
	career["score"] = maxi(int(career.get("score", 0)), 0) + maxi(int(run.get("score", 0)), 0)
	career["blocks"] = maxi(int(career.get("blocks", 0)), 0) + blocks
	career["duration_ms"] = maxi(int(career.get("duration_ms", 0)), 0) + maxi(int(run.get("duration_ms", 0)), 0)
	career["best_score"] = maxi(int(career.get("best_score", 0)), maxi(int(run.get("score", 0)), 0))
	career["best_rating"] = maxi(int(career.get("best_rating", 0)), maxi(int(run.get("rating", 0)), 0))
	career["best_blocks"] = maxi(int(career.get("best_blocks", 0)), blocks)
	career["best_prefix"] = maxi(int(career.get("best_prefix", 0)), maxi(int(run.get("perfect_prefix", 0)), 0))
	career["best_focus"] = maxi(int(career.get("best_focus", 0)), maxi(int(run.get("max_focus_streak", 0)), 0))


func build_career_from_runs() -> Dictionary:
	var career := make_empty_career()
	var seen := {}
	var sources: Array = []
	var runs: Variant = data.get("runs", [])
	if runs is Array:
		sources.append_array(runs)
	for run in get_special_slots().values():
		sources.append(run)
	for entry in sources:
		if not (entry is Dictionary):
			continue
		var run: Dictionary = entry
		var run_id := String(run.get("run_id", ""))
		if not run_id.is_empty():
			if seen.has(run_id):
				continue
			seen[run_id] = true
		_accumulate_career_run(career, run)
	return career


func update_career_with_run(run: Dictionary) -> void:
	var career := normalize_career(data.get("career", {}))
	_accumulate_career_run(career, run)
	data["career"] = career


func get_career_stats() -> Dictionary:
	return normalize_career(data.get("career", {}))


func delete_run(run_id: String) -> bool:
	if run_id.is_empty():
		return false
	var runs: Variant = data.get("runs", [])
	if not (runs is Array):
		return false
	var list: Array = runs
	for i in range(list.size()):
		var entry: Variant = list[i]
		if entry is Dictionary and String((entry as Dictionary).get("run_id", "")) == run_id:
			list.remove_at(i)
			data["runs"] = list
			_refresh_best_run(list)
			save_data()
			return true
	return false


func save_data() -> void:
	var text := JSON.stringify(data, "\t")
	if text.is_empty():
		text = JSON.stringify(data)
	if text.is_empty():
		push_error("RunRecords: JSON.stringify failed")
		return
	var file := FileAccess.open(RECORD_FILE, FileAccess.WRITE)
	if file == null:
		push_error("RunRecords: cannot write " + RECORD_FILE)
		return
	file.store_string(text)
	file.close()
	data_changed.emit(data.duplicate(true))


func begin_run(info: Dictionary) -> void:
	current_run = info.duplicate(true)
	var stamp: int = int(Time.get_unix_time_from_system() * 1000.0)
	current_run["version"] = VERSION
	current_run["run_id"] = "run_%d_%d" % [stamp, randi() % 100000]
	current_run["started_at"] = stamp
	current_run["finished"] = false
	current_run["revived"] = false
	current_run["revive_count"] = 0
	current_run["blocks"] = []


func discard_run() -> void:
	if not current_run.is_empty() and not bool(current_run.get("finished", false)):
		current_run.clear()


func mark_revived() -> void:
	if current_run.is_empty() or bool(current_run.get("finished", false)):
		return
	current_run["revived"] = true
	current_run["revive_count"] = int(current_run.get("revive_count", 0)) + 1


func is_current_revived() -> bool:
	return bool(current_run.get("revived", false))


func get_current_revive_count() -> int:
	return int(current_run.get("revive_count", 0))


func record_block(block: Dictionary) -> void:
	if current_run.is_empty():
		return
	var blocks: Variant = current_run.get("blocks", [])
	if not (blocks is Array):
		blocks = []
	var list: Array = blocks
	if list.size() < MAX_BLOCKS:
		list.append(block.duplicate(true))
	current_run["blocks"] = list


func finish_run(info: Dictionary) -> void:
	if current_run.is_empty() or bool(current_run.get("finished", false)):
		return
	for key in info.keys():
		current_run[key] = info[key]
	current_run["finished"] = true
	current_run["ended_at"] = int(Time.get_unix_time_from_system() * 1000.0)
	var blocks_value: Variant = current_run.get("blocks", [])
	var blocks_count: int = int(current_run.get("blocks_count", 0))
	if blocks_count <= 0 and blocks_value is Array:
		blocks_count = (blocks_value as Array).size()
	current_run["blocks_count"] = blocks_count
	current_run["rating"] = calculate_rating(
		maxi(int(current_run.get("score", 0)), 0),
		blocks_count,
		int(current_run.get("duration_ms", 0))
	)

	var runs: Variant = data.get("runs", [])
	if not (runs is Array):
		runs = []
	var list: Array = runs
	list.push_front(current_run.duplicate(true))

	_refresh_special_slots(list)
	_refresh_best_run(list)
	update_career_with_run(current_run)

	while list.size() > MAX_RUNS:
		list.remove_at(list.size() - 1)

	data["runs"] = list
	save_data()
	run_finished.emit(current_run.duplicate(true))
	current_run.clear()


func export_data() -> Dictionary:
	return data.duplicate(true)


func apply_remote_data(remote: Dictionary) -> void:
	var merged: Dictionary = {
		"version": VERSION,
		"best_score": maxi(int(remote.get("best_score", 0)), 0),
		"best_run_id": String(remote.get("best_run_id", "")),
		"runs": [],
		"special": {},
		"career": make_empty_career(),
		SCORE_REPAIR_FLAG: bool(remote.get(SCORE_REPAIR_FLAG, false))
	}
	var runs: Variant = remote.get("runs", [])
	if runs is Array:
		var list: Array = []
		for entry in runs:
			if entry is Dictionary:
				var run: Dictionary = (entry as Dictionary).duplicate(true)
				migrate_run(run)
				list.append(run)
		merged["runs"] = list
	var remote_special: Variant = remote.get("special", {})
	if remote_special is Dictionary:
		var slots: Dictionary = {}
		for slot_id in (remote_special as Dictionary):
			var slot_run: Variant = (remote_special as Dictionary).get(slot_id, {})
			if slot_run is Dictionary:
				var run_copy: Dictionary = (slot_run as Dictionary).duplicate(true)
				migrate_run(run_copy)
				slots[slot_id] = run_copy
		merged["special"] = slots
	var remote_career: Variant = remote.get("career", {})
	var has_remote_career: bool = remote_career is Dictionary
	if has_remote_career:
		merged["career"] = normalize_career(remote_career)
	data = merged
	if not bool(data.get(SCORE_REPAIR_FLAG, false)):
		repair_corrupted_scores()
		data[SCORE_REPAIR_FLAG] = true
	refresh_ratings()
	_refresh_special_slots(data.get("runs", []))
	_refresh_best_run(data.get("runs", []))
	if not has_remote_career:
		data["career"] = build_career_from_runs()
	save_data()


func get_best_score() -> int:
	return maxi(int(data.get("best_score", 0)), 0)


func get_best_run_id() -> String:
	return String(data.get("best_run_id", ""))


func get_best_run() -> Dictionary:
	return get_run(get_best_run_id())


func get_runs() -> Array:
	var runs: Variant = data.get("runs", [])
	if runs is Array:
		return runs
	return []


func get_run(run_id: String) -> Dictionary:
	for run in get_runs():
		if run is Dictionary and String(run.get("run_id", "")) == run_id:
			return run
	var specials: Dictionary = get_special_slots()
	for slot_id in specials:
		var run: Variant = specials.get(slot_id, {})
		if run is Dictionary and String((run as Dictionary).get("run_id", "")) == run_id:
			return run
	return {}


func start_replay(run_id: String) -> void:
	selected_run_id = run_id
	replay_run_id = run_id


func stop_replay() -> void:
	replay_run_id = ""


func is_replay_mode() -> bool:
	return not replay_run_id.is_empty()


func get_replay_run() -> Dictionary:
	if replay_run_id.is_empty():
		return {}
	return get_run(replay_run_id)


func clear_all_data() -> void:
	data = {
		"version": VERSION,
		"best_score": 0,
		"best_run_id": "",
		"runs": [],
		"special": {},
		"career": make_empty_career(),
		SCORE_REPAIR_FLAG: true
	}
	current_run.clear()
	selected_run_id = ""
	replay_run_id = ""
	save_data()
