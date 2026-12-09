extends Control
class_name MainMenu

const SECTION_HOME := "home"
const SECTION_CIRCUITS := "circuits"
const SECTION_GARAGE := "garage"
const SECTION_PROFILE := "profile"
const SECTION_OPTIONS := "options"

var _showroom: ShowroomBackdrop
var _section_label: Label
var _coin_balance_label: Label
var _audio_quick_button: Button
var _home_view: MarginContainer
var _circuits_view: CircuitSelectorView
var _garage_view: GarageView
var _profile_view: ProfileView
var _options_view: OptionsView

var _play_button: Button
var _circuits_button: Button
var _garage_button: Button
var _profile_button: Button
var _options_button: Button
var _quit_button: Button
var _active_track_label: Label
var _active_vehicle_label: Label

var _current_section: String = SECTION_HOME
var _section_nodes: Dictionary = {}


func _ready() -> void:
	_build_scene_ui()
	GameFlow.ensure_menu_music_playing()

	if not CoinBank.balance_changed.is_connected(_on_coin_balance_changed):
		CoinBank.balance_changed.connect(_on_coin_balance_changed)
	if not AudioSettings.settings_changed.is_connected(_on_audio_changed):
		AudioSettings.settings_changed.connect(_on_audio_changed)
	_refresh_top_bar()

	var initial_section := GameFlow.consume_pending_menu_section()
	show_section(initial_section, true)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_audio_mute") and not event.is_echo():
		AudioSettings.toggle_mute()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pause_game") and not event.is_echo():
		if _current_section != SECTION_HOME:
			show_section(SECTION_HOME)
			get_viewport().set_input_as_handled()


func show_section(section_name: String, instant: bool = false) -> void:
	if not _section_nodes.has(section_name):
		section_name = SECTION_HOME
	_current_section = section_name

	for key in _section_nodes:
		var node := _section_nodes[key] as Control
		if node != null:
			node.visible = (key == section_name)
			if key == section_name:
				node.modulate.a = 1.0

	match section_name:
		SECTION_HOME:
			_section_label.text = "MENÚ PRINCIPAL"
			if _showroom != null:
				_showroom.set_focus_mode("home")
				_showroom.set_accent_color(RacingUITheme.ACCENT_ORANGE)
			_refresh_home_summary()
			if _play_button != null and is_inside_tree():
				_play_button.grab_focus()
		SECTION_CIRCUITS:
			_section_label.text = "SELECTOR DE CIRCUITOS"
			if _showroom != null:
				_showroom.set_focus_mode("circuits")
			if _circuits_view != null:
				var selected := _circuits_view.get_selected_track()
				if selected != null and _showroom != null:
					_showroom.set_accent_color(selected.accent_color)
		SECTION_GARAGE:
			_section_label.text = "GARAJE"
			if _showroom != null:
				_showroom.set_focus_mode("garage")
				_showroom.set_accent_color(RacingUITheme.ACCENT_ORANGE)
			if _garage_view != null:
				_garage_view.refresh()
		SECTION_PROFILE:
			_section_label.text = "PERFIL Y ESTADÍSTICAS"
			if _showroom != null:
				_showroom.set_focus_mode("home")
				_showroom.set_accent_color(RacingUITheme.ACCENT_GOLD)
			if _profile_view != null:
				_profile_view.refresh()
		SECTION_OPTIONS:
			_section_label.text = "OPCIONES"
			if _showroom != null:
				_showroom.set_focus_mode("home")
				_showroom.set_accent_color(Color(0.24, 0.78, 1.0, 1.0))

	var active_node := _section_nodes.get(section_name, null) as Control
	if active_node != null and not instant and DisplayServer.get_name() != "headless":
		active_node.modulate.a = 0.0
		var tween := create_tween()
		tween.set_ease(Tween.EASE_OUT)
		tween.set_trans(Tween.TRANS_QUAD)
		tween.tween_property(active_node, "modulate:a", 1.0, 0.16)


func get_current_section() -> String:
	return _current_section


func get_play_button() -> Button:
	return _play_button


func get_circuits_button() -> Button:
	return _circuits_button


func get_garage_button() -> Button:
	return _garage_button


func get_profile_button() -> Button:
	return _profile_button


func get_options_button() -> Button:
	return _options_button


func get_quit_button() -> Button:
	return _quit_button


func get_circuit_selector_view() -> CircuitSelectorView:
	return _circuits_view


func get_garage_view() -> GarageView:
	return _garage_view


func get_profile_view() -> ProfileView:
	return _profile_view


