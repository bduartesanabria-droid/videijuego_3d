extends MarginContainer
class_name OptionsView

signal back_requested

var _master_slider: HSlider
var _master_value: Label
var _music_slider: HSlider
var _music_value: Label
var _sfx_slider: HSlider
var _sfx_value: Label
var _mute_button: Button
var _back_button: Button


func _ready() -> void:
	_build_ui()
	_sync_from_audio_settings()
	AudioSettings.settings_changed.connect(_on_audio_settings_changed)
	AudioSettings.master_volume_changed.connect(_on_master_volume_changed)


func get_master_slider() -> HSlider:
	return _master_slider


func get_music_slider() -> HSlider:
	return _music_slider


func get_sfx_slider() -> HSlider:
	return _sfx_slider


func get_mute_button() -> Button:
	return _mute_button


func get_back_button() -> Button:
	return _back_button


func _sync_from_audio_settings() -> void:
	_master_slider.set_value_no_signal(AudioSettings.master_volume)
	_music_slider.set_value_no_signal(AudioSettings.music_volume)
	_sfx_slider.set_value_no_signal(AudioSettings.sfx_volume)
	_mute_button.set_pressed_no_signal(AudioSettings.muted)
	_update_labels()


func _on_audio_settings_changed(_m: float, _s: float, _muted: bool) -> void:
	_sync_from_audio_settings()


func _on_master_volume_changed(_val: float) -> void:
	_sync_from_audio_settings()


func _update_labels() -> void:
	_master_value.text = "%d%%" % roundi(AudioSettings.master_volume * 100.0)
	_music_value.text = "%d%%" % roundi(AudioSettings.music_volume * 100.0)
	_sfx_value.text = "%d%%" % roundi(AudioSettings.sfx_volume * 100.0)
	_mute_button.text = "AUDIO DESACTIVADO (M)" if AudioSettings.muted else "AUDIO ACTIVADO (M)"
	RacingUITheme.style_button(
		_mute_button,
		not AudioSettings.muted,
		RacingUITheme.STATUS_AVAILABLE if not AudioSettings.muted else RacingUITheme.ACCENT_ORANGE
	)


