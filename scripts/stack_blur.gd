# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 跳跃堆塔项目作者
# 本程序为自由软件：可依据 AGPL-3.0 再分发与修改；详见 LICENSE。
# 代码由 opencode/big-pickle 生成；项目实际开始开发时间：2026-11-27 00:46（本地时间）。
# 版权所有 © 2026 跳跃堆塔项目作者。保留所有权利。
# 项目实际开始开发时间：2026-11-27 00:46（本地时间）。
# 未经书面许可禁止商用、再分发、改编或提取素材；详见 LICENSE 与 assets/ASSET_LICENSE.md。
class_name StackBlur
extends ColorRect

@export_range(0.0, 16.0, 0.1) var max_amount: float = 8.0

@onready var shader_material: ShaderMaterial = material as ShaderMaterial

var amount: float = 0.0
var target: float = 0.0


func set_max_amount(value: float) -> void:
	max_amount = maxf(value, 0.0)
	set_amount(amount)


func get_amount() -> float:
	return amount


func set_amount(value: float) -> void:
	amount = clampf(value, 0.0, max_amount)
	visible = amount > 0.01
	if shader_material != null:
		shader_material.set_shader_parameter("amount", amount)


func set_target(value: float) -> void:
	target = clampf(value, 0.0, max_amount)


func tick(delta: float, speed: float) -> void:
	var alpha: float = 1.0 - exp(-speed * delta)
	set_amount(lerpf(amount, target, alpha))
