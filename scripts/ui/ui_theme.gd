extends RefCounted
class_name RacingUITheme

const BG_DARK := Color(0.035, 0.055, 0.095, 0.92)
const BG_PANEL := Color(0.052, 0.082, 0.138, 0.94)
const BG_CARD := Color(0.068, 0.105, 0.175, 0.95)
const BG_CARD_HOVER := Color(0.095, 0.145, 0.235, 0.98)
const ACCENT_ORANGE := Color(0.98, 0.45, 0.12, 1.0)
const ACCENT_ORANGE_BRIGHT := Color(1.0, 0.58, 0.22, 1.0)
const ACCENT_GOLD := Color(1.0, 0.78, 0.24, 1.0)
const TEXT_PRIMARY := Color(0.95, 0.97, 0.99, 1.0)
const TEXT_SECONDARY := Color(0.62, 0.70, 0.80, 1.0)
const TEXT_MUTED := Color(0.45, 0.53, 0.64, 1.0)
const BORDER_SUBTLE := Color(0.20, 0.29, 0.43, 0.9)
const STATUS_AVAILABLE := Color(0.18, 0.88, 0.52, 1.0)
const STATUS_SOON := Color(0.98, 0.64, 0.20, 1.0)


static func make_panel_style(
	bg_color: Color = BG_PANEL,
	border_color: Color = BORDER_SUBTLE,
	border_width: int = 2,
	corner_radius: int = 10,
	pad_x: float = 18.0,
	pad_y: float = 14.0
) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg_color
	style.border_color = border_color
	style.border_width_left = border_width
	style.border_width_top = border_width
	style.border_width_right = border_width
	style.border_width_bottom = border_width
	style.corner_radius_top_left = corner_radius
	style.corner_radius_top_right = corner_radius
	style.corner_radius_bottom_right = corner_radius
	style.corner_radius_bottom_left = corner_radius
	style.content_margin_left = pad_x
	style.content_margin_top = pad_y
	style.content_margin_right = pad_x
	style.content_margin_bottom = pad_y
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	style.shadow_size = 8
	style.shadow_offset = Vector2(0, 3)
	return style


static func make_badge_style(accent: Color, fill_alpha: float = 0.2) -> StyleBoxFlat:
	var fill := Color(accent.r, accent.g, accent.b, fill_alpha)
	return make_panel_style(fill, accent, 1, 6, 10.0, 4.0)


static func style_button(
	button: Button,
	primary: bool = false,
	accent: Color = ACCENT_ORANGE
) -> void:
	var normal_bg := (
		Color(accent.r * 0.85, accent.g * 0.85, accent.b * 0.85, 0.96)
		if primary
		else Color(0.075, 0.118, 0.195, 0.92)
	)
	var hover_bg := (
		Color(minf(accent.r * 1.08, 1.0), minf(accent.g * 1.08, 1.0), minf(accent.b * 1.08, 1.0), 1.0)
		if primary
		else Color(0.115, 0.175, 0.285, 0.98)
	)
	var pressed_bg := (
		Color(accent.r * 0.68, accent.g * 0.68, accent.b * 0.68, 1.0)
		if primary
		else Color(0.055, 0.088, 0.148, 0.98)
	)
	var disabled_bg := Color(0.06, 0.08, 0.12, 0.65)

	var normal_border := accent if primary else BORDER_SUBTLE
	var hover_border := ACCENT_GOLD if primary else accent

	var normal_style := make_panel_style(normal_bg, normal_border, 2, 8, 16.0, 10.0)
	normal_style.shadow_size = 4
	var hover_style := make_panel_style(hover_bg, hover_border, 2, 8, 16.0, 10.0)
	hover_style.shadow_size = 6
	var pressed_style := make_panel_style(pressed_bg, ACCENT_GOLD, 2, 8, 16.0, 10.0)
	pressed_style.shadow_size = 2
	var disabled_style := make_panel_style(disabled_bg, Color(0.22, 0.26, 0.34, 0.5), 1, 8, 16.0, 10.0)
	disabled_style.shadow_size = 0

	button.add_theme_stylebox_override("normal", normal_style)
	button.add_theme_stylebox_override("hover", hover_style)
	button.add_theme_stylebox_override("pressed", pressed_style)
	button.add_theme_stylebox_override("focus", hover_style)
	button.add_theme_stylebox_override("disabled", disabled_style)

	var text_col := Color(0.04, 0.05, 0.08, 1.0) if primary else TEXT_PRIMARY
	button.add_theme_color_override("font_color", text_col)
	button.add_theme_color_override("font_hover_color", text_col if primary else Color.WHITE)
	button.add_theme_color_override("font_focus_color", text_col if primary else ACCENT_GOLD)
	button.add_theme_color_override("font_pressed_color", text_col if primary else ACCENT_GOLD)
	button.add_theme_color_override("font_disabled_color", TEXT_MUTED)


static func attach_button_motion(button: Button, hover_scale: float = 1.025) -> void:
	if button.has_meta("motion_attached"):
		return
	button.set_meta("motion_attached", true)
	button.pivot_offset = button.size * 0.5
	button.resized.connect(
		func() -> void:
			button.pivot_offset = button.size * 0.5
	)
	var animate_scale := func(target: float) -> void:
		if button.disabled:
			button.scale = Vector2.ONE
			return
		button.pivot_offset = button.size * 0.5
		var tween := button.create_tween()
		tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tween.set_ease(Tween.EASE_OUT)
		tween.set_trans(Tween.TRANS_QUAD)
		tween.tween_property(button, "scale", Vector2(target, target), 0.11)

	button.mouse_entered.connect(func() -> void: animate_scale.call(hover_scale))
	button.mouse_exited.connect(func() -> void: animate_scale.call(1.0))
	button.focus_entered.connect(func() -> void: animate_scale.call(hover_scale))
	button.focus_exited.connect(func() -> void: animate_scale.call(1.0))
	button.pressed.connect(
		func() -> void:
			if not button.is_inside_tree():
				return
			var game_flow := button.get_node_or_null("/root/GameFlow")
			if game_flow != null and game_flow.has_method("play_ui_select"):
				game_flow.call("play_ui_select")
	)


static func style_progress_bar(bar: ProgressBar, fill_color: Color) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.12, 0.2, 0.95)
	bg.corner_radius_top_left = 4
	bg.corner_radius_top_right = 4
	bg.corner_radius_bottom_right = 4
	bg.corner_radius_bottom_left = 4
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill_color
	fg.corner_radius_top_left = 4
	fg.corner_radius_top_right = 4
	fg.corner_radius_bottom_right = 4
	fg.corner_radius_bottom_left = 4
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)
