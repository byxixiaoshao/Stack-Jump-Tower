# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 跳跃堆塔项目作者
# 本程序为自由软件：可依据 AGPL-3.0 再分发与修改；详见 LICENSE。
# 代码由 opencode/big-pickle 生成；项目实际开始开发时间：2026-11-27 00:46（本地时间）。
extends Node3D

enum State { IDLE, CHARGING, FLYING, REVIVE_CHOICE, FALLING, GAME_OVER }
enum SettlePhase { NONE, ZOOM, ORBIT, BUTTONS, READY }

@export_group("Settle Rotation")
@export_range(-3.0, 3.0, 0.05) var settle_orbit_speed: float = 0.55

@export_group("Camera Blur")
@export_range(0.0, 16.0, 0.1) var blur_max_amount: float = 8.0
@export_range(0.0, 16.0, 0.1) var blur_idle_amount: float = 0.0
@export_range(0.0, 16.0, 0.1) var blur_charging_amount: float = 0.7
@export_range(0.0, 16.0, 0.1) var blur_flying_amount: float = 0.7
@export_range(0.0, 16.0, 0.1) var blur_falling_amount: float = 1.4
@export_range(0.0, 16.0, 0.1) var blur_pause_amount: float = 3.0
@export_range(0.0, 16.0, 0.1) var blur_game_over_amount: float = 6.0
@export_range(0.0, 16.0, 0.1) var blur_transition_amount: float = 4.0
@export_range(0.1, 20.0, 0.1) var blur_in_speed: float = 6.0
@export_range(0.1, 20.0, 0.1) var blur_out_speed: float = 8.0

@export_group("Screen Fog")
@export_range(0.0, 1.0, 0.01) var fog_gray_day: float = 0.60
@export_range(0.0, 1.0, 0.01) var fog_gray_night: float = 0.14

const BLOCK_HEIGHT: float = 0.6
const MIN_JUMP: float = 2.4
const MAX_JUMP: float = 4.2
const CHARGE_SECONDS: float = 1.75
const FLIGHT_SECONDS: float = 0.68
const PERFECT_DISTANCE: float = 0.10
const PERFECT_FLOOR: float = 0.03
const CHARGE_TIER_DISTANCE: float = 0.20
const CHARGE_TIER_FLOOR: float = 0.055
const CLOSE_RATIO: float = 0.24
const GOOD_RATIO: float = 0.45
const EDGE_RATIO: float = 0.66
const TIER_SLIGHT_STEP: float = 0.45
const TIER_CLOSE_STEP: float = 1.0
const TIER_GOOD_STEP: float = 1.7
const TIER_OFFSET_STEP: float = 2.6
const FAIL_OVERLAP: float = 0.04
const PLATFORM_RADIAL_JITTER: float = 0.40
const LAUNCH_OFFSET_RANGE: float = 0.12
const NEAR_WINDOW_BONUS: float = 1.12
const FAR_WINDOW_PENALTY: float = 0.92
const FAR_CHARGE_SPEED: float = 1.05
const DIFFICULTY_BLOCK_CAP: float = 40.0
const DIFFICULTY_SCORE_CAP: float = 400.0
const DIFFICULTY_BLOCK_WEIGHT: float = 0.68
const DIFFICULTY_SCORE_WEIGHT: float = 0.32
const DIFFICULTY_SPEED_BONUS: float = 0.45
const STREAK_SPEED_STEP: float = 0.06
const STREAK_SPEED_CAP: float = 6.0
const DIFFICULTY_WINDOW_TIGHTEN: float = 0.78
const SETTLE_BUTTON_SECONDS: float = 0.62
const GAME_OVER_FADE_SECONDS: float = 0.70
const TUTORIAL_CONFIG := "user://tutorial.cfg"
const REPLAY_EASE_SECONDS: float = 0.45
const REPLAY_ZOOM_MIN: float = 10.0
const REPLAY_ZOOM_MAX: float = 40.0
const REPLAY_WHEEL_ZOOM_STEP: float = 1.6
const ACCENT_COLOR := Color(0.36, 0.64, 0.61, 1.0)
const SURFACE_COLOR := Color(0.42, 0.46, 0.47, 1.0)
const LANDING_FLASH_SECONDS: float = 0.12
const MAIN_MENU_SCENE_PATH := "res://scenes/main_menu.tscn"
const SKY_STAR_START_BLOCKS: int = 200
const SKY_STAR_FULL_BLOCKS: int = 240
const REPLAY_STAR_START_OFFSET: float = 1.5
const REPLAY_STAR_FULL_OFFSET: float = 6.0
const INITIAL_TOP_AREA: float = 2.4 * 2.4
const SMALL_CONTACT_RATIO: float = 0.10
const SMALL_CONTACT_AREA: float = INITIAL_TOP_AREA * SMALL_CONTACT_RATIO

var state: State = State.IDLE
var score: int = 0
var charge: float = 0.0
var charge_direction: float = 1.0
var paused: bool = false
var timer_started: bool = false
var run_start_msec: int = 0
var pause_start_msec: int = 0
var paused_total_msec: int = 0
var elapsed_msec: int = 0
var flight_t: float = 0.0
var flight_start := Vector3.ZERO
var flight_end := Vector3.ZERO
var flight_height: float = 1.0
var fall_velocity: float = 0.0
var fall_drift := Vector3.ZERO
var fly_dir := Vector3(0.0, 0.0, -1.0)
var flight_distance: float = 0.0
var game_over_at_msec: int = 0
var perfect_streak: int = 0
var perfect_prefix: int = 0
var focus_streak: int = 0
var max_focus_streak: int = 0
var revive_used: bool = false
var revive_pending: bool = false

var top_center := Vector3.ZERO
var top_size := Vector3(2.4, BLOCK_HEIGHT, 2.4)
var launcher_offset: float = 0.0

var blocks: Array[Node3D] = []
var block_pool: Array[Node3D] = []
var all_block_states: Array[Dictionary] = []
var flying_block: Node3D
var active_platform_index: int = 0
var settle_phase: int = SettlePhase.NONE
var settle_time: float = 0.0
var transition_busy: bool = false
var pending_flash_action: String = ""
var replay_mode: bool = false
var replay_run_data: Dictionary = {}
var replay_restore_skin: bool = false
var replay_scroll_offset: float = 0.0
var replay_scroll_min: float = -2.0
var replay_scroll_max: float = 2.0
var replay_dragging: bool = false
var replay_drag_start: Vector2 = Vector2.ZERO
var replay_drag_scroll: float = 0.0
var replay_drag_orbit: float = 0.0
var replay_target_scroll: float = 0.0
var replay_target_orbit: float = 0.0
var replay_scroll_from: float = 0.0
var replay_orbit_from: float = 0.0
var replay_ease_time: float = 1.0
var replay_target_zoom: float = 16.0
var replay_zoom_from: float = 16.0
var replay_touch_points: Dictionary = {}
var replay_pinch_distance: float = 0.0
var replay_pinch_base_zoom: float = 16.0
var charge_source: String = ""
var launcher_platforms: Array[Node3D] = []

var launcher_fade_meshes: Array[MeshInstance3D] = []
var launcher_fade_originals: Array[Material] = []
var launcher_fade_copies: Array[Material] = []
var launcher_fade_visibles: Array[bool] = []
var launcher_fade_time: float = 0.0
var launcher_fade_active: bool = false
var landing_flashes: Array[Dictionary] = []
var landing_flash_pool: Array[MeshInstance3D] = []
var landing_flash_mesh: BoxMesh = null
var sky_material: PanoramaSkyMaterial = null
var sky_base_image: Image = null
var sky_stars_image: Image = null
var sky_star_mix: float = 0.0
var sky_applied_mix: float = -1.0

@onready var ui: CanvasLayer = $UI
@onready var pause_button: Button = $UI/Header/PauseButton
@onready var world_environment: WorldEnvironment = $WorldEnvironment
@onready var blur: ColorRect = $BlurLayer/BlurRect
@onready var fog_layer: CanvasLayer = $FogLayer
@onready var fog_material: ShaderMaterial = $FogLayer/FogRect.material as ShaderMaterial
@onready var block_factory: Node3D = $BlockFactory
@onready var debris: Node3D = $DebrisRoot
@onready var impact: Node3D = $ImpactRoot
@onready var background_towers: Node3D = $BackgroundTowers
@onready var stack_camera: Node3D = $CameraAnchor
@onready var pedestal: Node3D = $Pedestal
@onready var pedestal_body: MeshInstance3D = $Pedestal/Body
@onready var tower_base: Node3D = $Pedestal/TowerBase
@onready var tower_base_body: MeshInstance3D = $Pedestal/TowerBase/Body
@onready var launcher_block: Node3D = $Pedestal/LauncherBlock
@onready var launcher_block_body: MeshInstance3D = $Pedestal/LauncherBlock/Body

var block_palette: Array[Color] = []
var color_phase: int = 0


