extends Node

const GAME_ID := 445
const REVIVE_PRODUCT_SKU := "revive_1"
const REVIVE_SAVE_PATH := "user://revive_inventory.json"
const SAVE_KEYS := [
	"run_records",
	"achievements",
	"settings",
	"locale",
	"privacy",
	"tutorial",
	"music",
	"revive_inventory",
]
const SAVE_PATHS := {
	"run_records": "user://run_records.json",
	"achievements": "user://achievements.json",
	"settings": "user://settings.cfg",
	"locale": "user://locale.cfg",
	"privacy": "user://privacy.cfg",
	"tutorial": "user://tutorial.cfg",
	"music": "user://music.cfg",
	"revive_inventory": REVIVE_SAVE_PATH,
}
const SYNC_DELAY_SECONDS := 2.0
const OY_STATUS_NOT_LAUNCHED := 0
const OY_STATUS_READY := 4
const ENTITLEMENT_CACHE_PATH := "user://oy_entitlements.json"
const SKIN_PRODUCT_SKUS: Dictionary = {
	"paper": "paper",
	"mint": "mint",
	"clay": "clay",
	"slate": "slate",
	"coral": "coral",
	"berry": "berry",
	"ocean": "ocean",
	"lemon": "lemon",
	"forest": "forest",
	"midnight": "midnight",
	"candy": "candy",
	"sakura": "sakura",
	"stellar": "stellar",
	"voltage": "voltage",
	"aurora": "aurora",
	"magma": "magma",
	"galaxy": "galaxy",
}

signal initialized(ready: bool)
signal login_changed(ready: bool)
signal entitlements_changed(owned_skus: Dictionary)
signal revive_inventory_changed(count: int)

var is_initialized := false
var platform := "offline"
var _sync_timer: Timer
var _dirty := false
var _syncing := false
var _login_in_progress := false
var _pending_interactive_login := false
var _sdk_login_active := false
var _owned_skus := {}
var _license_skus := {}
var _drm_test_mode: bool = false
var _cloud_enabled := true
var _applying_remote := false
var _revive_charges: int = 0
var _revive_product_id: int = 0
var _refreshing_entitlements: bool = false
var _cloud_sync_callback: Variant = null
var _cloud_sync_off: Variant = null


func _ready() -> void:
	_sync_timer = Timer.new()
	_sync_timer.one_shot = true
	_sync_timer.wait_time = SYNC_DELAY_SECONDS
	add_child(_sync_timer)
	_sync_timer.timeout.connect(_flush_sync)
	_load_cached_entitlements()
	_load_revive_charges()
	call_deferred("_initialize")


func wait_until_initialized(max_seconds := 8.0) -> void:
	if is_initialized:
		return
	var waited := 0.0
	while waited < max_seconds and not is_initialized:
		await get_tree().create_timer(0.1).timeout
		waited += 0.1


func notify_local_save() -> void:
	_mark_dirty()


func cloud_save_enabled() -> bool:
	return _cloud_enabled


func set_cloud_save_enabled(enabled: bool) -> void:
	var mode := "auto" if enabled else "disable"
	if platform == "web":
		_js_eval("(function(){try{if(window.oyapi&&window.oyapi.CloudStorage){window.oyapi.CloudStorage.Mode(%s);}return true;}catch(e){return false;}})()" % JSON.stringify(mode))
		_cloud_enabled = enabled
	elif platform == "desktop":
		var sdk := _oyplay()
		if sdk == null or int(sdk.get("status")) != OY_STATUS_READY:
			return
		var result: Dictionary = await sdk.call("cloud_set_mode", mode)
		if bool(result.get("ok", false)) and (result.get("data") is Dictionary):
			_cloud_enabled = String((result["data"] as Dictionary).get("mode", mode)) != "disable"
	if enabled and _cloud_enabled:
		_mark_dirty()


func _mark_dirty() -> void:
	if _applying_remote or not is_initialized:
		return
	_dirty = true
	_schedule_sync()


