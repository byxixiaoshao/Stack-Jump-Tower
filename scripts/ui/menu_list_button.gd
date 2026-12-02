extends Button

var title_label: Label
var badge_label: Label
var subtitle_label: Label


func configure(title: String, subtitle: String = "", badge: String = "", compact: bool = true) -> void:
	text = ""
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	custom_minimum_size.y = 64.0 if compact else 52.0
	title_label = get_node_or_null("Content/Title") as Label
	badge_label = get_node_or_null("Content/Badge") as Label
	subtitle_label = get_node_or_null("Content/Subtitle") as Label
	if title_label != null:
		title_label.text = title
	if subtitle_label != null:
		subtitle_label.text = subtitle
		subtitle_label.visible = not subtitle.is_empty()
	if badge_label != null:
		badge_label.text = badge
		badge_label.visible = not badge.is_empty()


func apply_palette(normal: Color, pressed: Color, hover: Color, border: Color, text_color: Color, caption_color: Color, accent: Color) -> void:
	add_theme_stylebox_override("normal", _make_style(normal, border))
	add_theme_stylebox_override("pressed", _make_style(pressed, border))
	add_theme_stylebox_override("hover", _make_style(hover, border))
	add_theme_stylebox_override("disabled", _make_style(normal.darkened(0.14), border))
	add_theme_color_override("font_color", text_color)
	add_theme_color_override("font_disabled_color", caption_color)
	if title_label != null:
		title_label.add_theme_color_override("font_color", text_color)
	if subtitle_label != null:
		subtitle_label.add_theme_color_override("font_color", caption_color)
	if badge_label != null:
		badge_label.add_theme_color_override("font_color", accent)


func _make_style(bg: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(18)
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	return style
