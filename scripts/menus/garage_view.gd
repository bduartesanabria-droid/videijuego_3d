extends MarginContainer
class_name GarageView

signal back_requested

var _vehicle_name_label: Label
var _vehicle_category_label: Label
var _vehicle_desc_label: Label
var _speed_value_label: Label
var _speed_bar: ProgressBar
var _accel_bar: ProgressBar
var _handling_bar: ProgressBar
var _wallet_label: Label
var _back_button: Button


func _ready() -> void:
	_build_ui()
	refresh()
	if not CoinBank.balance_changed.is_connected(_on_balance_changed):
		CoinBank.balance_changed.connect(_on_balance_changed)


func refresh() -> void:
	var vehicle := VehicleCatalog.get_vehicle_by_id(PlayerProfile.selected_vehicle_id)
	if vehicle == null:
		vehicle = VehicleCatalog.get_default_vehicle()
	if vehicle != null:
		_vehicle_name_label.text = vehicle.display_name
		_vehicle_category_label.text = vehicle.category.to_upper()
		_vehicle_desc_label.text = vehicle.description
		_speed_value_label.text = "%d km/h" % vehicle.max_speed_kmh
		_speed_bar.value = vehicle.speed_rating * 100.0
		_accel_bar.value = vehicle.acceleration_rating * 100.0
		_handling_bar.value = vehicle.handling_rating * 100.0
	_wallet_label.text = "%03d MONEDAS" % CoinBank.get_balance()


func get_back_button() -> Button:
	return _back_button


func _on_balance_changed(_new_balance: int) -> void:
	if _wallet_label != null:
		_wallet_label.text = "%03d MONEDAS" % CoinBank.get_balance()