func status_label() -> String:
	if platform == "desktop":
		var sdk := _oyplay()
		if sdk != null:
			return String(sdk.call("status_name"))
	return platform


func requires_login() -> bool:
	return platform == "desktop"


func is_login_ready() -> bool:
	if platform != "desktop":
		return true
	var sdk := _oyplay()
	return sdk != null and int(sdk.get("status")) == OY_STATUS_READY


func get_player_info() -> Dictionary:
	var info := {
		"logged_in": is_login_ready(),
		"nickname": "",
		"player_id": "",
		"kind": "",
		"sdk_login": _sdk_login_active,
		"drm_test": _drm_test_mode,
		"cloud_enabled": _cloud_enabled,
	}
	if platform != "desktop":
		return info
	var sdk := _oyplay()
	if sdk == null or int(sdk.get("status")) != OY_STATUS_READY:
		return info
	var result: Dictionary = await sdk.call("get_session")
	if not bool(result.get("ok", false)) or not (result.get("data") is Dictionary):
		return info
	var data: Dictionary = result["data"]
	var player = data.get("player")
	if not (player is Dictionary):
		return info
	info["nickname"] = str((player as Dictionary).get("nickname", ""))
	info["player_id"] = str((player as Dictionary).get("id", ""))
	info["kind"] = str(data.get("kind", ""))
	return info


func get_owned_product_skus() -> Dictionary:
	var result: Dictionary = _owned_skus.duplicate(true)
	for sku in _license_skus.keys():
		result[sku] = true
	return result


func owns_product_sku(sku: String) -> bool:
	return _owned_skus.has(sku) or _license_skus.has(sku)


func owns_skin(skin_id: String) -> bool:
	if skin_id.is_empty():
		return true
	if platform != "desktop":
		return true
	var sku: String = String(SKIN_PRODUCT_SKUS.get(skin_id, ""))
	if sku.is_empty():
		return true
	return owns_product_sku(sku)


func get_revive_charges() -> int:
	return maxi(_revive_charges, 0)


func consume_revive_charge() -> bool:
	if _revive_charges <= 0:
		return false
	_revive_charges -= 1
	_store_revive_charges()
	return true


func _load_revive_charges() -> void:
	_revive_charges = 0
	if not FileAccess.file_exists(REVIVE_SAVE_PATH):
		return
	var file := FileAccess.open(REVIVE_SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary:
		_revive_charges = maxi(int((parsed as Dictionary).get("count", 0)), 0)


func _store_revive_charges() -> void:
	var file := FileAccess.open(REVIVE_SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"version": 1, "count": _revive_charges}))
		file.close()
	revive_inventory_changed.emit(_revive_charges)
	notify_local_save()


func drm_test_mode() -> bool:
	return _drm_test_mode


func has_sdk_login() -> bool:
	return _sdk_login_active


func notify_main_menu_ready() -> void:
	if not _pending_interactive_login or _login_in_progress:
		return
	if platform != "desktop":
		_pending_interactive_login = false
		return
	var sdk := _oyplay()
	if sdk == null or int(sdk.get("status")) != OY_STATUS_NOT_LAUNCHED:
		_pending_interactive_login = false
		return
	_pending_interactive_login = false
	call_deferred("request_login")


func refresh_entitlements() -> void:
	if platform != "desktop" or _refreshing_entitlements:
		return
	var sdk := _oyplay()
	if sdk == null or int(sdk.get("status")) != OY_STATUS_READY:
		return
	_refreshing_entitlements = true
	var products: Dictionary = await sdk.call("products_list")
	if bool(products.get("ok", false)) and products.get("data") is Dictionary:
		_revive_product_id = _extract_product_id(products["data"], REVIVE_PRODUCT_SKU)
	var result: Dictionary = await sdk.call("my_entitlements")
	if bool(result.get("ok", false)) and result.get("data") is Dictionary:
		_store_owned_skus(_extract_skus(result["data"]))
		await _grant_revive_entitlements(_count_revive_entitlements(result["data"]))
	var license: Dictionary = await sdk.call("get_license")
	if bool(license.get("ok", false)) and license.get("data") is Dictionary:
		var license_root: Dictionary = license["data"]
		var license_data: Dictionary = license_root
		if license_root.get("license") is Dictionary:
			license_data = license_root["license"]
		_drm_test_mode = bool(license_data.get("test", license_root.get("test", false)))
		_license_skus.clear()
		var licensed_products: Variant = license_data.get("products", [])
		if licensed_products is Array:
			for product in licensed_products:
				if product is Dictionary:
					var sku: String = str(product.get("sku", ""))
					if not sku.is_empty():
						_license_skus[sku] = true
	_refreshing_entitlements = false
	entitlements_changed.emit(get_owned_product_skus())


