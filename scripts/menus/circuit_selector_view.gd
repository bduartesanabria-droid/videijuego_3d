extends MarginContainer
class_name CircuitSelectorView

signal back_requested
signal launch_track_requested(track_id: String)
signal track_highlighted(track: TrackDefinition)

var _tracks: Array[TrackDefinition] = []
var _selected_track_id: String = "green_valley"
var _cards_list: VBoxContainer
var _card_buttons: Dictionary = {}
var _card_panels: Dictionary = {}

var _preview_art: TrackPreviewArt
var _preview_title: Label
var _preview_subtitle: Label
var _preview_status_badge: Label
var _preview_status_panel: PanelContainer
var _preview_description: Label
var _preview_env: Label
var _stat_difficulty: Label
var _stat_distance: Label
var _stat_laps: Label
var _features_box: VBoxContainer
var _unavailable_notice: PanelContainer
var _unavailable_label: Label
var _race_button: Button
var _back_button: Button


func _ready() -> void:
	_build_ui()
	reload_tracks()


func reload_tracks() -> void:
	_tracks = TrackCatalog.get_all_tracks()
	var preferred := PlayerProfile.selected_track_id
	if TrackCatalog.get_track_by_id(preferred) != null:
		_selected_track_id = preferred
	elif not _tracks.is_empty():
		_selected_track_id = _tracks[0].id
	_rebuild_cards()
	select_track(_selected_track_id)


func select_track(track_id: String) -> void:
	var track := TrackCatalog.get_track_by_id(track_id)
	if track == null:
		return
	_selected_track_id = track.id
	if track.is_available:
		PlayerProfile.set_selected_track(track.id)
	_update_card_highlights()
	_update_preview(track)
	track_highlighted.emit(track)


func get_selected_track() -> TrackDefinition:
	return TrackCatalog.get_track_by_id(_selected_track_id)


func get_race_button() -> Button:
	return _race_button


func get_back_button() -> Button:
	return _back_button


func get_card_button(track_id: String) -> Button:
	return _card_buttons.get(track_id, null) as Button