func _build_ui() -> void:
	add_theme_constant_override("margin_left", 24)
	add_theme_constant_override("margin_right", 24)
	add_theme_constant_override("margin_top", 8)
	add_theme_constant_override("margin_bottom", 12)

	var layout := HBoxContainer.new()
	layout.add_theme_constant_override("separation", 20)
	add_child(layout)

	# Left open showcase area with bottom badge so 3D car stays unobstructed
	var left_col := VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(left_col)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col.add_child(spacer)

	var showcase_badge := PanelContainer.new()
	showcase_badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	showcase_badge.add_theme_stylebox_override(
		"panel",
		RacingUITheme.make_panel_style(RacingUITheme.BG_DARK, RacingUITheme.ACCENT_ORANGE, 2, 10, 16, 10)
	)
	left_col.add_child(showcase_badge)

	var badge_vbox := VBoxContainer.new()
	badge_vbox.add_theme_constant_override("separation", 2)
	showcase_badge.add_child(badge_vbox)

	var badge_caption := Label.new()
	badge_caption.text = "VEHÍCULO ACTIVO EN PISTA"
	badge_caption.add_theme_font_size_override("font_size", 11)
	badge_caption.add_theme_color_override("font_color", RacingUITheme.ACCENT_GOLD)
	badge_vbox.add_child(badge_caption)

	var badge_sub := Label.new()
	badge_sub.text = "Modelo deportivo Low Poly · Tracción trasera arcade"
	badge_sub.add_theme_font_size_override("font_size", 14)
	badge_sub.add_theme_color_override("font_color", RacingUITheme.TEXT_PRIMARY)
	badge_vbox.add_child(badge_sub)

	# Right specs & future unlocks panel
	var right_panel := PanelContainer.new()
	right_panel.custom_minimum_size = Vector2(490, 0)
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.add_theme_stylebox_override(
		"panel",
		RacingUITheme.make_panel_style(RacingUITheme.BG_PANEL, RacingUITheme.BORDER_SUBTLE, 2, 12, 22, 18)
	)
	layout.add_child(right_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	right_panel.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)

	var title := Label.new()
	title.text = "GARAJE"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", RacingUITheme.ACCENT_GOLD)
	header.add_child(title)

	_back_button = Button.new()
	_back_button.name = "BackButton"
	_back_button.text = "VOLVER"
	_back_button.custom_minimum_size = Vector2(108, 36)
	RacingUITheme.style_button(_back_button, false)
	RacingUITheme.attach_button_motion(_back_button)
	_back_button.pressed.connect(func() -> void: back_requested.emit())
	header.add_child(_back_button)

	# Wallet strip
	var wallet_panel := PanelContainer.new()
	wallet_panel.add_theme_stylebox_override(
		"panel",
		RacingUITheme.make_badge_style(RacingUITheme.ACCENT_GOLD, 0.14)
	)
	vbox.add_child(wallet_panel)

	var wallet_row := HBoxContainer.new()
	wallet_panel.add_child(wallet_row)

	var wallet_caption := Label.new()
	wallet_caption.text = "SALDO DISPONIBLE"
	wallet_caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wallet_caption.add_theme_font_size_override("font_size", 13)
	wallet_caption.add_theme_color_override("font_color", RacingUITheme.TEXT_SECONDARY)
	wallet_row.add_child(wallet_caption)

	_wallet_label = Label.new()
	_wallet_label.name = "WalletBalanceLabel"
	_wallet_label.add_theme_font_size_override("font_size", 16)
	_wallet_label.add_theme_color_override("font_color", RacingUITheme.ACCENT_GOLD)
	wallet_row.add_child(_wallet_label)

	_vehicle_name_label = Label.new()
	_vehicle_name_label.name = "VehicleNameLabel"
	_vehicle_name_label.add_theme_font_size_override("font_size", 28)
	_vehicle_name_label.add_theme_color_override("font_color", RacingUITheme.TEXT_PRIMARY)
	vbox.add_child(_vehicle_name_label)

	_vehicle_category_label = Label.new()
	_vehicle_category_label.add_theme_font_size_override("font_size", 13)
	_vehicle_category_label.add_theme_color_override("font_color", RacingUITheme.ACCENT_ORANGE_BRIGHT)
	vbox.add_child(_vehicle_category_label)

	_vehicle_desc_label = Label.new()
	_vehicle_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_vehicle_desc_label.add_theme_font_size_override("font_size", 14)
	_vehicle_desc_label.add_theme_color_override("font_color", RacingUITheme.TEXT_SECONDARY)
	vbox.add_child(_vehicle_desc_label)

	var stats_box := VBoxContainer.new()
	stats_box.add_theme_constant_override("separation", 8)
	vbox.add_child(stats_box)

	var speed_row := HBoxContainer.new()
	stats_box.add_child(speed_row)
	var speed_lbl := Label.new()
	speed_lbl.text = "VELOCIDAD MÁXIMA"
	speed_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	speed_lbl.add_theme_font_size_override("font_size", 13)
	speed_row.add_child(speed_lbl)
	_speed_value_label = Label.new()
	_speed_value_label.add_theme_font_size_override("font_size", 14)
	_speed_value_label.add_theme_color_override("font_color", RacingUITheme.ACCENT_GOLD)
	speed_row.add_child(_speed_value_label)

	_speed_bar = _create_stat_bar(stats_box, RacingUITheme.ACCENT_ORANGE)
	_accel_bar = _create_labeled_stat_bar(stats_box, "ACELERACIÓN", Color(0.22, 0.82, 0.96, 1.0))
	_handling_bar = _create_labeled_stat_bar(stats_box, "MANEJO Y DERRAPE", RacingUITheme.STATUS_AVAILABLE)

	var vspacer := Control.new()
	vspacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(vspacer)

	var future_panel := PanelContainer.new()
	future_panel.name = "FutureUnlocksPanel"
	future_panel.add_theme_stylebox_override(
		"panel",
		RacingUITheme.make_panel_style(RacingUITheme.BG_CARD, RacingUITheme.BORDER_SUBTLE, 1, 10, 14, 12)
	)
	vbox.add_child(future_panel)

	var future_vbox := VBoxContainer.new()
	future_vbox.add_theme_constant_override("separation", 4)
	future_panel.add_child(future_vbox)

	var future_title := Label.new()
	future_title.text = "COMPRAS Y DESBLOQUEOS · PRÓXIMAMENTE"
	future_title.add_theme_font_size_override("font_size", 13)
	future_title.add_theme_color_override("font_color", RacingUITheme.STATUS_SOON)
	future_vbox.add_child(future_title)

	var future_desc := Label.new()
	future_desc.text = (
		"La estructura del catálogo de vehículos está preparada para futuras etapas. "
		+ "Tus monedas persistentes se conservan para próximos coches y mejoras."
	)
	future_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	future_desc.add_theme_font_size_override("font_size", 13)
	future_desc.add_theme_color_override("font_color", RacingUITheme.TEXT_SECONDARY)
	future_vbox.add_child(future_desc)


func _create_labeled_stat_bar(parent: VBoxContainer, label_text: String, color: Color) -> ProgressBar:
	var lbl := Label.new()
	lbl.text = label_text
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", RacingUITheme.TEXT_PRIMARY)
	parent.add_child(lbl)
	return _create_stat_bar(parent, color)


func _create_stat_bar(parent: VBoxContainer, color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 14)
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.show_percentage = false
	RacingUITheme.style_progress_bar(bar, color)
	parent.add_child(bar)
	return bar