func _grant_revive_entitlements(count: int) -> void:
	if count <= 0 or _revive_product_id <= 0:
		return
	var sdk := _oyplay()
	if sdk == null or int(sdk.get("status")) != OY_STATUS_READY:
		return
	var granted := 0
	for i in range(mini(count, 64)):
		var result: Dictionary = await sdk.call("consume_entitlement", _revive_product_id)
		if not bool(result.get("ok", false)):
			break
		_revive_charges += 1
		granted += 1
	if granted > 0:
		_store_revive_charges()


func _extract_product_id(value: Variant, target_sku: String) -> int:
	if value is Dictionary:
		var entry: Dictionary = value
		if str(entry.get("sku", "")) == target_sku:
			for key in ["product_id", "id"]:
				var product_id := int(entry.get(key, 0))
				if product_id > 0:
					return product_id
		for item in entry.values():
			var found := _extract_product_id(item, target_sku)
			if found > 0:
				return found
	elif value is Array:
		for item in value:
			var found := _extract_product_id(item, target_sku)
			if found > 0:
				return found
	return 0


func _count_revive_entitlements(value: Variant) -> int:
	if value is Dictionary:
		var entry: Dictionary = value
		var sku := str(entry.get("sku", ""))
		var product_id := int(entry.get("product_id", entry.get("id", 0)))
		if sku == REVIVE_PRODUCT_SKU or (_revive_product_id > 0 and product_id == _revive_product_id):
			return 1
		var count := 0
		for item in entry.values():
			count += _count_revive_entitlements(item)
		return count
	if value is Array:
		var count := 0
		for item in value:
			count += _count_revive_entitlements(item)
		return count
	return 0


func _initialize() -> void:
	if OS.has_feature("web"):
		platform = "web"
		_initialize_web()
	elif OS.has_feature("windows") or OS.has_feature("macos") or OS.has_feature("linuxbsd"):
		platform = "desktop"
		await _initialize_desktop()
	else:
		platform = "offline"
	is_initialized = true
	initialized.emit(platform != "offline")


func _initialize_web() -> void:
	if not Engine.has_singleton("JavaScriptBridge"):
		platform = "offline"
		return
	var available := _js_eval("(function(){try{return !!(window.oyapi&&window.oyapi.CloudStorage);}catch(e){return false;}})()")
	if available != "true":
		platform = "offline"
		return
	_js_eval("(function(){try{window.__oyCloudStorage=(window.oyapi&&window.oyapi.CloudStorage)?window.oyapi.CloudStorage:null;return true;}catch(e){window.__oyCloudStorage=null;return false;}})()")
	var bridge := Engine.get_singleton("JavaScriptBridge")
	var storage = bridge.call("get_interface", "__oyCloudStorage")
	if storage != null:
		_cloud_sync_callback = bridge.call("create_callback", Callable(self, "_on_cloud_sync_js"))
		if _cloud_sync_callback != null:
			_cloud_sync_off = storage.call("OnSync", _cloud_sync_callback)
	_js_eval("(function(){try{if(window.oyapi&&window.oyapi.CloudStorage){window.oyapi.CloudStorage.CloudSync();}return true;}catch(e){return false;}})()")
	_import_web_local_storage()