func _ready() -> void:
	randomize()
	refresh_block_palette()
	var skin_manager := get_node_or_null("/root/SkinManager")
	if skin_manager != null:
		skin_manager.connect("skin_changed", Callable(self, "_on_skin_changed"))
	var settings := get_node_or_null("/root/SettingsManager")
	if settings != null:
		settings.connect("quality_changed", Callable(self, "_on_quality_changed"))
	launcher_platforms.append($Pedestal/LauncherPlatformLeft as Node3D)
	launcher_platforms.append($Pedestal/LauncherPlatformRight as Node3D)
	ui.call("setup")
	apply_scene_mode()
	ui.connect("restart_requested", Callable(self, "request_restart"))
	ui.connect("menu_requested", Callable(self, "request_main_menu"))
	ui.connect("pause_toggled", Callable(self, "_on_pause_button_pressed"))
	ui.connect("flash_peak", Callable(self, "_on_flash_peak"))
	ui.connect("flash_finished", Callable(self, "finish_flash"))
	ui.connect("tutorial_dismissed", Callable(self, "dismiss_tutorial"))
	ui.connect("revive_requested", Callable(self, "request_revive"))
	ui.connect("revive_declined", Callable(self, "decline_revive"))
	stack_camera.connect("settle_finished", Callable(self, "_on_settle_finished"))
	ui.call("set_revive_available", false)

	block_factory.call("setup")
	blur.call("set_max_amount", blur_max_amount)
	apply_quality_settings()
	debris.call("setup", block_factory)
	impact.call("setup")
	_build_world()
	_warmup_block_materials()
	_warmup_landing_flash()
	for platform in launcher_platforms:
		platform.call("setup_visual", base_material(SURFACE_COLOR, Vector3(2.4, BLOCK_HEIGHT, 2.4)), block_factory.call("make_outline_material"))
		platform.call("setup", tower_base.global_position)
	var records := get_run_records()
	if records != null and bool(records.call("is_replay_mode")):
		background_towers.call("set_enabled", false)
		var replay_run: Dictionary = records.call("get_replay_run")
		enter_replay(replay_run)
		return
	background_towers.call("setup", records)
	apply_quality_settings()
	reset_game()
	ui.call("show_intro_flash", get_transition_flash_color())
	maybe_show_tutorial()


func get_transition_flash_color() -> Color:
	var manager := get_node_or_null("/root/SkinManager")
	if manager != null:
		return manager.call("get_transition_flash_color")
	return Color(1, 1, 1, 1)


func make_gradient_sky(top_color: Color, bottom_color: Color) -> Sky:
	sky_base_image = make_gradient_panorama(top_color, bottom_color)
	if sky_stars_image == null:
		sky_stars_image = make_star_panorama()
	sky_material = PanoramaSkyMaterial.new()
	var sky := Sky.new()
	sky.sky_material = sky_material
	sky_applied_mix = -1.0
	rebuild_sky_panorama()
	return sky


func make_gradient_panorama(top_color: Color, bottom_color: Color) -> Image:
	var image := Image.create(512, 256, false, Image.FORMAT_RGBA8)
	for y in range(256):
		var t := float(y) / 255.0
		var shaped := clampf(t * 1.6 - 0.3, 0.0, 1.0)
		var row_color := top_color.lerp(bottom_color, shaped)
		for x in range(512):
			image.set_pixel(x, y, row_color)
	return image


func make_star_panorama() -> Image:
	var image := Image.create(512, 256, false, Image.FORMAT_RGBA8)
	for y in range(256):
		var t := float(y) / 255.0
		var shaped := clampf(t * 1.6 - 0.3, 0.0, 1.0)
		var row_color := Color(0.0, 0.004, 0.025, 1.0).lerp(Color(0.02, 0.035, 0.075, 1.0), shaped)
		for x in range(512):
			image.set_pixel(x, y, row_color)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261128
	for _i in range(900):
		var x := rng.randi_range(0, 511)
		var y := rng.randi_range(2, 198)
		var fade := clampf(float(200 - y) / 120.0, 0.0, 1.0)
		var brightness: float = rng.randf_range(0.42, 1.0) * fade
		var star_color := Color(0.85 * brightness, 0.92 * brightness, 1.0 * brightness, 1.0)
		image.set_pixel(x, y, star_color)
		if brightness > 0.72 and x > 0 and y > 0:
			image.set_pixel(x - 1, y, Color(0.55 * brightness * 0.28, 0.68 * brightness * 0.28, 0.82 * brightness * 0.28, 1.0))
			image.set_pixel(x, y - 1, Color(0.55 * brightness * 0.28, 0.68 * brightness * 0.28, 0.82 * brightness * 0.28, 1.0))
	return image


func rebuild_sky_panorama() -> void:
	if sky_material == null or sky_base_image == null or sky_stars_image == null:
		return
	if absf(sky_star_mix - sky_applied_mix) < 0.005:
		return
	var image := Image.create(512, 256, false, Image.FORMAT_RGBA8)
	for y in range(256):
		for x in range(512):
			var mixed := sky_base_image.get_pixel(x, y).lerp(sky_stars_image.get_pixel(x, y), sky_star_mix)
			image.set_pixel(x, y, mixed)
	sky_material.panorama = ImageTexture.create_from_image(image)
	sky_applied_mix = sky_star_mix


func update_sky_stars() -> void:
	var block_count: int = all_block_states.size()
	if replay_mode:
		block_count = int(replay_run_data.get("blocks_count", block_count))
	var progress := clampf(
		float(block_count - SKY_STAR_START_BLOCKS) / float(SKY_STAR_FULL_BLOCKS - SKY_STAR_START_BLOCKS),
		0.0,
		1.0
	)
	if replay_mode:
		var upward := maxf(0.0, replay_scroll_offset)
		var replay_progress := clampf(
			(upward - REPLAY_STAR_START_OFFSET) / (REPLAY_STAR_FULL_OFFSET - REPLAY_STAR_START_OFFSET),
			0.0,
			1.0
		)
		progress = maxf(progress, replay_progress)
	if absf(progress - sky_star_mix) < 0.002:
		return
	sky_star_mix = progress
	rebuild_sky_panorama()


func apply_scene_mode() -> void:
	var manager := get_node_or_null("/root/SkinManager")
	if manager == null:
		return
	var source_env := world_environment.environment
	if source_env == null:
		return
	var env := source_env.duplicate(true) as Environment
	if env == null:
		return
	world_environment.environment = env
	var night := bool(manager.call("is_night_mode"))
	var palette: Dictionary = manager.call("get_night_scene_palette" if night else "get_day_scene_palette")
	ui.call("apply_scene_palette", palette, night)
	var background_color: Color = palette.get("background_color", env.background_color)
	var ambient_color: Color = palette.get("ambient_light_color", env.ambient_light_color)
	var fog_color: Color = palette.get("fog_light_color", env.fog_light_color)
	var sky_top: Color = palette.get("sky_top", background_color)
	var sky_bottom: Color = palette.get("sky_bottom", background_color)
	env.background_color = background_color
	env.ambient_light_color = ambient_color
	env.fog_light_color = fog_color
	var fog_gray := fog_gray_night if night else fog_gray_day
	var fog_overlay := Color(fog_gray, fog_gray, fog_gray, 1.0)
	if fog_material != null:
		fog_material.set_shader_parameter("fog_color", fog_overlay)
	env.background_mode = Environment.BG_SKY
	env.sky = make_gradient_sky(sky_top, sky_bottom)