func get_options_view() -> OptionsView:
	return _options_view


func get_showroom() -> ShowroomBackdrop:
	return _showroom


func _build_scene_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_showroom = get_node_or_null("ShowroomBackdrop") as ShowroomBackdrop

	# Subtle vignette/gradient frame over the 3D scene for crisp UI readability
	var left_tint := ColorRect.new()
	left_tint.name = "BackdropTint"
	left_tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	left_tint.color = Color(0.015, 0.025, 0.05, 0.28)
	left_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(left_tint)

	var root_vbox := VBoxContainer.new()
	root_vbox.name = "UIRoot"
	root_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_vbox.add_theme_constant_override("separation", 6)
	add_child(root_vbox)

	# Top Bar
	var top_margin := MarginContainer.new()
	top_margin.add_theme_constant_override("margin_left", 24)
	top_margin.add_theme_constant_override("margin_right", 24)
	top_margin.add_theme_constant_override("margin_top", 14)
	root_vbox.add_child(top_margin)

	var top_bar := PanelContainer.new()
	top_bar.add_theme_stylebox_override(
		"panel",
		RacingUITheme.make_panel_style(RacingUITheme.BG_DARK, RacingUITheme.BORDER_SUBTLE, 2, 10, 18, 10)
	)
	top_margin.add_child(top_bar)

	var top_hbox := HBoxContainer.new()
	top_hbox.add_theme_constant_override("separation", 14)
	top_bar.add_child(top_hbox)

	var brand_box := HBoxContainer.new()
	brand_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brand_box.add_theme_constant_override("separation", 14)
	top_hbox.add_child(brand_box)

	var logo_badge := PanelContainer.new()
	logo_badge.add_theme_stylebox_override(
		"panel",
		RacingUITheme.make_badge_style(RacingUITheme.ACCENT_ORANGE, 0.92)
	)
	brand_box.add_child(logo_badge)

	var logo_lbl := Label.new()
	logo_lbl.text = "RACING 3D"
	logo_lbl.add_theme_font_size_override("font_size", 20)
	logo_lbl.add_theme_color_override("font_color", Color(0.04, 0.05, 0.08, 1.0))
	logo_badge.add_child(logo_lbl)

	_section_label = Label.new()
	_section_label.name = "SectionTitleLabel"
	_section_label.text = "MENÚ PRINCIPAL"
	_section_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_section_label.add_theme_font_size_override("font_size", 16)
	_section_label.add_theme_color_override("font_color", RacingUITheme.TEXT_SECONDARY)
	brand_box.add_child(_section_label)

	var coins_badge := PanelContainer.new()
	coins_badge.add_theme_stylebox_override(
		"panel",
		RacingUITheme.make_badge_style(RacingUITheme.ACCENT_GOLD, 0.16)
	)
	top_hbox.add_child(coins_badge)

	_coin_balance_label = Label.new()
	_coin_balance_label.name = "TopCoinBalanceLabel"
	_coin_balance_label.add_theme_font_size_override("font_size", 15)
	_coin_balance_label.add_theme_color_override("font_color", RacingUITheme.ACCENT_GOLD)
	coins_badge.add_child(_coin_balance_label)

	_audio_quick_button = Button.new()
	_audio_quick_button.name = "QuickAudioButton"
	_audio_quick_button.custom_minimum_size = Vector2(150, 34)
	RacingUITheme.attach_button_motion(_audio_quick_button)
	_audio_quick_button.pressed.connect(func() -> void: AudioSettings.toggle_mute())
	top_hbox.add_child(_audio_quick_button)

	# Content Stack
	var content_stack := Control.new()
	content_stack.name = "ContentStack"
	content_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(content_stack)

	_home_view = _build_home_view()
	_home_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content_stack.add_child(_home_view)

	_circuits_view = CircuitSelectorView.new()
	_circuits_view.name = "CircuitSelectorView"
	_circuits_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_circuits_view.back_requested.connect(show_section.bind(SECTION_HOME))
	_circuits_view.launch_track_requested.connect(_on_launch_track_requested)
	_circuits_view.track_highlighted.connect(_on_track_highlighted)
	content_stack.add_child(_circuits_view)

	_garage_view = GarageView.new()
	_garage_view.name = "GarageView"
	_garage_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_garage_view.back_requested.connect(show_section.bind(SECTION_HOME))
	content_stack.add_child(_garage_view)

	_profile_view = ProfileView.new()
	_profile_view.name = "ProfileView"
	_profile_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_profile_view.back_requested.connect(show_section.bind(SECTION_HOME))
	content_stack.add_child(_profile_view)

	_options_view = OptionsView.new()
	_options_view.name = "OptionsView"
	_options_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_options_view.back_requested.connect(show_section.bind(SECTION_HOME))
	content_stack.add_child(_options_view)

	_section_nodes = {
		SECTION_HOME: _home_view,
		SECTION_CIRCUITS: _circuits_view,
		SECTION_GARAGE: _garage_view,
		SECTION_PROFILE: _profile_view,
		SECTION_OPTIONS: _options_view,
	}

	# Bottom Footer
	var footer := MarginContainer.new()
	footer.add_theme_constant_override("margin_left", 24)
	footer.add_theme_constant_override("margin_right", 24)
	footer.add_theme_constant_override("margin_bottom", 10)
	root_vbox.add_child(footer)

	var footer_row := HBoxContainer.new()
	footer.add_child(footer_row)

	var hint := Label.new()
	hint.text = "ETAPA 9 · MENÚ INTERACTIVO Y SELECTOR DE CIRCUITOS · ESC: VOLVER · M: SILENCIO"
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", RacingUITheme.TEXT_MUTED)
	footer_row.add_child(hint)

	var ver_lbl := Label.new()
	ver_lbl.text = "GODOT 4.7.2 · COMPATIBILITY"
	ver_lbl.add_theme_font_size_override("font_size", 12)
	ver_lbl.add_theme_color_override("font_color", RacingUITheme.TEXT_MUTED)
	footer_row.add_child(ver_lbl)