func _import_web_local_storage() -> void:
	if platform != "web":
		return
	_applying_remote = true
	for key in SAVE_KEYS:
		var js := "(function(){try{var v=localStorage.getItem(%s);return v===null?'':v;}catch(e){return '';}})()" % JSON.stringify(key)
		var text := _js_eval(js)
		if not text.is_empty():
			_write_text(String(SAVE_PATHS[key]), text)
	_reload_managers()
	_applying_remote = false


func _on_cloud_sync_js(_args: Array) -> void:
	if not is_initialized or platform != "web":
		return
	call_deferred("_import_web_local_storage")


func request_login() -> void:
	if platform != "desktop" or _login_in_progress:
		return
	var sdk := _oyplay()
	if sdk == null or int(sdk.get("status")) != OY_STATUS_NOT_LAUNCHED:
		return
	_login_in_progress = true
	await sdk.call("login_interactive")
	_login_in_progress = false
	var ready := int(sdk.get("status")) == OY_STATUS_READY
	if ready:
		_sdk_login_active = true
		await _load_cloud_after_ready()
	login_changed.emit(ready)


func request_logout() -> void:
	if platform != "desktop" or _login_in_progress:
		return
	var sdk := _oyplay()
	if sdk == null:
		return
	if _dirty:
		await _flush_sync()
	var result: Dictionary = await sdk.call("login_logout")
	var data: Dictionary = result.get("data", {}) if result.get("data") is Dictionary else {}
	if not bool(data.get("handled", false)):
		return
	_sdk_login_active = false
	_pending_interactive_login = false
	_clear_cached_entitlements()
	login_changed.emit(false)


func _initialize_desktop() -> void:
	var sdk := _oyplay()
	if sdk == null:
		return
	sdk.call("initialize", GAME_ID)
	var status := int(sdk.get("status"))
	if status == OY_STATUS_NOT_LAUNCHED:
		var restored: Dictionary = await sdk.call("login_restore")
		if bool(restored.get("ok", false)):
			_sdk_login_active = true
		status = int(sdk.get("status"))
		if status != OY_STATUS_READY:
			_pending_interactive_login = true
			return
	if status != OY_STATUS_READY:
		return
	await _load_cloud_after_ready()


func _load_cloud_after_ready() -> void:
	var sdk := _oyplay()
	if sdk == null or int(sdk.get("status")) != OY_STATUS_READY:
		return
	await refresh_entitlements()
	var result: Dictionary = await sdk.call("cloud_load")
	if not bool(result.get("ok", false)):
		return
	if not (result.get("data") is Dictionary):
		return
	var data: Dictionary = result["data"]
	_cloud_enabled = String(data.get("mode", "auto")) != "disable"
	if not _cloud_enabled:
		return
	var save = data.get("save")
	if save is Dictionary:
		var save_data = (save as Dictionary).get("data")
		if save_data is Dictionary:
			_apply_remote_save(save_data)
	_mark_dirty()


func _schedule_sync() -> void:
	if _sync_timer == null:
		return
	if not _sync_timer.is_stopped():
		_sync_timer.stop()
	_sync_timer.start()


func _can_sync_cloud() -> bool:
	if not _cloud_enabled:
		return false
	match platform:
		"web":
			return true
		"desktop":
			var sdk := _oyplay()
			return sdk != null and int(sdk.get("status")) == OY_STATUS_READY
		_:
			return false


func _flush_sync() -> void:
	if not _dirty or _syncing or _applying_remote:
		return
	if not _can_sync_cloud():
		return
	_syncing = true
	_dirty = false
	if platform == "web":
		_flush_web()
	elif platform == "desktop":
		var sdk := _oyplay()
		if sdk != null and int(sdk.get("status")) == OY_STATUS_READY:
			var payload := _capture_saves()
			if not payload.is_empty():
				var result: Dictionary = await sdk.call("cloud_sync", payload)
				if bool(result.get("ok", false)) and (result.get("data") is Dictionary):
					var save_obj: Dictionary = result["data"]
					var save_data = save_obj.get("data")
					if save_data is Dictionary:
						_apply_remote_save(save_data)
				elif int(result.get("status", 0)) == 409:
					_cloud_enabled = false
	_syncing = false
	if _dirty:
		_schedule_sync()