func _build_ui() -> void:
	add_theme_constant_override("margin_left", 24)
	add_theme_constant_override("margin_right", 24)
	add_theme_constant_override("margin_top", 4)
	add_theme_constant_override("margin_bottom", 6)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 18)
	add_child(columns)

	# Left column: circuit list
	var left_panel := PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(530, 0)
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_panel.add_theme_stylebox_override(
		"panel",
		RacingUITheme.make_panel_style(RacingUITheme.BG_DARK, RacingUITheme.BORDER_SUBTLE, 2, 12, 16, 10)
	)
	columns.add_child(left_panel)

	var left_vbox := VBoxContainer.new()
	left_vbox.add_theme_constant_override("separation", 8)
	left_panel.add_child(left_vbox)

	var header_row := HBoxContainer.new()
	left_vbox.add_child(header_row)

	var title := Label.new()
	title.text = "SELECCIONAR CIRCUITO"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", RacingUITheme.ACCENT_GOLD)
	header_row.add_child(title)

	_back_button = Button.new()
	_back_button.name = "BackButton"
	_back_button.text = "VOLVER"
	_back_button.custom_minimum_size = Vector2(108, 36)
	RacingUITheme.style_button(_back_button, false)
	RacingUITheme.attach_button_motion(_back_button)
	_back_button.pressed.connect(func() -> void: back_requested.emit())
	header_row.add_child(_back_button)

	_cards_list = VBoxContainer.new()
	_cards_list.name = "CardsList"
	_cards_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cards_list.add_theme_constant_override("separation", 8)
	left_vbox.add_child(_cards_list)

	# Right column: large circuit preview
	var preview_panel := PanelContainer.new()
	preview_panel.name = "PreviewPanel"
	preview_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview_panel.add_theme_stylebox_override(
		"panel",
		RacingUITheme.make_panel_style(RacingUITheme.BG_PANEL, RacingUITheme.BORDER_SUBTLE, 2, 12, 18, 12)
	)
	columns.add_child(preview_panel)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 7)
	preview_panel.add_child(pv)

	_preview_art = TrackPreviewArt.new()
	_preview_art.name = "LargePreviewArt"
	_preview_art.custom_minimum_size = Vector2(0, 142)
	_preview_art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pv.add_child(_preview_art)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 12)
	pv.add_child(title_row)

	var name_col := VBoxContainer.new()
	name_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_col.add_theme_constant_override("separation", 2)
	title_row.add_child(name_col)

	_preview_title = Label.new()
	_preview_title.name = "PreviewTitle"
	_preview_title.add_theme_font_size_override("font_size", 28)
	_preview_title.add_theme_color_override("font_color", RacingUITheme.TEXT_PRIMARY)
	name_col.add_child(_preview_title)

	_preview_subtitle = Label.new()
	_preview_subtitle.add_theme_font_size_override("font_size", 13)
	_preview_subtitle.add_theme_color_override("font_color", RacingUITheme.TEXT_SECONDARY)
	name_col.add_child(_preview_subtitle)

	_preview_status_panel = PanelContainer.new()
	_preview_status_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_row.add_child(_preview_status_panel)

	_preview_status_badge = Label.new()
	_preview_status_badge.name = "PreviewStatusBadge"
	_preview_status_badge.add_theme_font_size_override("font_size", 13)
	_preview_status_panel.add_child(_preview_status_badge)

	_preview_description = Label.new()
	_preview_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preview_description.add_theme_font_size_override("font_size", 15)
	_preview_description.add_theme_color_override("font_color", RacingUITheme.TEXT_PRIMARY)
	pv.add_child(_preview_description)

	_preview_env = Label.new()
	_preview_env.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preview_env.add_theme_font_size_override("font_size", 14)
	_preview_env.add_theme_color_override("font_color", RacingUITheme.TEXT_SECONDARY)
	pv.add_child(_preview_env)

	var stats_grid := HBoxContainer.new()
	stats_grid.add_theme_constant_override("separation", 10)
	pv.add_child(stats_grid)

	_stat_difficulty = _create_stat_chip(stats_grid, "DIFICULTAD")
	_stat_distance = _create_stat_chip(stats_grid, "DISTANCIA APROX.")
	_stat_laps = _create_stat_chip(stats_grid, "VUELTAS")

	_features_box = VBoxContainer.new()
	_features_box.add_theme_constant_override("separation", 4)
	pv.add_child(_features_box)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pv.add_child(spacer)

	_unavailable_notice = PanelContainer.new()
	_unavailable_notice.name = "UnavailableNotice"
	_unavailable_notice.visible = false
	_unavailable_notice.add_theme_stylebox_override(
		"panel",
		RacingUITheme.make_badge_style(RacingUITheme.STATUS_SOON, 0.14)
	)
	pv.add_child(_unavailable_notice)

	_unavailable_label = Label.new()
	_unavailable_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_unavailable_label.add_theme_font_size_override("font_size", 14)
	_unavailable_label.add_theme_color_override("font_color", RacingUITheme.ACCENT_GOLD)
	_unavailable_notice.add_child(_unavailable_label)

	_race_button = Button.new()
	_race_button.name = "StartRaceButton"
	_race_button.custom_minimum_size = Vector2(0, 44)
	_race_button.add_theme_font_size_override("font_size", 18)
	RacingUITheme.style_button(_race_button, true)
	RacingUITheme.attach_button_motion(_race_button)
	_race_button.pressed.connect(
		func() -> void:
			var selected := get_selected_track()
			if selected != null and selected.is_available:
				launch_track_requested.emit(selected.id)
	)
	pv.add_child(_race_button)


func _create_stat_chip(parent: HBoxContainer, title_text: String) -> Label:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override(
		"panel",
		RacingUITheme.make_panel_style(RacingUITheme.BG_CARD, RacingUITheme.BORDER_SUBTLE, 1, 8, 12, 8)
	)
	parent.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	panel.add_child(vbox)

	var caption := Label.new()
	caption.text = title_text
	caption.add_theme_font_size_override("font_size", 11)
	caption.add_theme_color_override("font_color", RacingUITheme.TEXT_SECONDARY)
	vbox.add_child(caption)

	var value := Label.new()
	value.add_theme_font_size_override("font_size", 16)
	value.add_theme_color_override("font_color", RacingUITheme.TEXT_PRIMARY)
	vbox.add_child(value)
	return value


