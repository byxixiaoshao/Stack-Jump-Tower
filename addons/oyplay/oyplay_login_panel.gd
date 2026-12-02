extends CanvasLayer

## OY-Play SDK 自带登录面板（协议「3.1」）：模态显示配对码与「打开浏览器并授权」按钮，
## 等待玩家在浏览器完成授权。由 OYPlay.login_interactive() 创建并在结束后释放；
## 整个面板用代码构建，不需要场景文件，样式跟随项目主题。
##
## 游戏想用自己的界面时不需要本面板：用 OYPlay.login_begin_browser() / login_wait() / login_cancel()。

## 玩家在「重试 / 取消」之间做了选择。
signal choice_made

const OVERLAY_COLOR := Color(0.035, 0.045, 0.08, 0.72)
const PANEL_SIZE := Vector2(620, 420)
const PANEL_BG := Color(0.085, 0.105, 0.17, 0.98)
const CARD_BG := Color(0.045, 0.06, 0.11, 0.96)
const ACCENT := Color(0.36, 0.82, 1.0)
const ACCENT_HOVER := Color(0.52, 0.9, 1.0)
const ACCENT_PRESS := Color(0.2, 0.66, 0.9)
const TEXT_COLOR := Color(0.94, 0.965, 1.0)
const MUTED_COLOR := Color(0.65, 0.71, 0.83)
const WARNING_COLOR := Color(1.0, 0.62, 0.42)
const SUCCESS_COLOR := Color(0.48, 1.0, 0.7)

var _sdk: Node
var _hint: Label
var _code_label: Label
var _code: Label
var _code_card: PanelContainer
var _status: Label
var _status_dot: ColorRect
var _manual: Label
var _primary: Button
var _prompt := {}
var _prompt_active := false
var _choice := false


func _init(sdk: Node) -> void:
	_sdk = sdk
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()


func run() -> Dictionary:
	visible = true
	while true:
		_show_progress()
		var begun: Dictionary = await _sdk.login_begin_browser()
		if not begun["ok"]:
			var message := _text("login.startFailed").replace("{message}", str(begun["message"]))
			if not await _ask(message):
				return _finish(_sdk.login_failure("network_error", str(begun["message"])))
			continue
		var prompt: Dictionary = begun["data"]
		_show_prompt(prompt)
		var result: Dictionary = await _sdk.login_wait(prompt)
		if result["ok"] or result["data"]["cancelled"]:
			return _finish(result)
		var failure := _text("login.failed").replace("{message}", str(result["message"]))
		if not await _ask(failure):
			return _finish(result)
	return _finish(_sdk.login_failure("cancelled"))


func _process(_delta: float) -> void:
	if not visible or not _prompt_active or _prompt.is_empty():
		return
	var remaining := maxi(0, int(_prompt.get("expires_at", 0)) - int(Time.get_unix_time_from_system()))
	_status.text = "%s (%02d:%02d)" % [_text("login.waiting"), int(remaining / 60.0), remaining % 60]
	_status_dot.color = SUCCESS_COLOR
	_status_dot.color.a = 0.65 + 0.35 * absf(sin(Time.get_ticks_msec() * 0.004))


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_on_cancel_pressed()
		get_viewport().set_input_as_handled()


func _on_primary_pressed() -> void:
	if _prompt_active:
		_sdk.login_open_browser(_prompt)
		return
	_resolve(true)


func _on_cancel_pressed() -> void:
	if _prompt_active:
		_sdk.login_cancel(_prompt)
		return
	_resolve(false)


func _ask(message: String) -> bool:
	_show_message(message)
	_choice = false
	await choice_made
	return _choice


func _resolve(retry: bool) -> void:
	_choice = retry
	choice_made.emit()


func _finish(result: Dictionary) -> Dictionary:
	visible = false
	return result


func _text(key: String) -> String:
	return _sdk.login_text(key)


func _show_progress() -> void:
	_prompt_active = false
	_prompt = {}
	_hint.text = _text("login.hint")
	_code_card.visible = false
	_code_label.visible = false
	_code.visible = false
	_manual.visible = false
	_status.visible = true
	_status.text = "…"
	_status_dot.color = ACCENT
	_status_dot.color.a = 1.0
	_set_primary(_text("login.openBrowser"), false)


func _show_prompt(prompt: Dictionary) -> void:
	_prompt = prompt
	_prompt_active = true
	_hint.text = _text("login.hint")
	var spaced_code := ""
	var chars := str(prompt.get("user_code", "")).split("")
	for i in chars.size():
		if i > 0:
			spaced_code += " "
		spaced_code += str(chars[i])
	_code_card.visible = true
	_code_label.visible = true
	_code.visible = true
	_code.text = spaced_code
	_manual.visible = true
	_manual.text = _text("login.manualHint").replace("{site}", str(prompt.get("manual_url", "")))
	_status.visible = true
	_status_dot.color = SUCCESS_COLOR
	_status_dot.color.a = 1.0
	_set_primary(_text("login.openBrowser"), true)


func _show_message(message: String) -> void:
	_prompt_active = false
	_prompt = {}
	_hint.text = message
	_code_card.visible = false
	_code_label.visible = false
	_code.visible = false
	_manual.visible = false
	_status.visible = false
	_status_dot.color = WARNING_COLOR
	_status_dot.color.a = 1.0
	_set_primary(_text("login.retry"), true)


func _set_primary(label: String, enabled: bool) -> void:
	_primary.text = label
	_primary.disabled = not enabled