func _build_home_view() -> MarginContainer:
	var container := MarginContainer.new()
	container.name = "HomeView"
	container.add_theme_constant_override("margin_left", 24)
	container.add_theme_constant_override("margin_right", 24)
	container.add_theme_constant_override("margin_top", 12)
	container.add_theme_constant_override("margin_bottom", 8)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 24)
	container.add_child(hbox)

	# Left navigation panel
	var nav_panel := PanelContainer.new()
	nav_panel.custom_minimum_size = Vector2(390, 0)
	nav_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nav_panel.add_theme_stylebox_override(
		"panel",
		RacingUITheme.make_panel_style(RacingUITheme.BG_DARK, RacingUITheme.BORDER_SUBTLE, 2, 14, 22, 20)
	)
	hbox.add_child(nav_panel)

	var nav_vbox := VBoxContainer.new()
	nav_vbox.add_theme_constant_override("separation", 10)
	nav_panel.add_child(nav_vbox)

	var hero_title := Label.new()
	hero_title.text = "CARRERA ARCADE"
	hero_title.add_theme_font_size_override("font_size", 28)
	hero_title.add_theme_color_override("font_color", RacingUITheme.TEXT_PRIMARY)
	nav_vbox.add_child(hero_title)

	var hero_sub := Label.new()
	hero_sub.text = "Velocidad Low Poly · 6 pilotos en pista"
	hero_sub.add_theme_font_size_override("font_size", 13)
	hero_sub.add_theme_color_override("font_color", RacingUITheme.TEXT_SECONDARY)
	nav_vbox.add_child(hero_sub)

	var sep := HSeparator.new()
	nav_vbox.add_child(sep)

	_play_button = _make_menu_button("JUGAR", true, "PlayButton")
	_play_button.pressed.connect(_on_play_pressed)
	nav_vbox.add_child(_play_button)

	_circuits_button = _make_menu_button("SELECCIONAR CIRCUITO", false, "SelectCircuitButton")
	_circuits_button.pressed.connect(show_section.bind(SECTION_CIRCUITS))
	nav_vbox.add_child(_circuits_button)

	_garage_button = _make_menu_button("GARAJE", false, "GarageButton")
	_garage_button.pressed.connect(show_section.bind(SECTION_GARAGE))
	nav_vbox.add_child(_garage_button)

	_profile_button = _make_menu_button("PERFIL / ESTADÍSTICAS", false, "ProfileButton")
	_profile_button.pressed.connect(show_section.bind(SECTION_PROFILE))
	nav_vbox.add_child(_profile_button)

	_options_button = _make_menu_button("OPCIONES", false, "OptionsButton")
	_options_button.pressed.connect(show_section.bind(SECTION_OPTIONS))
	nav_vbox.add_child(_options_button)

	_quit_button = _make_menu_button("SALIR", false, "QuitButton")
	_quit_button.pressed.connect(_on_quit_pressed)
	nav_vbox.add_child(_quit_button)

	# Right open 3D showcase area with compact bottom-right summary card
	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(right_col)

	var top_spacer := Control.new()
	top_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_col.add_child(top_spacer)

	var summary_card := PanelContainer.new()
	summary_card.size_flags_horizontal = Control.SIZE_SHRINK_END
	summary_card.custom_minimum_size = Vector2(360, 0)
	summary_card.add_theme_stylebox_override(
		"panel",
		RacingUITheme.make_panel_style(RacingUITheme.BG_DARK, RacingUITheme.ACCENT_ORANGE, 2, 12, 18, 14)
	)
	right_col.add_child(summary_card)

	var sum_vbox := VBoxContainer.new()
	sum_vbox.add_theme_constant_override("separation", 6)
	summary_card.add_child(sum_vbox)

	var sum_header := Label.new()
	sum_header.text = "SESIÓN LISTA PARA CORRER"
	sum_header.add_theme_font_size_override("font_size", 12)
	sum_header.add_theme_color_override("font_color", RacingUITheme.ACCENT_GOLD)
	sum_vbox.add_child(sum_header)

	_active_track_label = Label.new()
	_active_track_label.name = "ActiveTrackLabel"
	_active_track_label.add_theme_font_size_override("font_size", 17)
	_active_track_label.add_theme_color_override("font_color", RacingUITheme.TEXT_PRIMARY)
	sum_vbox.add_child(_active_track_label)

	_active_vehicle_label = Label.new()
	_active_vehicle_label.name = "ActiveVehicleLabel"
	_active_vehicle_label.add_theme_font_size_override("font_size", 14)
	_active_vehicle_label.add_theme_color_override("font_color", RacingUITheme.TEXT_SECONDARY)
	sum_vbox.add_child(_active_vehicle_label)

	_refresh_home_summary()
	return container


