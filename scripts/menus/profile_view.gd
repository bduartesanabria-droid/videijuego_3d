extends MarginContainer
class_name ProfileView

signal back_requested

var _coins_value: Label
var _races_value: Label
var _wins_value: Label
var _best_race_value: Label
var _best_lap_value: Label
var _unlocked_tracks_value: Label
var _status_note: Label
var _back_button: Button


func _ready() -> void:
	_build_ui()
	refresh()
	if not CoinBank.balance_changed.is_connected(_on_data_changed):
		CoinBank.balance_changed.connect(_on_data_changed)
	if not PlayerProfile.profile_changed.is_connected(refresh):
		PlayerProfile.profile_changed.connect(refresh)


func refresh() -> void:
	_coins_value.text = "%03d" % CoinBank.get_balance()
	_races_value.text = str(PlayerProfile.races_completed)
	_wins_value.text = str(PlayerProfile.wins)
	_best_race_value.text = PersistentPlayerProfile.format_optional_time(PlayerProfile.best_race_time)
	_best_lap_value.text = PersistentPlayerProfile.format_optional_time(PlayerProfile.best_lap_time)

	var available := TrackCatalog.get_available_count()
	var total := TrackCatalog.get_all_tracks().size()
	var playable := TrackCatalog.get_default_playable_track()
	var playable_name := playable.display_name if playable != null else "Ninguno"
	_unlocked_tracks_value.text = "%d / %d (%s)" % [available, total, playable_name]

	if PlayerProfile.has_race_records():
		_status_note.text = (
			"Estadísticas reales registradas en carreras completadas. "
			+ "El saldo proviene del monedero persistente."
		)
	else:
		_status_note.text = (
			"Todavía no hay carreras completadas registradas en este perfil. "
			+ "Completa una carrera en Green Valley para registrar tu récord personal y mejor tiempo."
		)


func get_back_button() -> Button:
	return _back_button


func _on_data_changed(_val: int) -> void:
	refresh()


func _build_ui() -> void:
	add_theme_constant_override("margin_left", 24)
	add_theme_constant_override("margin_right", 24)
	add_theme_constant_override("margin_top", 8)
	add_theme_constant_override("margin_bottom", 12)

	var center := CenterContainer.new()
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(920, 480)
	panel.add_theme_stylebox_override(
		"panel",
		RacingUITheme.make_panel_style(RacingUITheme.BG_PANEL, RacingUITheme.BORDER_SUBTLE, 2, 14, 26, 22)
	)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	panel.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 2)
	header.add_child(title_box)

	var title := Label.new()
	title.text = "PERFIL Y ESTADÍSTICAS"
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", RacingUITheme.ACCENT_GOLD)
	title_box.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Datos persistentes del jugador"
	subtitle.add_theme_font_size_override("font_size", 14)
	subtitle.add_theme_color_override("font_color", RacingUITheme.TEXT_SECONDARY)
	title_box.add_child(subtitle)

	_back_button = Button.new()
	_back_button.name = "BackButton"
	_back_button.text = "VOLVER"
	_back_button.custom_minimum_size = Vector2(120, 40)
	RacingUITheme.style_button(_back_button, false)
	RacingUITheme.attach_button_motion(_back_button)
	_back_button.pressed.connect(func() -> void: back_requested.emit())
	header.add_child(_back_button)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(grid)

	_coins_value = _create_metric_card(grid, "MONEDAS ACUMULADAS", RacingUITheme.ACCENT_GOLD, "CoinsMetric")
	_races_value = _create_metric_card(grid, "CARRERAS COMPLETADAS", RacingUITheme.TEXT_PRIMARY, "RacesMetric")
	_wins_value = _create_metric_card(grid, "VICTORIAS (1.º PUESTO)", RacingUITheme.STATUS_AVAILABLE, "WinsMetric")
	_best_race_value = _create_metric_card(grid, "RÉCORD PERSONAL (CARRERA)", RacingUITheme.ACCENT_ORANGE_BRIGHT, "BestRaceMetric")
	_best_lap_value = _create_metric_card(grid, "MEJOR TIEMPO (VUELTA)", Color(0.28, 0.86, 1.0, 1.0), "BestLapMetric")
	_unlocked_tracks_value = _create_metric_card(grid, "CIRCUITOS DESBLOQUEADOS", RacingUITheme.STATUS_AVAILABLE, "TracksMetric")

	var note_panel := PanelContainer.new()
	note_panel.add_theme_stylebox_override(
		"panel",
		RacingUITheme.make_panel_style(RacingUITheme.BG_CARD, RacingUITheme.BORDER_SUBTLE, 1, 8, 14, 10)
	)
	vbox.add_child(note_panel)

	_status_note = Label.new()
	_status_note.name = "ProfileStatusNote"
	_status_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_note.add_theme_font_size_override("font_size", 14)
	_status_note.add_theme_color_override("font_color", RacingUITheme.TEXT_SECONDARY)
	note_panel.add_child(_status_note)


func _create_metric_card(
	parent: GridContainer,
	caption_text: String,
	accent: Color,
	node_name: String
) -> Label:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override(
		"panel",
		RacingUITheme.make_panel_style(RacingUITheme.BG_CARD, RacingUITheme.BORDER_SUBTLE, 1, 10, 16, 14)
	)
	parent.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	card.add_child(vbox)

	var caption := Label.new()
	caption.text = caption_text
	caption.add_theme_font_size_override("font_size", 12)
	caption.add_theme_color_override("font_color", RacingUITheme.TEXT_SECONDARY)
	vbox.add_child(caption)

	var value := Label.new()
	value.name = node_name
	value.add_theme_font_size_override("font_size", 24)
	value.add_theme_color_override("font_color", accent)
	vbox.add_child(value)
	return value