func play_sound(sound_name: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var manager := get_node_or_null("/root/SoundManager")
	if manager != null:
		manager.call("play", sound_name, volume_db, pitch)


func get_run_records() -> Node:
	return get_node_or_null("/root/RunRecords")


func notify_achievement(id: String) -> void:
	var achievements := get_node_or_null("/root/AchievementManager")
	if achievements != null:
		achievements.call("unlock", id)


func vec3_data(value: Vector3) -> Dictionary:
	return {"x": value.x, "y": value.y, "z": value.z}


func vec2_data(value: Vector2) -> Dictionary:
	return {"x": value.x, "y": value.y}


func color_hex(value: Color) -> String:
	return "#%02X%02X%02X" % [
		int(clampf(value.r, 0.0, 1.0) * 255.0),
		int(clampf(value.g, 0.0, 1.0) * 255.0),
		int(clampf(value.b, 0.0, 1.0) * 255.0)
	]


func transform_data(value: Transform3D) -> Dictionary:
	return {
		"origin": vec3_data(value.origin),
		"x": vec3_data(value.basis.x),
		"y": vec3_data(value.basis.y),
		"z": vec3_data(value.basis.z)
	}


func current_skin_id() -> String:
	var manager := get_node_or_null("/root/SkinManager")
	if manager == null:
		return ""
	return String(manager.call("get_skin_id"))


func current_elapsed_msec() -> int:
	if not timer_started:
		return 0
	return maxi(0, Time.get_ticks_msec() - run_start_msec - paused_total_msec)


func platform_states() -> Array:
	var states: Array = []
	for i in range(launcher_platforms.size()):
		var platform: Node3D = launcher_platforms[i]
		var axis: Vector2 = platform.call("get_axis")
		states.append({
			"index": i,
			"position": vec3_data(platform.global_position),
			"axis": vec2_data(axis),
			"base_distance": float(platform.call("get_base_distance"))
		})
	return states


func collect_final_blocks() -> Array:
	var states: Array = []
	if not all_block_states.is_empty():
		for block_state in all_block_states:
			states.append(block_state.duplicate(true))
		return states
	for i in range(blocks.size()):
		var block: Node3D = blocks[i]
		states.append({
			"index": int(block.get_meta("block_index", i)),
			"position": vec3_data(block.global_position),
			"scale": vec3_data(block.get_meta("block_size", Vector3(2.4, BLOCK_HEIGHT, 2.4))),
			"rotation": vec3_data(block.rotation)
		})
	return states


func build_run_start_data() -> Dictionary:
	var palette: Array[String] = []
	for color in block_palette:
		palette.append(color_hex(color))
	var pattern_offset: Vector2 = block_factory.get("pattern_offset")
	return {
		"scene_version": 1,
		"skin_id": current_skin_id(),
		"color_phase": color_phase,
		"palette": palette,
		"pattern_offset": vec2_data(pattern_offset),
		"block_height": BLOCK_HEIGHT,
		"top_center": vec3_data(top_center),
		"top_size": vec3_data(top_size),
		"tower_base_transform": transform_data(tower_base.global_transform),
		"tower_base_scale": vec3_data(tower_base.scale),
		"platforms": platform_states(),
		"rules": {
			"min_jump": MIN_JUMP,
			"max_jump": MAX_JUMP,
			"charge_seconds": CHARGE_SECONDS,
			"flight_seconds": FLIGHT_SECONDS,
			"perfect_distance": PERFECT_DISTANCE,
			"perfect_floor": PERFECT_FLOOR,
			"charge_tier_distance": CHARGE_TIER_DISTANCE,
			"charge_tier_floor": CHARGE_TIER_FLOOR,
			"fail_overlap": FAIL_OVERLAP
		}
	}


func build_run_finish_data(reason: String = "miss") -> Dictionary:
	return {
		"score": score,
		"duration_ms": elapsed_msec,
		"blocks_count": all_block_states.size(),
		"perfect_streak": perfect_streak,
		"perfect_prefix": perfect_prefix,
		"max_focus_streak": max_focus_streak,
		"skin_id": current_skin_id(),
		"color_phase": color_phase,
		"top_center": vec3_data(top_center),
		"top_size": vec3_data(top_size),
		"active_platform_index": active_platform_index,
		"platforms": platform_states(),
		"final_blocks": collect_final_blocks(),
		"revived": revive_used,
		"revive_count": 1 if revive_used else 0,
		"ended_reason": reason
	}


func maybe_show_tutorial() -> void:
	var config := ConfigFile.new()
	if config.load(TUTORIAL_CONFIG) == OK and config.get_value("tutorial", "seen", false):
		return
	ui.call("show_tutorial")


func dismiss_tutorial() -> void:
	var config := ConfigFile.new()
	config.set_value("tutorial", "seen", true)
	config.save(TUTORIAL_CONFIG)
	var platform := get_node_or_null("/root/OYPlayService")
	if platform != null:
		platform.call("notify_local_save")
	ui.call("hide_tutorial")
	play_sound("ui")


func refresh_block_palette() -> void:
	var source: Array[Color] = []
	var skin_manager := get_node_or_null("/root/SkinManager")
	if skin_manager != null:
		source = skin_manager.call("get_block_palette")
	if source.is_empty():
		source = [
			Color(0.96, 0.96, 0.94),
			Color(0.90, 0.91, 0.89),
			Color(0.85, 0.88, 0.86),
			Color(0.79, 0.82, 0.82),
			Color(0.88, 0.89, 0.87),
			ACCENT_COLOR,
		]
	block_palette = source
	color_phase = randi() % maxi(block_palette.size(), 1)


func _on_skin_changed(_skin_id: String) -> void:
	if replay_mode:
		_apply_replay_skin(replay_restore_skin)
		_rebuild_replay_blocks()
		return
	refresh_block_palette()
	for i in range(blocks.size()):
		var block := blocks[i]
		var body := block.get_node_or_null("Body") as MeshInstance3D
		if body == null:
			continue
		var size: Vector3 = block.get_meta("block_size", top_size)
		var color: Color = block_palette[(i + color_phase) % block_palette.size()]
		body.material_override = tower_material(color, size)
		set_tower_offset(block, block.position)
		add_stencil_outline(body)
	if is_instance_valid(flying_block):
		var flying_body := flying_block.get_node_or_null("Body") as MeshInstance3D
		if flying_body != null:
			var flying_size: Vector3 = flying_block.get_meta("block_size", top_size)
			flying_body.material_override = block_material(block_palette[(blocks.size() + 1 + color_phase) % block_palette.size()], flying_size)
			add_stencil_outline(flying_body)
	if is_instance_valid(pedestal_body):
		pedestal_body.material_override = base_material(SURFACE_COLOR, Vector3(2.4, BLOCK_HEIGHT, 2.4))
		pedestal_body.material_overlay = block_factory.call("make_outline_material")
	if is_instance_valid(tower_base_body):
		tower_base_body.material_override = tower_material(block_palette[color_phase % block_palette.size()], Vector3(2.4, BLOCK_HEIGHT, 2.4))
		set_tower_offset(tower_base, tower_base.position)
		tower_base_body.material_overlay = block_factory.call("make_outline_material")
	for platform in launcher_platforms:
		platform.call("setup_visual", base_material(SURFACE_COLOR, Vector3(2.4, BLOCK_HEIGHT, 2.4)), block_factory.call("make_outline_material"))
	if not is_instance_valid(launcher_block_body):
		return
	launcher_block_body.material_override = block_material(block_palette[(blocks.size() + 1 + color_phase) % block_palette.size()], top_size)
	add_stencil_outline(launcher_block_body)


func block_material(color: Color, size: Vector3) -> Material:
	return block_factory.call("make_block_material", color, size)


func tower_material(color: Color, size: Vector3) -> Material:
	return block_factory.call("make_tower_material", color, size)


func base_material(color: Color, size: Vector3) -> Material:
	return block_factory.call("make_base_material", color, size)


func _build_world() -> void:
	pedestal_body.material_override = base_material(SURFACE_COLOR, Vector3(2.4, BLOCK_HEIGHT, 2.4))
	pedestal_body.material_overlay = block_factory.call("make_outline_material")
	pedestal_body.scale = Vector3.ONE * 0.97

	tower_base_body.material_override = tower_material(block_palette[color_phase % block_palette.size()], Vector3(2.4, BLOCK_HEIGHT, 2.4))
	set_tower_offset(tower_base, tower_base.position)
	tower_base_body.material_overlay = block_factory.call("make_outline_material")
	tower_base_body.scale = Vector3.ONE * 0.97

	launcher_block.visible = true
	launcher_block_body.visible = true
	launcher_block_body.scale = Vector3.ONE * 0.97


func add_stencil_outline(mesh: MeshInstance3D) -> void:
	if mesh == null or block_factory == null:
		return
	if mesh.material_overlay == null:
		mesh.material_overlay = block_factory.call("make_outline_material")


func make_box(size: Vector3, color: Color, kind: String = "tower") -> Node3D:
	var part_name := "tower_block" if kind == "tower" else "block"
	var root: Node3D = null
	if block_pool.size() > 0:
		root = block_pool.pop_back()
	if root == null:
		root = block_factory.call("instantiate_part", part_name, color, size, Vector3.ZERO)
		root.set_meta("part_name", part_name)
		if not OS.has_feature("web"):
			var body := root.get_node_or_null("Body") as MeshInstance3D
			if body != null:
				add_stencil_outline(body)
	_configure_box(root, size, color, part_name)
	return root


func _configure_box(root: Node3D, size: Vector3, color: Color, part_name: String) -> void:
	root.visible = true
	root.scale = size * 0.97
	root.set_meta("block_size", size)
	root.set_meta("block_color", color)
	root.set_meta("block_index", -1)
	root.set_meta("part_name", part_name)
	var body := root.get_node_or_null("Body") as MeshInstance3D
	if body == null:
		return
	if body.mesh != null and not body.has_meta("source_mesh"):
		body.set_meta("source_mesh", body.mesh)
	if not OS.has_feature("web"):
		var mat := body.material_override as ShaderMaterial
		if mat != null:
			block_factory.call("configure_existing_material", mat, color, size, part_name, Vector3.ZERO)


func _recycle_block(block: Node3D) -> void:
	if block == null or not is_instance_valid(block):
		return
	var parent := block.get_parent()
	if parent != null:
		parent.remove_child(block)
	for child in block.get_children():
		if child.name == "LandingFlashMesh":
			_recycle_landing_flash(child as MeshInstance3D)
	block.visible = false
	if block_pool.size() < 48:
		block_pool.append(block)
	else:
		block.queue_free()


func update_elapsed_time() -> void:
	if timer_started and state != State.GAME_OVER and not paused:
		elapsed_msec = maxi(0, Time.get_ticks_msec() - run_start_msec - paused_total_msec)
	ui.call("set_time", elapsed_msec)


func _on_pause_button_pressed() -> void:
	if replay_mode:
		_toggle_replay_skin(not replay_restore_skin)
		return
	toggle_pause()


func _on_quality_changed(_level: int) -> void:
	apply_quality_settings()


func apply_quality_settings() -> void:
	var settings := get_node_or_null("/root/SettingsManager")
	if settings == null:
		return
	settings.call("configure_viewport", get_viewport())
	var blur_multiplier := float(settings.call("blur_max_multiplier"))
	blur.call("set_max_amount", blur_max_amount * blur_multiplier)
	if blur_multiplier <= 0.0:
		blur.call("set_amount", 0.0)
	fog_layer.visible = bool(settings.call("fog_enabled"))
	fog_material.set_shader_parameter("grain_strength", 0.55 * float(settings.call("fog_grain_multiplier")))
	block_factory.call("set_quality_detail", settings.call("shader_detail_multiplier"))
	if not replay_mode:
		background_towers.call("set_quality_slots", settings.call("background_slot_count"))


func toggle_pause() -> void:
	if replay_mode or state == State.GAME_OVER or state == State.REVIVE_CHOICE or transition_busy:
		return
	paused = not paused
	ui.call("set_pause_charge_hidden", paused)
	play_sound("pause")
	if paused:
		pause_start_msec = Time.get_ticks_msec()
		ui.call("show_pause_buttons")
	else:
		paused_total_msec += maxi(0, Time.get_ticks_msec() - pause_start_msec)
		ui.call("hide_result_panel")
	ui.call("set_pause_display", paused, false, false)


func pick_launcher_platform_index() -> int:
	if launcher_platforms.is_empty():
		return 0
	return randi() % launcher_platforms.size()


func get_platform_axis(index: int) -> Vector2:
	var platform: Node3D = launcher_platforms[index]
	var axis: Vector2 = platform.call("get_axis")
	return axis


func set_platform_targets() -> void:
	for platform in launcher_platforms:
		platform.call("set_target", top_center, randf_range(-PLATFORM_RADIAL_JITTER, PLATFORM_RADIAL_JITTER))


func update_platforms(delta: float) -> void:
	for platform in launcher_platforms:
		platform.call("tick", delta, top_center)


func update_launcher_follow() -> void:
	if state != State.IDLE and state != State.CHARGING:
		return
	var active_platform: Node3D = launcher_platforms[active_platform_index]
	var axis: Vector2 = active_platform.call("get_axis")
	launcher_block.global_position = active_platform.global_position + Vector3(axis.x * launcher_offset, BLOCK_HEIGHT, axis.y * launcher_offset)


func get_launch_distance() -> float:
	var origin: Vector3 = launcher_block.global_position
	return Vector2(top_center.x - origin.x, top_center.z - origin.z).length()


func get_distance_pressure() -> float:
	return get_distance_pressure_for(get_launch_distance())


func get_distance_pressure_for(distance: float) -> float:
	return clampf(inverse_lerp(MIN_JUMP, MAX_JUMP, distance), 0.0, 1.0)


func get_required_charge(distance: float) -> float:
	return get_distance_pressure_for(distance)


func get_difficulty_pressure() -> float:
	var block_pressure: float = clampf(float(all_block_states.size()) / DIFFICULTY_BLOCK_CAP, 0.0, 1.0)
	var score_pressure: float = clampf(float(score) / DIFFICULTY_SCORE_CAP, 0.0, 1.0)
	return clampf(block_pressure * DIFFICULTY_BLOCK_WEIGHT + score_pressure * DIFFICULTY_SCORE_WEIGHT, 0.0, 1.0)


func get_charge_speed_factor() -> float:
	var distance_speed: float = lerpf(1.0, FAR_CHARGE_SPEED, get_distance_pressure())
	var difficulty_bonus: float = get_difficulty_pressure() * DIFFICULTY_SPEED_BONUS
	var streak_bonus: float = minf(float(perfect_streak), STREAK_SPEED_CAP) * STREAK_SPEED_STEP
	return distance_speed * (1.0 + difficulty_bonus + streak_bonus)


func get_scaled_window(distance: float, distance_window: float, floor_window: float) -> float:
	var support_size: float = minf(top_size.x, top_size.z)
	var distance_pressure: float = get_distance_pressure_for(distance)
	var distance_factor: float = lerpf(NEAR_WINDOW_BONUS, FAR_WINDOW_PENALTY, distance_pressure)
	var difficulty_factor: float = lerpf(1.0, DIFFICULTY_WINDOW_TIGHTEN, get_difficulty_pressure())
	return maxf(
		floor_window * difficulty_factor,
		distance_window * clampf(support_size / 2.4, 0.65, 1.0) * distance_factor * difficulty_factor
	)


func get_perfect_window(distance: float) -> float:
	return get_scaled_window(distance, PERFECT_DISTANCE, PERFECT_FLOOR)


func get_tier_window(distance: float) -> float:
	return get_scaled_window(distance, CHARGE_TIER_DISTANCE, CHARGE_TIER_FLOOR)


func get_perfect_charge_half_window(distance: float) -> float:
	return maxf(get_perfect_window(distance) / maxf(MAX_JUMP - MIN_JUMP, 0.001), 0.006)


func get_tier_charge_half_window(distance: float) -> float:
	return maxf(get_tier_window(distance) / maxf(MAX_JUMP - MIN_JUMP, 0.001), 0.006)


func update_charge_marker() -> void:
	var target_distance: float = get_launch_distance()
	var required_charge: float = get_required_charge(target_distance)
	var perfect_half_window: float = get_perfect_charge_half_window(target_distance)
	var tier_half_window: float = get_tier_charge_half_window(target_distance)
	ui.call("set_charge_marker", required_charge, perfect_half_window, tier_half_window)


func reset_rotation_rig() -> void:
	pedestal.rotation.y = 0.0


func reset_game() -> void:
	reset_rotation_rig()
	for block in blocks:
		_recycle_block(block)
	blocks.clear()
	all_block_states.clear()
	debris.call("clear")
	impact.call("clear")
	clear_landing_flashes()
	restore_launcher_fade()
	flying_block = null
	active_platform_index = pick_launcher_platform_index()

	state = State.IDLE
	score = 0
	revive_used = false
	revive_pending = false
	replay_mode = false
	replay_restore_skin = false
	replay_run_data.clear()
	replay_pinch_distance = 0.0
	replay_pinch_base_zoom = 16.0
	charge = 0.0
	charge_direction = 1.0
	charge_source = ""
	paused = false
	timer_started = false
	run_start_msec = 0
	pause_start_msec = 0
	paused_total_msec = 0
	elapsed_msec = 0
	flight_t = 0.0
	flight_distance = 0.0
	fall_velocity = 0.0
	perfect_streak = 0
	perfect_prefix = 0
	focus_streak = 0
	max_focus_streak = 0
	sky_star_mix = 0.0
	rebuild_sky_panorama()

	settle_phase = SettlePhase.NONE
	settle_time = 0.0
	fly_dir = Vector3(0.0, 0.0, -1.0)
	top_center = tower_base.global_position
	top_size = Vector3(2.4, BLOCK_HEIGHT, 2.4)

	for platform in launcher_platforms:
		platform.call("reset_position", tower_base.global_position)

	ui.call("reset", transition_busy)
	ui.call("set_pause_charge_hidden", false)
	ui.call("set_charge_suppressed", false, true)
	ui.call("set_pause_display", false, false, false)
	stack_camera.call("reset_rig")
	blur.call("set_amount", blur_idle_amount)
	tower_base_body.material_override = tower_material(block_palette[color_phase % block_palette.size()], Vector3(2.4, BLOCK_HEIGHT, 2.4))
	set_tower_offset(tower_base, tower_base.position)
	tower_base_body.material_overlay = block_factory.call("make_outline_material")
	spawn_launcher()
	update_charge_marker()
	ui.call("set_score", score)
	update_elapsed_time()
	var records := get_run_records()
	if records != null:
		records.call("discard_run")
		records.call("begin_run", build_run_start_data())


func vec3_from(value: Variant) -> Vector3:
	if value is Dictionary:
		var source: Dictionary = value
		return Vector3(
			float(source.get("x", 0.0)),
			float(source.get("y", 0.0)),
			float(source.get("z", 0.0))
		)
	return Vector3.ZERO


func begin_replay_ease() -> void:
	replay_scroll_from = replay_scroll_offset
	replay_orbit_from = -pedestal.rotation.y
	replay_zoom_from = float(stack_camera.call("get_orthogonal_size"))
	replay_ease_time = 0.0


func replay_bezier(t: float) -> float:
	var x := clampf(t, 0.0, 1.0)
	var u := 1.0 - x
	return 1.0 - u * u * u


func replay_touch_distance() -> float:
	var points := replay_touch_points.values()
	if points.size() < 2:
		return 0.0
	var first: Vector2 = points[0]
	var second: Vector2 = points[1]
	return first.distance_to(second)


func replay_color(index: int) -> Color:
	if not block_palette.is_empty():
		return block_palette[(index + color_phase) % block_palette.size()]
	return Color("#F5F5F3")


func _apply_replay_skin(restore: bool) -> void:
	var manager := get_node_or_null("/root/SkinManager")
	if manager == null:
		return
	if restore and not replay_run_data.is_empty():
		block_factory.call("apply_skin", manager.call("get_skin", String(replay_run_data.get("skin_id", ""))))
		var restored: Array[Color] = []
		var palette_value: Variant = replay_run_data.get("palette", [])
		if palette_value is Array:
			for value in palette_value:
				if value is Color:
					restored.append(value)
				elif value is String:
					restored.append(Color(value))
		if not restored.is_empty():
			block_palette = restored
		color_phase = int(replay_run_data.get("color_phase", 0)) % maxi(block_palette.size(), 1)
		return
	block_factory.call("apply_skin", manager.call("get_current_skin"))
	refresh_block_palette()


func _clear_replay_blocks() -> void:
	for block in blocks:
		_recycle_block(block)
	blocks.clear()
	all_block_states.clear()
	debris.call("clear")
	impact.call("clear")
	clear_landing_flashes()


func _rebuild_replay_blocks() -> void:
	_clear_replay_blocks()
	var details: Dictionary = {}
	var block_entries: Array = []
	var blocks_value: Variant = replay_run_data.get("blocks", [])
	if blocks_value is Array:
		block_entries = blocks_value
		for entry in block_entries:
			if entry is Dictionary:
				var detail: Dictionary = entry
				details[int(detail.get("index", -1))] = detail
	var final_entries: Array = []
	var final_value: Variant = replay_run_data.get("final_blocks", [])
	if final_value is Array:
		final_entries = final_value
	if final_entries.size() < block_entries.size():
		final_entries = block_entries

	var base_origin := Vector3.ZERO
	var base_value: Variant = replay_run_data.get("tower_base_transform", {})
	if base_value is Dictionary:
		base_origin = vec3_from((base_value as Dictionary).get("origin", {}))
	tower_base.global_position = base_origin
	var base_scale := vec3_from(replay_run_data.get("tower_base_scale", {}))
	if base_scale.x > 0.01 and base_scale.y > 0.01 and base_scale.z > 0.01:
		tower_base.scale = base_scale

	tower_base_body.material_override = tower_material(block_palette[color_phase % maxi(block_palette.size(), 1)], Vector3(2.4, BLOCK_HEIGHT, 2.4))
	tower_base_body.material_overlay = block_factory.call("make_outline_material")
	set_tower_offset(tower_base, tower_base.position)
	pedestal_body.material_overlay = block_factory.call("make_outline_material")

	var fallback_size := vec3_from(replay_run_data.get("top_size", {}))
	if fallback_size.x <= 0.01 or fallback_size.y <= 0.01 or fallback_size.z <= 0.01:
		fallback_size = Vector3(2.4, BLOCK_HEIGHT, 2.4)
	top_center = base_origin
	top_size = fallback_size
	var replay_min_y := base_origin.y - 0.3
	var replay_max_y := base_origin.y + 0.3
	for i in range(final_entries.size()):
		var entry: Variant = final_entries[i]
		if not (entry is Dictionary):
			continue
		var block_data: Dictionary = entry
		var block_index := int(block_data.get("index", i))
		if not details.has(block_index) and details.has(i):
			block_index = i
		var block_size := vec3_from(block_data.get("scale", {}))
		if block_size.x <= 0.01 or block_size.y <= 0.01 or block_size.z <= 0.01:
			block_size = fallback_size
		var block_color := replay_color(block_index)
		var placed := make_box(block_size, block_color)
		placed.rotation = vec3_from(block_data.get("rotation", {}))
		pedestal.add_child(placed)
		placed.global_position = vec3_from(block_data.get("position", {}))
		set_tower_offset(placed, placed.position)
		blocks.append(placed)

		top_center = placed.global_position
		top_size = block_size
		replay_min_y = minf(replay_min_y, placed.global_position.y - block_size.y * 0.5)
		replay_max_y = maxf(replay_max_y, placed.global_position.y + block_size.y * 0.5)

	replay_scroll_min = replay_min_y - top_center.y - 0.8
	replay_scroll_max = replay_max_y - top_center.y + 0.8


func _toggle_replay_skin(enabled: bool) -> void:
	if not replay_mode or replay_run_data.is_empty():
		return
	replay_restore_skin = enabled
	ui.call("set_pause_display", false, true, enabled)
	_apply_replay_skin(enabled)
	_rebuild_replay_blocks()
	var replay_zoom: float = float(stack_camera.call("get_orthogonal_size"))
	stack_camera.call("reset_rig")
	stack_camera.call("set_orthogonal_size", replay_zoom)
	stack_camera.call("tick_follow", 1.0, top_center.y)
	play_sound("ui")


func enter_replay(run: Dictionary) -> void:
	replay_mode = true
	replay_run_data = run.duplicate(true)
	replay_restore_skin = false
	reset_rotation_rig()
	_apply_replay_skin(false)
	restore_launcher_fade()
	flying_block = null
	state = State.GAME_OVER
	settle_phase = SettlePhase.READY
	paused = false
	transition_busy = false
	launcher_block.visible = false
	for platform in launcher_platforms:
		platform.visible = false

	_rebuild_replay_blocks()

	replay_scroll_offset = 0.0
	replay_target_scroll = 0.0
	replay_scroll_from = 0.0
	replay_target_orbit = 0.0
	replay_orbit_from = 0.0
	replay_ease_time = 1.0
	replay_target_zoom = 16.0
	replay_zoom_from = 16.0
	replay_touch_points.clear()
	replay_pinch_distance = 0.0
	replay_pinch_base_zoom = 16.0
	stack_camera.call("set_orthogonal_size", 16.0)
	replay_dragging = false

	score = int(run.get("score", 0))
	elapsed_msec = int(run.get("duration_ms", 0))
	perfect_streak = int(run.get("perfect_streak", 0))
	perfect_prefix = int(run.get("perfect_prefix", 0))
	max_focus_streak = int(run.get("max_focus_streak", 0))
	ui.call("reset", false)
	ui.call("set_score", score)
	ui.call("set_time", elapsed_msec)
	var replay_hint: String = tr("replay.hint")
	if replay_hint.begins_with("SWIPE UP/DOWN") or replay_hint.begins_with("上下滑动升降"):
		replay_hint = "上下滑动升降  ·  左右滑动旋转  ·  双指/滚轮缩放  ·  Esc 返回" if TranslationServer.get_locale().begins_with("zh") else "SWIPE UP/DOWN TO PAN  ·  SWIPE LEFT/RIGHT TO ORBIT  ·  PINCH/WHEEL TO ZOOM  ·  ESC TO GO BACK"
	ui.call("set_hint_text", replay_hint)
	ui.call("set_hint_visible", true)
	ui.call("set_charge_suppressed", true, true)
	ui.call("set_pause_display", false, true, false)
	var retry_button := get_node_or_null("UI/GameOverPanel/RetryButton") as Button
	if retry_button != null:
		retry_button.visible = false
	var menu_button := get_node_or_null("UI/GameOverPanel/MenuButton") as Button
	if menu_button != null:
		menu_button.text = tr("history.back")
	ui.call("set_result_progress", 1.0)
	ui.call("show_result_buttons")
	blur.call("set_amount", blur_idle_amount)
	stack_camera.call("reset_rig")
	stack_camera.call("tick_follow", 1.0, top_center.y)
	ui.call("show_intro_flash", get_transition_flash_color())


func spawn_launcher() -> void:
	set_platform_targets()
	var active_platform: Node3D = launcher_platforms[active_platform_index]
	var axis: Vector2 = active_platform.call("get_axis")
	launcher_offset = randf_range(-LAUNCH_OFFSET_RANGE, LAUNCH_OFFSET_RANGE)
	launcher_block.global_position = Vector3(
		active_platform.global_position.x + axis.x * launcher_offset,
		active_platform.global_position.y + BLOCK_HEIGHT,
		active_platform.global_position.z + axis.y * launcher_offset
	)
	launcher_block.scale = top_size
	launcher_block.rotation = Vector3.ZERO
	if not OS.has_feature("web"):
		var launcher_color := block_palette[(blocks.size() + 1 + color_phase) % block_palette.size()]
		var launcher_mat := launcher_block_body.material_override as ShaderMaterial
		if launcher_mat != null:
			block_factory.call("configure_existing_material", launcher_mat, launcher_color, top_size, "block", Vector3.ZERO)
		else:
			launcher_block_body.material_override = block_material(launcher_color, top_size)
		add_stencil_outline(launcher_block_body)
	ui.call("set_charge_value", 0.0)
	update_charge_marker()


func start_charge(source: String = "pointer") -> void:
	state = State.CHARGING
	charge_source = source
	if not timer_started:
		timer_started = true
		run_start_msec = Time.get_ticks_msec()
		pause_start_msec = 0
		paused_total_msec = 0
		elapsed_msec = 0
		ui.call("set_time", 0)
	charge = 0.012
	charge_direction = 1.0
	ui.call("set_charge_suppressed", false, true)
	ui.call("set_charge_value", charge)
	update_charge_marker()
	play_sound("charge")


func launch_block() -> void:
	if launcher_block == null:
		return
	play_sound("launch")
	state = State.FLYING
	var power: float = clampf(charge, 0.0, 1.0)
	charge = 0.0
	charge_source = ""

	var target_distance: float = get_launch_distance()
	var required_charge: float = get_required_charge(target_distance)
	var perfect_charge_window: float = get_perfect_charge_half_window(target_distance)
	if absf(power - required_charge) <= perfect_charge_window:
		power = required_charge

	flight_start = launcher_block.global_position
	var axis := get_platform_axis(active_platform_index)
	fly_dir = Vector3(-axis.x, 0.0, -axis.y)
	var distance: float = lerp(MIN_JUMP, MAX_JUMP, power)
	flight_distance = distance
	flight_end = flight_start + fly_dir * distance
	flight_end.y = top_center.y + BLOCK_HEIGHT
	flight_start.y = flight_end.y
	flight_height = 0.85 + distance * 0.12
	flight_t = 0.0

	flying_block = launcher_block
	flying_block.global_position = flight_start


func resolve_landing() -> void:
	if flying_block == null:
		return

	var landing := flying_block.global_position
	var dx: float = abs(landing.x - top_center.x)
	var dz: float = abs(landing.z - top_center.z)
	var overlap_x: float = top_size.x - dx
	var overlap_z: float = top_size.z - dz

	if overlap_x <= FAIL_OVERLAP or overlap_z <= FAIL_OVERLAP:
		show_feedback(tr("feedback.miss"), Color(0.42, 0.45, 0.46))
		play_sound("hit", -2.0)
		offer_revive()
		return

	var new_size := top_size
	var new_center := top_center
	var offset_length: float = Vector2(dx, dz).length()
	var support_size: float = minf(top_size.x, top_size.z)
	var offset_ratio: float = offset_length / maxf(support_size, 0.001)
	var perfect_window: float = get_perfect_window(flight_distance)
	var distance_tag: String = tr("feedback.long") if flight_distance >= lerpf(MIN_JUMP, MAX_JUMP, 0.62) else ""
	var gain: int = 0

	if offset_length < perfect_window:
		perfect_streak += 1
		gain = mini(perfect_streak + 1, 10)
		score += gain
		new_center.y = top_center.y + BLOCK_HEIGHT
		show_feedback(tr("feedback.perfect") % [gain, distance_tag], ACCENT_COLOR)
		play_sound("perfect", 0.0, randf_range(0.96, 1.04))
	else:
		perfect_streak = 0
		score += 1
		gain = 1
		new_size = Vector3(overlap_x, BLOCK_HEIGHT, overlap_z)
		var mid_x: float = (top_center.x + landing.x) * 0.5
		var mid_z: float = (top_center.z + landing.z) * 0.5
		new_center = Vector3(mid_x, top_center.y + BLOCK_HEIGHT, mid_z)
		var tier_span: float = maxf(get_tier_window(flight_distance) - perfect_window, 0.04)
		var tier_index: int = 4
		if offset_ratio >= EDGE_RATIO:
			tier_index = 5
		elif offset_length < perfect_window + tier_span * TIER_SLIGHT_STEP:
			tier_index = 0
		elif offset_length < perfect_window + tier_span * TIER_CLOSE_STEP:
			tier_index = 1
		elif offset_length < perfect_window + tier_span * TIER_GOOD_STEP:
			tier_index = 2
		elif offset_length < perfect_window + tier_span * TIER_OFFSET_STEP:
			tier_index = 3
		var tier_keys := ["feedback.slight", "feedback.close", "feedback.good", "feedback.offset", "feedback.wide", "feedback.edge"]
		var tier_colors := [
			Color(0.29, 0.50, 0.48),
			Color(0.30, 0.47, 0.46),
			Color(0.32, 0.44, 0.43),
			Color(0.32, 0.40, 0.40),
			Color(0.34, 0.38, 0.39),
			Color(0.36, 0.36, 0.36)
		]
		show_feedback(tr(tier_keys[tier_index]) + distance_tag, tier_colors[tier_index])
		play_sound("good", 0.0, randf_range(0.96, 1.04))

	var color: Color = block_palette[(blocks.size() + 1 + color_phase) % block_palette.size()]
	var landed_perfect: bool = offset_length < perfect_window
	if landed_perfect:
		perfect_prefix += 1
		if new_size.x * new_size.z <= SMALL_CONTACT_AREA:
			focus_streak += 1
			max_focus_streak = maxi(max_focus_streak, focus_streak)
		else:
			focus_streak = 0
	else:
		perfect_prefix = 0
		focus_streak = 0
	if max_focus_streak >= 30:
		notify_achievement("extreme_focus")
	if all_block_states.size() + 1 >= 240:
		notify_achievement("true_starry_sky")
	if perfect_prefix >= 100 and elapsed_msec <= 300000:
		notify_achievement("infinite")
	var seam_center := Vector3((top_center.x + landing.x) * 0.5, new_center.y - BLOCK_HEIGHT * 0.5, (top_center.z + landing.z) * 0.5)
	var block_area: float = new_size.x * new_size.z
	var block_span: float = sqrt(maxf(block_area, 0.01))
	var seam_footprint := Vector2(new_size.x, new_size.z) * clampf(block_span * 1.9, 1.6, 3.0)
	impact.call("spawn", seam_center, color if landed_perfect else ACCENT_COLOR, landed_perfect, seam_footprint)
	if offset_length >= perfect_window:
		debris.call("spawn", landing, new_center, dx, dz, overlap_x, color, top_size, BLOCK_HEIGHT)
	var placed := make_box(new_size, color)
	pedestal.add_child(placed)
	placed.global_position = new_center
	spawn_landing_flash(placed)
	blocks.append(placed)
	placed.set_meta("block_index", blocks.size() - 1)
	var block_index: int = all_block_states.size()
	var landing_grade: String = "perfect"
	if not landed_perfect:
		if offset_ratio >= EDGE_RATIO:
			landing_grade = "edge"
		elif offset_ratio >= GOOD_RATIO:
			landing_grade = "offset"
		elif offset_ratio >= CLOSE_RATIO:
			landing_grade = "close"
		else:
			landing_grade = "good"
	var records := get_run_records()
	if records != null:
		var pattern_offset_value: Vector2 = block_factory.get("pattern_offset")
		records.call("record_block", {
			"index": block_index,
			"position": vec3_data(new_center),
			"scale": vec3_data(new_size),
			"rotation": vec3_data(placed.rotation),
			"color": color_hex(color),
			"skin_id": current_skin_id(),
			"pattern_offset": vec2_data(pattern_offset_value),
			"landing": {
				"grade": landing_grade,
				"gain": gain,
				"score": score,
				"offset": vec2_data(Vector2(landing.x - top_center.x, landing.z - top_center.z)),
				"offset_ratio": offset_ratio,
				"flight_distance": flight_distance,
				"perfect_window": perfect_window,
				"combo": perfect_streak,
				"overlap": vec2_data(Vector2(overlap_x, overlap_z)),
				"seam_center": vec3_data(seam_center),
				"elapsed_ms": current_elapsed_msec()
			}
		})

	all_block_states.append({
		"index": block_index,
		"position": vec3_data(new_center),
		"scale": vec3_data(new_size),
		"rotation": vec3_data(placed.rotation),
		"color": color_hex(color)
	})

	top_center = new_center
	top_size = new_size

	if blocks.size() > 28:
		var old: Node3D = blocks.pop_front()
		_recycle_block(old)

	flying_block = null
	active_platform_index = pick_launcher_platform_index()

	ui.call("set_score", score)
	spawn_launcher()
	update_charge_marker()
	state = State.IDLE


func can_offer_revive() -> bool:
	if revive_used:
		return false
	var records := get_run_records()
	if records != null and bool(records.call("is_replay_mode")):
		return false
	return get_revive_charges() > 0


func get_revive_charges() -> int:
	var platform := get_node_or_null("/root/OYPlayService")
	if platform == null:
		return 0
	return maxi(int(platform.call("get_revive_charges")), 0)


func offer_revive() -> void:
	state = State.REVIVE_CHOICE
	fall_velocity = 0.0
	fall_drift = Vector3.ZERO
	revive_pending = false
	ui.call("set_hint_visible", false)
	ui.call("set_charge_suppressed", true)
	var records := get_run_records()
	var replay := records != null and bool(records.call("is_replay_mode"))
	ui.call("show_revive_choice", get_revive_charges(), revive_used, replay)


func request_revive() -> void:
	if state != State.REVIVE_CHOICE or revive_pending:
		return
	if not can_offer_revive():
		ui.call("show_feedback", tr("ui.revive_failed") % tr("ui.revive_unavailable"), ACCENT_COLOR)
		return
	var platform := get_node_or_null("/root/OYPlayService")
	if platform == null or not bool(platform.call("consume_revive_charge")):
		ui.call("show_feedback", tr("ui.revive_failed") % tr("ui.revive_empty"), ACCENT_COLOR)
		return
	revive_pending = true
	apply_revive()


func decline_revive() -> void:
	if state != State.REVIVE_CHOICE or revive_pending:
		return
	play_sound("ui")
	resume_fall()


func resume_fall() -> void:
	if state != State.REVIVE_CHOICE:
		return
	revive_pending = false
	ui.call("hide_revive_panel")
	ui.call("set_hint_visible", false)
	state = State.FALLING
	fall_velocity = 0.0
	fall_drift = fly_dir * 1.3


func apply_revive() -> void:
	if state != State.REVIVE_CHOICE:
		return
	revive_used = true
	revive_pending = false
	flying_block = null
	perfect_streak = 0
	perfect_prefix = 0
	focus_streak = 0
	charge = 0.0
	charge_direction = 1.0
	charge_source = ""
	fall_velocity = 0.0
	fall_drift = Vector3.ZERO
	flight_t = 0.0
	ui.call("hide_revive_panel")
	ui.call("set_charge_suppressed", false, true)
	ui.call("set_score", score)
	ui.call("set_hint_text", tr("ui.charge_hint"))
	ui.call("set_hint_visible", true)
	var records := get_run_records()
	if records != null:
		records.call("mark_revived")
	restore_launcher_fade()
	spawn_launcher()
	update_charge_marker()
	state = State.IDLE
	ui.call("show_feedback", tr("ui.revive_granted"), ACCENT_COLOR)


func end_game() -> void:
	if state == State.GAME_OVER:
		return
	state = State.GAME_OVER
	play_sound("fail")
	game_over_at_msec = Time.get_ticks_msec()
	if timer_started:
		elapsed_msec = maxi(0, game_over_at_msec - run_start_msec - paused_total_msec)
	update_elapsed_time()
	var records := get_run_records()
	if records != null:
		records.call("finish_run", build_run_finish_data())
	paused = false
	ui.call("set_pause_display", false, false, false)
	ui.call("set_charge_suppressed", true)
	ui.call("set_hint_text", "")
	ui.call("set_hint_visible", false)
	ui.call("hide_feedback")
	settle_phase = SettlePhase.ZOOM
	settle_time = 0.0
	stack_camera.call("begin_settle")
	for platform in launcher_platforms:
		platform.call("begin_fade")
	begin_launcher_fade()
	ui.call("prepare_result_buttons")


func show_feedback(text: String, color: Color) -> void:
	ui.call("show_feedback", text, color)


func result_buttons_ready() -> bool:
	if transition_busy:
		return false
	if paused:
		return state != State.GAME_OVER
	return state == State.GAME_OVER and settle_phase == SettlePhase.READY


func request_restart() -> void:
	if replay_mode:
		return
	if not result_buttons_ready():
		return
	play_sound("ui")
	play_flash("restart")


func request_main_menu() -> void:
	if not result_buttons_ready():
		return
	play_sound("ui")
	play_flash("menu")


func play_flash(action: String) -> void:
	if transition_busy:
		return
	transition_busy = true
	pending_flash_action = action
	ui.call("play_flash")


func _on_flash_peak() -> void:
	if pending_flash_action == "restart":
		apply_restart_action()
	else:
		go_main_menu()


func apply_restart_action() -> void:
	reset_game()


func finish_flash() -> void:
	ui.call("hide_flash")
	transition_busy = false


func go_main_menu() -> void:
	var manager := get_node_or_null("/root/SkinManager")
	if manager != null:
		manager.call("cover_to_scene", MAIN_MENU_SCENE_PATH)
		return
	get_tree().change_scene_to_file(MAIN_MENU_SCENE_PATH)


func _on_settle_finished() -> void:
	if state != State.GAME_OVER:
		return
	if settle_phase != SettlePhase.ZOOM and settle_phase != SettlePhase.ORBIT:
		return
	settle_phase = SettlePhase.BUTTONS
	settle_time = 0.0
	play_sound("gameover", -3.0)
	ui.call("show_result_buttons")


func _update_settlement(delta: float) -> void:
	if state != State.GAME_OVER or settle_phase != SettlePhase.BUTTONS:
		return
	if transition_busy:
		return
	settle_time += delta
	var t: float = clampf(settle_time / SETTLE_BUTTON_SECONDS, 0.0, 1.0)
	var eased: float = 1.0 - pow(1.0 - t, 3.0)
	ui.call("set_result_progress", eased)
	if t >= 1.0:
		settle_phase = SettlePhase.READY


func set_tower_offset(root: Node3D, offset: Vector3) -> void:
	var body := root.get_node_or_null("Body") as MeshInstance3D
	if body == null:
		return
	var mat := body.material_override as ShaderMaterial
	if mat != null:
		block_factory.call("set_material_tower_offset", mat, offset)


func _warmup_block_materials() -> void:
	var kinds := ["base", "block", "tower_block"]
	var size := Vector3.ONE
	var color: Color = block_palette[0] if block_palette.size() > 0 else SURFACE_COLOR
	for part_name in kinds:
		var preview := block_factory.call("instantiate_part", part_name, color, size, Vector3.ZERO) as Node3D
		if preview == null:
			continue
		var body := preview.get_node_or_null("Body") as MeshInstance3D
		if body != null:
			add_stencil_outline(body)
		add_child(preview)
		preview.global_position = tower_base.global_position
		preview.scale = Vector3(0.0005, 0.0005, 0.0005)
		await get_tree().process_frame
		await get_tree().process_frame
		if is_instance_valid(preview):
			preview.queue_free()


func _warmup_landing_flash() -> void:
	if landing_flash_mesh == null:
		landing_flash_mesh = BoxMesh.new()
		landing_flash_mesh.size = Vector3.ONE
	var mat := make_landing_flash_material()
	mat.albedo_color = Color(1.0, 1.0, 1.0, 0.01)
	var preview := MeshInstance3D.new()
	preview.name = "LandingFlashWarmup"
	preview.mesh = landing_flash_mesh
	preview.material_override = mat
	preview.scale = Vector3(0.0005, 0.0005, 0.0005)
	add_child(preview)
	preview.global_position = tower_base.global_position
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(preview):
		preview.queue_free()


func make_landing_flash_material() -> StandardMaterial3D:
	var flash_mat := StandardMaterial3D.new()
	flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flash_mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	flash_mat.metallic = 0.0
	flash_mat.roughness = 1.0
	return flash_mat


func make_landing_flash_mesh(body: MeshInstance3D) -> MeshInstance3D:
	var flash_mesh: MeshInstance3D = null
	if landing_flash_pool.size() > 0:
		flash_mesh = landing_flash_pool.pop_back()
	if flash_mesh == null:
		flash_mesh = MeshInstance3D.new()
		flash_mesh.name = "LandingFlashMesh"
		if landing_flash_mesh == null:
			landing_flash_mesh = BoxMesh.new()
			landing_flash_mesh.size = Vector3.ONE
		flash_mesh.mesh = landing_flash_mesh
		flash_mesh.material_override = make_landing_flash_material()
	else:
		var mat := flash_mesh.material_override as StandardMaterial3D
		if mat != null:
			mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	flash_mesh.visible = true
	flash_mesh.scale = Vector3.ONE * 1.025
	body.add_child(flash_mesh)
	return flash_mesh


func _recycle_landing_flash(overlay: MeshInstance3D) -> void:
	if overlay == null or not is_instance_valid(overlay):
		return
	var parent := overlay.get_parent()
	if parent != null:
		parent.remove_child(overlay)
	overlay.visible = false
	if landing_flash_pool.size() < 16:
		var mat := overlay.material_override as StandardMaterial3D
		if mat != null:
			mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
		landing_flash_pool.append(overlay)
	else:
		overlay.queue_free()


func spawn_landing_flash(placed: Node3D) -> void:
	if not OS.has_feature("web"):
		set_tower_offset(placed, placed.position)
	var body := placed.get_node_or_null("Body") as MeshInstance3D
	if body == null:
		return
	var overlay := make_landing_flash_mesh(body)
	landing_flashes.append({
		"elapsed": 0.0,
		"overlay": overlay,
		"material": overlay.material_override,
	})


func update_landing_flashes(delta: float) -> void:
	for i in range(landing_flashes.size() - 1, -1, -1):
		var entry: Dictionary = landing_flashes[i]
		var elapsed: float = float(entry.get("elapsed", 0.0)) + delta
		var fade: float = clampf(elapsed / LANDING_FLASH_SECONDS, 0.0, 1.0)
		var mat := entry.get("material") as StandardMaterial3D
		if mat != null:
			mat.albedo_color.a = 1.0 - fade
		if elapsed < LANDING_FLASH_SECONDS:
			entry["elapsed"] = elapsed
			continue
		var overlay := entry.get("overlay") as MeshInstance3D
		_recycle_landing_flash(overlay)
		landing_flashes.remove_at(i)


func clear_landing_flashes() -> void:
	for entry in landing_flashes:
		var overlay := entry.get("overlay") as MeshInstance3D
		_recycle_landing_flash(overlay)
	landing_flashes.clear()


func add_launcher_fade_mesh(mesh: MeshInstance3D) -> void:
	if mesh == null or mesh.material_override == null:
		return
	var original: Material = mesh.material_override
	var copy: Material = original.duplicate()
	if copy is StandardMaterial3D:
		var std := copy as StandardMaterial3D
		std.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if std.next_pass != null:
			std.next_pass = std.next_pass.duplicate()
	launcher_fade_meshes.append(mesh)
	launcher_fade_originals.append(original)
	launcher_fade_copies.append(copy)
	launcher_fade_visibles.append(mesh.visible)
	mesh.material_override = copy


func begin_launcher_fade() -> void:
	restore_launcher_fade()
	launcher_fade_time = 0.0
	launcher_fade_active = true
	add_launcher_fade_mesh(launcher_block_body)


func set_material_alpha(mat: Material, alpha: float, depth: int = 0) -> void:
	if depth > 4:
		return
	if mat is StandardMaterial3D:
		var std := mat as StandardMaterial3D
		var c := std.albedo_color
		c.a = alpha
		std.albedo_color = c
		if std.next_pass != null:
			set_material_alpha(std.next_pass, alpha, depth + 1)
	elif mat is ShaderMaterial:
		var shader := mat as ShaderMaterial
		if shader.shader == null:
			return
		var alpha_value: Variant = shader.get_shader_parameter("skin_alpha")
		if alpha_value != null and alpha_value is float:
			shader.set_shader_parameter("skin_alpha", alpha)


func update_launcher_fade(delta: float) -> void:
	if not launcher_fade_active:
		return
	launcher_fade_time += delta
	var alpha: float = 1.0 - clampf(launcher_fade_time / GAME_OVER_FADE_SECONDS, 0.0, 1.0)
	for mat in launcher_fade_copies:
		set_material_alpha(mat, alpha)
	if launcher_fade_time >= GAME_OVER_FADE_SECONDS:
		for mesh in launcher_fade_meshes:
			if is_instance_valid(mesh):
				mesh.visible = false
		launcher_fade_active = false


func restore_launcher_fade() -> void:
	for i in range(launcher_fade_meshes.size()):
		var mesh := launcher_fade_meshes[i]
		if is_instance_valid(mesh):
			mesh.material_override = launcher_fade_originals[i]
			mesh.visible = launcher_fade_visibles[i]
	launcher_fade_meshes.clear()
	launcher_fade_originals.clear()
	launcher_fade_copies.clear()
	launcher_fade_visibles.clear()
	launcher_fade_time = 0.0
	launcher_fade_active = false


func is_space_press(event: InputEvent) -> bool:
	return event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE


func is_space_release(event: InputEvent) -> bool:
	return event is InputEventKey and not event.pressed and not event.echo and event.keycode == KEY_SPACE


func is_pointer_press(event: InputEvent) -> bool:
	if event is InputEventMouseButton:
		return event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if event is InputEventScreenTouch:
		return event.pressed
	return false


func is_pointer_release(event: InputEvent) -> bool:
	if event is InputEventMouseButton:
		return not event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if event is InputEventScreenTouch:
		return not event.pressed
	return false


func is_press(event: InputEvent) -> bool:
	return is_space_press(event) or is_pointer_press(event)


func is_release(event: InputEvent) -> bool:
	return is_space_release(event) or is_pointer_release(event)


func is_pointer_over_pause_button(event: InputEvent) -> bool:
	var point := Vector2.ZERO
	if event is InputEventMouseButton:
		point = (event as InputEventMouseButton).position
	elif event is InputEventScreenTouch:
		point = (event as InputEventScreenTouch).position
	else:
		return false
	return pause_button != null and pause_button.visible and pause_button.get_global_rect().has_point(point)


func _input(event: InputEvent) -> void:
	if paused or replay_mode or state == State.REVIVE_CHOICE:
		return
	if bool(ui.call("is_tutorial_visible")):
		return
	var space_press: bool = is_space_press(event)
	var space_release: bool = is_space_release(event)
	if event is InputEventKey and not space_press and not space_release:
		var focus_owner := get_viewport().gui_get_focus_owner()
		if focus_owner is Button and focus_owner.visible:
			return
	if is_pointer_over_pause_button(event):
		return
	if state == State.IDLE and space_press:
		var space_focus_owner := get_viewport().gui_get_focus_owner()
		if space_focus_owner is Control:
			(space_focus_owner as Control).release_focus()
		start_charge("keyboard")
		get_viewport().set_input_as_handled()
		return
	if state == State.IDLE and is_pointer_press(event):
		start_charge("pointer")
		get_viewport().set_input_as_handled()
		return
	if state == State.CHARGING and charge_source == "keyboard" and space_release:
		launch_block()
		get_viewport().set_input_as_handled()
		return
	if state == State.CHARGING and charge_source == "pointer" and is_pointer_release(event):
		launch_block()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if paused:
		return
	if state == State.REVIVE_CHOICE:
		return
	if replay_mode:
		if event is InputEventKey and not event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			request_main_menu()
			return
		if event is InputEventMouseButton:
			var mouse_event: InputEventMouseButton = event
			if mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP:
				begin_replay_ease()
				replay_target_zoom = clampf(replay_target_zoom - REPLAY_WHEEL_ZOOM_STEP, REPLAY_ZOOM_MIN, REPLAY_ZOOM_MAX)
				return
			if mouse_event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				begin_replay_ease()
				replay_target_zoom = clampf(replay_target_zoom + REPLAY_WHEEL_ZOOM_STEP, REPLAY_ZOOM_MIN, REPLAY_ZOOM_MAX)
				return
			if mouse_event.button_index == MOUSE_BUTTON_LEFT:
				replay_dragging = mouse_event.pressed
				replay_drag_start = mouse_event.position
				replay_drag_scroll = replay_target_scroll
				replay_drag_orbit = replay_target_orbit
				return
		if event is InputEventMouseMotion and replay_dragging:
			var mouse_motion: InputEventMouseMotion = event
			begin_replay_ease()
			replay_target_scroll = clampf(replay_target_scroll + mouse_motion.relative.y * 0.035, replay_scroll_min, replay_scroll_max)
			replay_target_orbit -= mouse_motion.relative.x * 0.008
			return
		if event is InputEventScreenTouch:
			var touch: InputEventScreenTouch = event
			if touch.pressed:
				replay_touch_points[touch.index] = touch.position
			else:
				replay_touch_points.erase(touch.index)
			if replay_touch_points.size() >= 2:
				replay_pinch_distance = replay_touch_distance()
				replay_pinch_base_zoom = float(stack_camera.call("get_orthogonal_size"))
				replay_target_zoom = replay_pinch_base_zoom
				begin_replay_ease()
				replay_dragging = false
			else:
				replay_pinch_distance = 0.0
				replay_dragging = replay_touch_points.size() == 1 and touch.pressed
				if replay_dragging:
					replay_drag_start = touch.position
					replay_drag_scroll = replay_target_scroll
					replay_drag_orbit = replay_target_orbit
			return
		if event is InputEventScreenDrag:
			var swipe: InputEventScreenDrag = event
			replay_touch_points[swipe.index] = swipe.position
			if replay_touch_points.size() >= 2 and replay_pinch_distance > 0.0:
				var current_distance: float = replay_touch_distance()
				if current_distance > 0.0:
					begin_replay_ease()
					replay_target_zoom = clampf(replay_pinch_base_zoom * replay_pinch_distance / current_distance, REPLAY_ZOOM_MIN, REPLAY_ZOOM_MAX)
				return
			begin_replay_ease()
			replay_target_scroll = clampf(replay_target_scroll + swipe.relative.y * 0.035, replay_scroll_min, replay_scroll_max)
			replay_target_orbit -= swipe.relative.x * 0.008
			return
		return
	if bool(ui.call("is_tutorial_visible")):
		return
	if state == State.GAME_OVER:
		if event is InputEventKey and not event.pressed and not event.echo and event.keycode == KEY_R:
			request_restart()
		return


func get_blur_target() -> float:
	if replay_mode:
		return blur_idle_amount
	if paused:
		return blur_pause_amount
	if transition_busy:
		return blur_transition_amount
	match state:
		State.IDLE:
			return blur_idle_amount
		State.CHARGING:
			return blur_charging_amount
		State.FLYING:
			return blur_flying_amount
		State.REVIVE_CHOICE:
			return blur_falling_amount
		State.FALLING:
			return blur_falling_amount
		State.GAME_OVER:
			return blur_game_over_amount
	return blur_idle_amount


func _process(delta: float) -> void:
	update_landing_flashes(delta)
	var blur_target: float = get_blur_target()
	var blur_current: float = blur.call("get_amount")
	var blur_speed: float = blur_in_speed if blur_target > blur_current else blur_out_speed
	blur.call("set_target", blur_target)
	blur.call("tick", delta, blur_speed)
	if paused:
		return

	if state == State.REVIVE_CHOICE:
		ui.call("tick_time_blink", delta, true)
		ui.call("tick_feedback", delta)
		return

	update_elapsed_time()
	ui.call("tick_time_blink", delta, not timer_started or state == State.GAME_OVER)
	update_platforms(delta)
	update_launcher_follow()
	if replay_mode and replay_ease_time < 1.0:
		replay_ease_time = clampf(replay_ease_time + delta / REPLAY_EASE_SECONDS, 0.0, 1.0)
		var eased: float = replay_bezier(replay_ease_time)
		replay_scroll_offset = lerpf(replay_scroll_from, replay_target_scroll, eased)
		pedestal.rotation.y = -lerpf(replay_orbit_from, replay_target_orbit, eased)
		var zoom: float = lerpf(replay_zoom_from, replay_target_zoom, eased)
		stack_camera.call("set_orthogonal_size", clampf(zoom, REPLAY_ZOOM_MIN, REPLAY_ZOOM_MAX))
	if state == State.GAME_OVER and not replay_mode and bool(stack_camera.call("has_finished_zoom")):
		pedestal.rotation.y -= settle_orbit_speed * delta
	update_sky_stars()
	stack_camera.call("tick_follow", delta, top_center.y + replay_scroll_offset)
	stack_camera.call("tick_settle", delta)
	match state:
		State.IDLE:
			if not replay_mode:
				update_charge_marker()
		State.CHARGING:
			var speed_factor: float = get_charge_speed_factor()
			charge += charge_direction * delta * speed_factor / CHARGE_SECONDS
			if charge >= 1.0:
				charge = 1.0
				charge_direction = -1.0
			elif charge <= 0.0:
				charge = 0.0
				charge_direction = 1.0
			ui.call("set_charge_value", charge)
			update_charge_marker()
		State.FLYING:
			flight_t += delta / FLIGHT_SECONDS
			var t: float = clampf(flight_t, 0.0, 1.0)
			var flat: Vector3 = flight_start.lerp(flight_end, t)
			var y: float = flight_start.y + sin(PI * t) * flight_height
			if flying_block != null:
				flying_block.global_position = Vector3(flat.x, y, flat.z)
			if flight_t >= 1.0:
				if flying_block != null:
					flying_block.global_position = flight_end
				resolve_landing()
		State.FALLING:
			if flying_block != null:
				fall_velocity += 15.0 * delta
				flying_block.global_position.y -= fall_velocity * delta
				flying_block.global_position.x += fall_drift.x * delta
				flying_block.global_position.z += fall_drift.z * delta
				if flying_block.global_position.y < top_center.y - 5.0:
					end_game()

	_update_settlement(delta)
	update_launcher_fade(delta)
	if not replay_mode:
		debris.call("tick", delta)
		impact.call("tick", delta)
	ui.call("tick_feedback", delta)
	_update_visual(delta)


func _update_visual(delta: float) -> void:
	match state:
		State.CHARGING:
			var squash: float = charge * 0.28
			var factor := Vector3(1.0 + squash * 0.7, 1.0 - squash, 1.0 + squash * 0.7)
			launcher_block.scale = top_size * factor
		State.FLYING:
			if flying_block != null:
				var flight_target := top_size * Vector3(0.94, 1.12, 0.94)
				flying_block.scale = flying_block.scale.lerp(flight_target, 1.0 - exp(-14.0 * delta))
		State.FALLING:
			if flying_block != null:
				var fall_target := top_size * Vector3(0.94, 1.12, 0.94)
				flying_block.scale = flying_block.scale.lerp(fall_target, 1.0 - exp(-14.0 * delta))