func _make_menu_button(label_text: String, primary: bool, node_name: String) -> Button:
	var btn := Button.new()
	btn.name = node_name
	btn.text = label_text
	btn.custom_minimum_size = Vector2(0, 48)
	btn.add_theme_font_size_override("font_size", 18 if primary else 16)
	RacingUITheme.style_button(btn, primary)
	RacingUITheme.attach_button_motion(btn)
	return btn


func _refresh_home_summary() -> void:
	if _active_track_label == null or _active_vehicle_label == null:
		return
	var track := TrackCatalog.get_track_by_id(PlayerProfile.selected_track_id)
	if track == null or not track.is_available:
		track = TrackCatalog.get_default_playable_track()
	var vehicle := VehicleCatalog.get_vehicle_by_id(PlayerProfile.selected_vehicle_id)
	if vehicle == null:
		vehicle = VehicleCatalog.get_default_vehicle()

	var track_text := (
		"Circuito: %s · %d vueltas" % [track.display_name, track.laps]
		if track != null
		else "Sin circuito"
	)
	var vehicle_text := (
		"Vehículo: %s (%d km/h)" % [vehicle.display_name, vehicle.max_speed_kmh]
		if vehicle != null
		else "Vehículo: Estándar"
	)
	_active_track_label.text = track_text
	_active_vehicle_label.text = vehicle_text


func _refresh_top_bar() -> void:
	if _coin_balance_label != null:
		_coin_balance_label.text = "MONEDAS: %03d" % CoinBank.get_balance()
	if _audio_quick_button != null:
		_audio_quick_button.text = "AUDIO: SILENCIO (M)" if AudioSettings.muted else "AUDIO: ACTIVO (M)"
		RacingUITheme.style_button(
			_audio_quick_button,
			false,
			RacingUITheme.STATUS_SOON if AudioSettings.muted else RacingUITheme.STATUS_AVAILABLE
		)


func _on_coin_balance_changed(_balance: int) -> void:
	_refresh_top_bar()


func _on_audio_changed(_m: float, _s: float, _muted: bool) -> void:
	_refresh_top_bar()


func _on_play_pressed() -> void:
	var track := TrackCatalog.get_track_by_id(PlayerProfile.selected_track_id)
	if track == null or not track.is_available:
		track = TrackCatalog.get_default_playable_track()
	if track != null:
		GameFlow.launch_track(track.id)


func _on_launch_track_requested(track_id: String) -> void:
	GameFlow.launch_track(track_id)


func _on_track_highlighted(track: TrackDefinition) -> void:
	if _showroom != null and track != null and _current_section == SECTION_CIRCUITS:
		_showroom.set_accent_color(track.accent_color)


func _on_quit_pressed() -> void:
	get_tree().quit(0)