func _rebuild_cards() -> void:
	for child in _cards_list.get_children():
		child.queue_free()
	_card_buttons.clear()
	_card_panels.clear()

	for track in _tracks:
		var card := PanelContainer.new()
		card.name = "TrackCard_%s" % track.id
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_cards_list.add_child(card)
		_card_panels[track.id] = card

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 12)
		card.add_child(hbox)

		var thumb := TrackPreviewArt.new()
		thumb.custom_minimum_size = Vector2(132, 86)
		thumb.configure(track, true)
		hbox.add_child(thumb)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 4)
		hbox.add_child(info)

		var top_row := HBoxContainer.new()
		info.add_child(top_row)

		var name_label := Label.new()
		name_label.text = track.display_name
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.add_theme_font_size_override("font_size", 19)
		name_label.add_theme_color_override("font_color", RacingUITheme.TEXT_PRIMARY)
		top_row.add_child(name_label)

		var status_badge := PanelContainer.new()
		var status_col := (
			RacingUITheme.STATUS_AVAILABLE
			if track.is_available
			else RacingUITheme.STATUS_SOON
		)
		status_badge.add_theme_stylebox_override(
			"panel",
			RacingUITheme.make_badge_style(status_col, 0.18)
		)
		top_row.add_child(status_badge)

		var status_label := Label.new()
		status_label.text = "DISPONIBLE" if track.is_available else "PRÓXIMAMENTE"
		status_label.add_theme_font_size_override("font_size", 11)
		status_label.add_theme_color_override("font_color", status_col)
		status_badge.add_child(status_label)

		var env_label := Label.new()
		env_label.text = track.environment_summary
		env_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		env_label.add_theme_font_size_override("font_size", 13)
		env_label.add_theme_color_override("font_color", RacingUITheme.TEXT_SECONDARY)
		info.add_child(env_label)

		var bottom_row := HBoxContainer.new()
		bottom_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		bottom_row.alignment = BoxContainer.ALIGNMENT_END
		info.add_child(bottom_row)

		var meta_label := Label.new()
		meta_label.text = "%s · %s · %d vueltas" % [
			track.difficulty,
			track.approx_distance,
			track.laps,
		]
		meta_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		meta_label.size_flags_vertical = Control.SIZE_SHRINK_END
		meta_label.add_theme_font_size_override("font_size", 12)
		meta_label.add_theme_color_override("font_color", RacingUITheme.TEXT_MUTED)
		bottom_row.add_child(meta_label)

		var select_btn := Button.new()
		select_btn.name = "SelectButton_%s" % track.id
		select_btn.text = "VER / ELEGIR" if track.is_available else "VER DETALLE"
		select_btn.custom_minimum_size = Vector2(124, 34)
		select_btn.size_flags_vertical = Control.SIZE_SHRINK_END
		RacingUITheme.style_button(select_btn, track.is_available, track.accent_color)
		RacingUITheme.attach_button_motion(select_btn)
		select_btn.pressed.connect(select_track.bind(track.id))
		bottom_row.add_child(select_btn)
		_card_buttons[track.id] = select_btn


func _update_card_highlights() -> void:
	for track in _tracks:
		var card := _card_panels.get(track.id, null) as PanelContainer
		if card == null:
			continue
		var is_selected := track.id == _selected_track_id
		var bg := RacingUITheme.BG_CARD_HOVER if is_selected else RacingUITheme.BG_CARD
		var border := track.accent_color if is_selected else RacingUITheme.BORDER_SUBTLE
		var width := 3 if is_selected else 1
		card.add_theme_stylebox_override(
			"panel",
			RacingUITheme.make_panel_style(bg, border, width, 10, 10, 8)
		)


func _update_preview(track: TrackDefinition) -> void:
	_preview_art.configure(track, false)
	_preview_title.text = track.display_name
	_preview_subtitle.text = track.subtitle
	_preview_description.text = track.description
	_preview_env.text = "AMBIENTE: " + track.environment_summary
	_stat_difficulty.text = track.difficulty
	_stat_distance.text = track.approx_distance
	_stat_laps.text = "%d vueltas" % track.laps

	var status_col := (
		RacingUITheme.STATUS_AVAILABLE
		if track.is_available
		else RacingUITheme.STATUS_SOON
	)
	_preview_status_panel.add_theme_stylebox_override(
		"panel",
		RacingUITheme.make_badge_style(status_col, 0.2)
	)
	_preview_status_badge.text = "DISPONIBLE PARA CORRER" if track.is_available else "PRÓXIMAMENTE"
	_preview_status_badge.add_theme_color_override("font_color", status_col)

	for child in _features_box.get_children():
		child.queue_free()
	for feature in track.features:
		var item := Label.new()
		item.text = "• " + feature
		item.add_theme_font_size_override("font_size", 13)
		item.add_theme_color_override("font_color", RacingUITheme.TEXT_PRIMARY)
		_features_box.add_child(item)

	if track.is_available:
		_unavailable_notice.visible = false
		_race_button.disabled = false
		_race_button.text = "CORRER EN %s" % track.display_name
		RacingUITheme.style_button(_race_button, true, RacingUITheme.ACCENT_ORANGE)
	else:
		_unavailable_notice.visible = true
		_unavailable_label.text = (
			"%s todavía no está implementado. En esta etapa solo Green Valley es jugable; "
			+ "su tarjeta y vista previa ya están listas para futuras etapas."
		) % track.display_name
		_race_button.disabled = true
		_race_button.text = "PRÓXIMAMENTE — CIRCUITO EN DESARROLLO"
		RacingUITheme.style_button(_race_button, false)
