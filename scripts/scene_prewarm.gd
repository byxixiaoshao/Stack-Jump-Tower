extends Node

const GAME_SCENE_PATH := "res://scenes/stack_jump.tscn"

var _instance: Node = null
var _warming := false
var _hidden_state: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("_warm_game")


func warm_game() -> void:
	if _warming or _instance != null:
		return
	_warming = true
	call_deferred("_warm_game")


func _warm_game() -> void:
	if _instance != null or not _warming:
		return
	var packed: PackedScene = await _get_packed(GAME_SCENE_PATH)
	if packed == null:
		_warming = false
		return
	_instance = packed.instantiate()
	if _instance == null:
		_warming = false
		return
	_instance.visible = false
	get_tree().root.add_child(_instance)
	_instance.visible = true
	_freeze_instance(_instance)
	_warming = false


func _get_packed(scene_path: String) -> PackedScene:
	return load(scene_path) as PackedScene


func take_game_instance(scene_path: String) -> Node:
	if scene_path != GAME_SCENE_PATH or _instance == null:
		return null
	var result := _instance
	_instance = null
	var records := get_node_or_null("/root/RunRecords")
	if records != null and bool(records.call("is_replay_mode")):
		records.call("stop_replay")
	result.call("reset_game")
	result.call("dismiss_tutorial")
	_reveal_instance(result)
	return result


func _freeze_instance(root: Node) -> void:
	_hidden_state.clear()
	_hidden_state[root.get_instance_id()] = {"process_mode": root.process_mode, "visible": root.visible}
	root.visible = false
	for layer in root.find_children("*", "CanvasLayer", true, false):
		_hidden_state[layer.get_instance_id()] = {"visible": layer.visible, "layer": layer.layer}
		layer.visible = false
		layer.layer = -1000
	for visual in root.find_children("*", "VisualInstance3D", true, false):
		_hidden_state[visual.get_instance_id()] = {"visible": visual.visible}
		visual.visible = false
	for camera in root.find_children("*", "Camera3D", true, false):
		_hidden_state[camera.get_instance_id()] = {"current": camera.current}
		camera.current = false
	root.process_mode = Node.PROCESS_MODE_DISABLED


func _reveal_instance(root: Node) -> void:
	var root_state: Dictionary = _hidden_state.get(root.get_instance_id(), {})
	root.process_mode = int(root_state.get("process_mode", Node.PROCESS_MODE_INHERIT))
	if root_state.has("visible"):
		root.visible = bool(root_state.get("visible"))
	var nodes: Array[Node] = []
	for layer in root.find_children("*", "CanvasLayer", true, false):
		nodes.append(layer)
	for visual in root.find_children("*", "VisualInstance3D", true, false):
		nodes.append(visual)
	for camera in root.find_children("*", "Camera3D", true, false):
		nodes.append(camera)
	for node in nodes:
		var state: Dictionary = _hidden_state.get(node.get_instance_id(), {})
		if state.has("visible"):
			node.set("visible", state.get("visible"))
		if state.has("layer"):
			node.set("layer", state.get("layer"))
		if state.has("current"):
			node.set("current", state.get("current"))
	_hidden_state.clear()