func _build_ui() -> void:
	add_theme_constant_override("margin_left", 24)
	add_theme_constant_override("margin_right", 24)
	add_theme_constant_override("margin_top", 8)
	add_theme_constant_override("margin_bottom", 12)

	var center := CenterContainer.new()
	add_child(center)

	var outer := PanelContainer.new()
	outer.custom_minimum_size = Vector2(1020, 490)
	outer.add_theme_stylebox_override(
		"panel",
		RacingUITheme.make_panel_style(RacingUITheme.BG_PANEL, RacingUITheme.BORDER_SUBTLE, 2, 14, 24, 20)
	)
	center.add_child(outer)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 16)
	outer.add_child(root_vbox)

	var header := HBoxContainer.new()
	root_vbox.add_child(header)

	var title := Label.new()
	title.text = "OPCIONES Y CONTROLES"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", RacingUITheme.ACCENT_GOLD)
	header.add_child(title)

	_back_button = Button.new()
	_back_button.name = "BackButton"
	_back_button.text = "VOLVER"
	_back_button.custom_minimum_size = Vector2(120, 40)
	RacingUITheme.style_button(_back_button, false)
	RacingUITheme.attach_button_motion(_back_button)
	_back_button.pressed.connect(func() -> void: back_requested.emit())
	header.add_child(_back_button)

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 20)
	root_vbox.add_child(cols)

	# Left: Audio
	var audio_card := PanelContainer.new()
	audio_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	audio_card.add_theme_stylebox_override(
		"panel",
		RacingUITheme.make_panel_style(RacingUITheme.BG_CARD, RacingUITheme.BORDER_SUBTLE, 1, 10, 18, 16)
	)
	cols.add_child(audio_card)

	var audio_vbox := VBoxContainer.new()
	audio_vbox.add_theme_constant_override("separation", 12)
	audio_card.add_child(audio_vbox)

	var audio_title := Label.new()
	audio_title.text = "CONFIGURACIÓN DE AUDIO"
	audio_title.add_theme_font_size_override("font_size", 18)
	audio_title.add_theme_color_override("font_color", RacingUITheme.ACCENT_ORANGE_BRIGHT)
	audio_vbox.add_child(audio_title)

	var master_pair := _create_slider_row(audio_vbox, "VOLUMEN GENERAL", "MasterSlider")
	_master_slider = master_pair[0] as HSlider
	_master_value = master_pair[1] as Label
	_master_slider.value_changed.connect(AudioSettings.set_master_volume)

	var music_pair := _create_slider_row(audio_vbox, "MÚSICA", "MusicSlider")
	_music_slider = music_pair[0] as HSlider
	_music_value = music_pair[1] as Label
	_music_slider.value_changed.connect(AudioSettings.set_music_volume)

	var sfx_pair := _create_slider_row(audio_vbox, "EFECTOS DE SONIDO (SFX)", "SFXSlider")
	_sfx_slider = sfx_pair[0] as HSlider
	_sfx_value = sfx_pair[1] as Label
	_sfx_slider.value_changed.connect(AudioSettings.set_sfx_volume)

	var audio_spacer := Control.new()
	audio_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	audio_vbox.add_child(audio_spacer)

	_mute_button = Button.new()
	_mute_button.name = "MuteToggleButton"
	_mute_button.toggle_mode = true
	_mute_button.custom_minimum_size = Vector2(0, 44)
	RacingUITheme.attach_button_motion(_mute_button)
	_mute_button.toggled.connect(AudioSettings.set_muted)
	audio_vbox.add_child(_mute_button)

	# Right: Controls reference
	var controls_card := PanelContainer.new()
	controls_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls_card.add_theme_stylebox_override(
		"panel",
		RacingUITheme.make_panel_style(RacingUITheme.BG_CARD, RacingUITheme.BORDER_SUBTLE, 1, 10, 18, 16)
	)
	cols.add_child(controls_card)

	var ctrl_vbox := VBoxContainer.new()
	ctrl_vbox.add_theme_constant_override("separation", 8)
	controls_card.add_child(ctrl_vbox)

	var ctrl_title := Label.new()
	ctrl_title.text = "CONTROLES DE CONDUCCIÓN"
	ctrl_title.add_theme_font_size_override("font_size", 18)
	ctrl_title.add_theme_color_override("font_color", RacingUITheme.ACCENT_ORANGE_BRIGHT)
	ctrl_vbox.add_child(ctrl_title)

	var bindings := [
		["W / Flecha arriba", "Acelerar"],
		["S / Flecha abajo", "Frenar y marcha atrás"],
		["A / Flecha izquierda", "Girar a la izquierda"],
		["D / Flecha derecha", "Girar a la derecha"],
		["Espacio", "Freno de mano y derrape"],
		["C", "Cambiar cámara (3.ª / 1.ª persona)"],
		["R", "Recolocar vehículo en pista"],
		["M", "Alternar silencio global"],
		["Esc", "Pausar / Volver en menús"],
	]
	for entry in bindings:
		var row := HBoxContainer.new()
		ctrl_vbox.add_child(row)

		var key_lbl := Label.new()
		key_lbl.text = entry[0]
		key_lbl.custom_minimum_size = Vector2(210, 0)
		key_lbl.add_theme_font_size_override("font_size", 14)
		key_lbl.add_theme_color_override("font_color", RacingUITheme.ACCENT_GOLD)
		row.add_child(key_lbl)

		var action_lbl := Label.new()
		action_lbl.text = entry[1]
		action_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		action_lbl.add_theme_font_size_override("font_size", 14)
		action_lbl.add_theme_color_override("font_color", RacingUITheme.TEXT_PRIMARY)
		row.add_child(action_lbl)


func _create_slider_row(parent: VBoxContainer, label_text: String, slider_name: String) -> Array:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	parent.add_child(box)

	var header := HBoxContainer.new()
	box.add_child(header)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", RacingUITheme.TEXT_PRIMARY)
	header.add_child(lbl)

	var val_lbl := Label.new()
	val_lbl.add_theme_font_size_override("font_size", 14)
	val_lbl.add_theme_color_override("font_color", RacingUITheme.ACCENT_GOLD)
	header.add_child(val_lbl)

	var slider := HSlider.new()
	slider.name = slider_name
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.01
	slider.custom_minimum_size = Vector2(0, 24)
	box.add_child(slider)

	return [slider, val_lbl]
