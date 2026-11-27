# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 跳跃堆塔项目作者
# 本程序为自由软件：可依据 AGPL-3.0 再分发与修改；详见 LICENSE。
# 代码由 opencode/big-pickle 生成；项目实际开始开发时间：2026-11-27 00:46（本地时间）。
# 版权所有 © 2026 跳跃堆塔项目作者。保留所有权利。
# 项目实际开始开发时间：2026-11-27 00:46（本地时间）。
# 未经书面许可禁止商用、再分发、改编或提取素材；详见 LICENSE 与 assets/ASSET_LICENSE.md。
class_name StackCamera
extends Node3D

signal settle_finished

const FOLLOW_SECONDS: float = 0.62

@export_group("Settle Camera")
@export_range(0.0, 3.0, 0.05) var settle_zoom_seconds: float = 0.75
@export_range(0.0, 3.0, 0.05) var settle_orbit_delay_seconds: float = 1.05
@export_range(8.0, 40.0, 0.5) var settle_target_size: float = 22.0

@onready var camera: Camera3D = $Camera3D

var base_y: float = 0.0
var base_size: float = 16.0
var settle_time: float = 0.0
var settling: bool = false
var zoom_finished: bool = false
var settle_signal_sent: bool = false
var camera_base_position: Vector3 = Vector3.ZERO
var follow_from_y: float = 0.0
var follow_goal_y: float = 0.0
var follow_elapsed: float = 0.0
var following: bool = false


func _ready() -> void:
	base_y = position.y
	base_size = camera.size
	camera_base_position = camera.position
	follow_from_y = position.y
	follow_goal_y = position.y


func reset_rig() -> void:
	settling = false
	zoom_finished = false
	settle_time = 0.0
	settle_signal_sent = false
	position.y = base_y
	camera.size = base_size
	camera.position = camera_base_position
	follow_from_y = base_y
	follow_goal_y = base_y
	follow_elapsed = 0.0
	following = false


func begin_settle() -> void:
	if settling:
		return
	settling = true
	zoom_finished = false
	settle_time = 0.0
	settle_signal_sent = false


func tick_follow(delta: float, top_y: float) -> void:
	var desired_y: float = top_y + base_y
	if absf(desired_y - follow_goal_y) > 0.0001:
		follow_from_y = position.y
		follow_goal_y = desired_y
		follow_elapsed = 0.0
		following = true
	if following:
		follow_elapsed += delta
		var t: float = clampf(follow_elapsed / FOLLOW_SECONDS, 0.0, 1.0)
		position.y = lerpf(follow_from_y, follow_goal_y, smooth_curve(t))
		if t >= 1.0:
			following = false


func smooth_curve(t: float) -> float:
	var u: float = 1.0 - t
	return 1.0 - u * u * u * u * u


func tick_settle(delta: float) -> void:
	if not settling:
		return
	settle_time += delta
	if not zoom_finished:
		var t: float = clampf(settle_time / maxf(settle_zoom_seconds, 0.001), 0.0, 1.0)
		var eased: float = 1.0 - pow(1.0 - t, 3.0)
		camera.size = lerpf(base_size, settle_target_size, eased)
		if t >= 1.0:
			zoom_finished = true
			settle_time = 0.0
		return
	if not settle_signal_sent and settle_time >= settle_orbit_delay_seconds:
		settle_signal_sent = true
		settle_finished.emit()


func has_finished_zoom() -> bool:
	return zoom_finished