func _build() -> void:
	var overlay := ColorRect.new()
	overlay.name = "Overlay"
	overlay.color = OVERLAY_COLOR
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)

	var center := CenterContainer.new()
	center.name = "Center"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.name = "LoginPanel"
	panel.custom_minimum_size = PANEL_SIZE
	panel.add_theme_stylebox_override("panel", _panel_style())
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.name = "ContentMargin"
	margin.add_theme_constant_override("margin_left", 34)
	margin.add_theme_constant_override("margin_top", 0)
	margin.add_theme_constant_override("margin_right", 34)
	margin.add_theme_constant_override("margin_bottom", 30)
	panel.add_child(margin)

	var column := VBoxContainer.new()
	column.name = "Content"
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)

	var accent := ColorRect.new()
	accent.name = "AccentLine"
	accent.custom_minimum_size = Vector2(0, 5)
	accent.color = ACCENT
	column.add_child(accent)

	var header_margin := MarginContainer.new()
	header_margin.add_theme_constant_override("margin_top", 22)
	header_margin.add_theme_constant_override("margin_bottom", 4)
	column.add_child(header_margin)
	var title := _label(header_margin, "login.title", 26, HORIZONTAL_ALIGNMENT_LEFT, false)
	title.add_theme_color_override("font_color", ACCENT)

	_hint = _label(column, "login.hint", 15, HORIZONTAL_ALIGNMENT_LEFT, true)
	_hint.custom_minimum_size = Vector2(0, 46)
	_hint.add_theme_color_override("font_color", MUTED_COLOR)

	_code_card = PanelContainer.new()
	_code_card.name = "CodeCard"
	_code_card.add_theme_stylebox_override("panel", _card_style())
	column.add_child(_code_card)
	var code_margin := MarginContainer.new()
	code_margin.add_theme_constant_override("margin_left", 20)
	code_margin.add_theme_constant_override("margin_top", 16)
	code_margin.add_theme_constant_override("margin_right", 20)
	code_margin.add_theme_constant_override("margin_bottom", 16)
	_code_card.add_child(code_margin)
	var code_column := VBoxContainer.new()
	code_column.add_theme_constant_override("separation", 2)
	code_margin.add_child(code_column)
	_code_label = _label(code_column, "login.codeLabel", 13, HORIZONTAL_ALIGNMENT_CENTER, false)
	_code_label.add_theme_color_override("font_color", MUTED_COLOR)
	_code = _label(code_column, "", 38, HORIZONTAL_ALIGNMENT_CENTER, false)
	_code.add_theme_color_override("font_color", ACCENT)

	var status_row := HBoxContainer.new()
	status_row.name = "StatusRow"
	status_row.alignment = BoxContainer.ALIGNMENT_CENTER
	status_row.add_theme_constant_override("separation", 10)
	column.add_child(status_row)
	_status_dot = ColorRect.new()
	_status_dot.name = "StatusDot"
	_status_dot.custom_minimum_size = Vector2(9, 9)
	_status_dot.color = ACCENT
	status_row.add_child(_status_dot)
	_status = _label(status_row, "login.waiting", 14, HORIZONTAL_ALIGNMENT_LEFT, false)
	_status.add_theme_color_override("font_color", TEXT_COLOR)

	_manual = _label(column, "login.manualHint", 12, HORIZONTAL_ALIGNMENT_CENTER, true)
	_manual.custom_minimum_size = Vector2(0, 44)
	_manual.add_theme_color_override("font_color", MUTED_COLOR)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(spacer)

	var row := HBoxContainer.new()
	row.name = "Actions"
	row.add_theme_constant_override("separation", 14)
	column.add_child(row)

	var cancel := _button(_text("login.cancel"), Vector2(170, 46), false)
	cancel.name = "CancelButton"
	cancel.pressed.connect(_on_cancel_pressed)
	row.add_child(cancel)

	var row_spacer := Control.new()
	row_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(row_spacer)

	_primary = _button(_text("login.openBrowser"), Vector2(300, 46), true)
	_primary.name = "PrimaryButton"
	_primary.pressed.connect(_on_primary_pressed)
	row.add_child(_primary)


func _label(parent: Node, key: String, font_size: int, alignment: HorizontalAlignment, wrap: bool) -> Label:
	var label := Label.new()
	label.text = _text(key)
	label.horizontal_alignment = alignment
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", TEXT_COLOR)
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(label)
	return label


func _button(text: String, min_size: Vector2, primary: bool) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = min_size
	button.add_theme_font_size_override("font_size", 16)
	var normal := _button_style(primary, false, false)
	var hover := _button_style(primary, true, false)
	var pressed := _button_style(primary, false, true)
	var disabled := _button_style(false, false, false)
	disabled.bg_color = Color(0.16, 0.18, 0.24, 0.9)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_color_override("font_color", Color.WHITE if primary else TEXT_COLOR)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_disabled_color", MUTED_COLOR)
	return button


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_BG
	style.set_corner_radius_all(18)
	style.set_border_width_all(1)
	style.border_color = Color(0.28, 0.4, 0.6, 0.9)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	style.shadow_size = 26
	style.shadow_offset = Vector2(0, 12)
	style.content_margin_left = 0
	style.content_margin_right = 0
	style.content_margin_top = 0
	style.content_margin_bottom = 0
	return style


func _card_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = CARD_BG
	style.set_corner_radius_all(14)
	style.set_border_width_all(1)
	style.border_color = Color(0.25, 0.5, 0.7, 0.65)
	return style


func _button_style(primary: bool, hover: bool, pressed: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(10)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	if primary:
		style.bg_color = ACCENT_PRESS if pressed else ACCENT_HOVER if hover else ACCENT
	else:
		style.bg_color = Color(0.16, 0.2, 0.28, 0.95) if not hover else Color(0.22, 0.28, 0.38, 0.98)
		if pressed:
			style.bg_color = Color(0.12, 0.16, 0.22, 1.0)
		style.set_border_width_all(1)
		style.border_color = Color(0.4, 0.5, 0.64, 0.8)
	return style