func _flush_web() -> void:
	var all_written := true
	for key in SAVE_KEYS:
		var text := _read_text(String(SAVE_PATHS[key]))
		var js := "(function(){try{localStorage.setItem(%s,%s);return true;}catch(e){return false;}})()" % [JSON.stringify(key), JSON.stringify(text)]
		if _js_eval(js) != "true":
			all_written = false
	if not all_written:
		return
	_js_eval("(function(){try{if(window.oyapi&&window.oyapi.CloudStorage){window.oyapi.CloudStorage.CloudSync();}return true;}catch(e){return false;}})()")


func _capture_saves() -> Dictionary:
	var data := {}
	var total := 0
	for key in SAVE_KEYS:
		var text := _read_text(String(SAVE_PATHS[key]))
		total += text.to_utf8_buffer().size()
		data[key] = text
	if total > 5 * 1024 * 1024:
		push_warning("OY cloud save payload exceeds 5 MiB: %d bytes" % total)
		return {}
	return data


func _apply_remote_save(save: Dictionary) -> void:
	_applying_remote = true
	_apply_saves(save)
	_reload_managers()
	_applying_remote = false


func _apply_saves(save: Dictionary) -> void:
	for key in SAVE_KEYS:
		if not save.has(key):
			continue
		var text := str(save[key])
		if text.is_empty():
			continue
		_write_text(String(SAVE_PATHS[key]), text)


func _oyplay() -> Node:
	return get_node_or_null("/root/OYPlay")


func _reload_managers() -> void:
	var records := get_node_or_null("/root/RunRecords")
	if records != null:
		records.call("load_data")
	var achievements := get_node_or_null("/root/AchievementManager")
	if achievements != null:
		achievements.call("load_data")
	var settings := get_node_or_null("/root/SettingsManager")
	if settings != null:
		settings.call("load_locale")
		settings.call("load_quality")
		settings.call("apply_locale")
	var skins := get_node_or_null("/root/SkinManager")
	if skins != null:
		skins.call("load_current_skin")
		skins.call("load_debug_mode")
		skins.call("load_scene_mode")
	var sound := get_node_or_null("/root/SoundManager")
	if sound != null:
		sound.call("load_music_preference")
	_load_revive_charges()


func _clear_cached_entitlements() -> void:
	_owned_skus.clear()
	_license_skus.clear()
	_drm_test_mode = false
	if FileAccess.file_exists(ENTITLEMENT_CACHE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ENTITLEMENT_CACHE_PATH))
	entitlements_changed.emit(get_owned_product_skus())


func _load_cached_entitlements() -> void:
	if not FileAccess.file_exists(ENTITLEMENT_CACHE_PATH):
		return
	var file := FileAccess.open(ENTITLEMENT_CACHE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary:
		_owned_skus = parsed


func _store_owned_skus(skus: Dictionary) -> void:
	_owned_skus = skus.duplicate(true)
	var file := FileAccess.open(ENTITLEMENT_CACHE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(_owned_skus))
		file.close()
	entitlements_changed.emit(get_owned_product_skus())


func _extract_skus(value: Variant) -> Dictionary:
	var result := {}
	_collect_skus(value, result)
	return result


func _collect_skus(value: Variant, result: Dictionary) -> void:
	if value is Dictionary:
		if value.has("sku"):
			var sku := str(value.get("sku", ""))
			if not sku.is_empty():
				result[sku] = true
		for item in value.values():
			_collect_skus(item, result)
	elif value is Array:
		for item in value:
			_collect_skus(item, result)


func _read_text(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	var text := file.get_as_text()
	file.close()
	return text


func _write_text(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(text)
	file.close()


func _js_eval(js: String) -> String:
	if not Engine.has_singleton("JavaScriptBridge"):
		return ""
	var bridge := Engine.get_singleton("JavaScriptBridge")
	if bridge == null:
		return ""
	return String(bridge.call("eval", js, true))
