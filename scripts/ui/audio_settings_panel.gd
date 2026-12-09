extends CanvasLayer
class_name AudioSettingsPanel

@onready var toggle_button: Button = $Root/ToggleButton
@onready var settings_panel: PanelContainer = $Root/SettingsPanel
@onready var music_slider: HSlider = $Root/SettingsPanel/Rows/MusicSlider
@onready var sfx_slider: HSlider = $Root/SettingsPanel/Rows/SFXSlider
@onready var mute_button: Button = $Root/SettingsPanel/Rows/MuteButton
@onready var root_control: Control = $Root


func _ready() -> void:
	root_control.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	root_control.position = Vector2.ZERO
	root_control.size = get_viewport().get_visible_rect().size
	_layout_audio_controls()
	get_viewport().size_changed.connect(_resize_root)
	toggle_button.pressed.connect(_on_toggle_pressed)
	music_slider.value_changed.connect(AudioSettings.set_music_volume)
	sfx_slider.value_changed.connect(AudioSettings.set_sfx_volume)
	mute_button.toggled.connect(AudioSettings.set_muted)
	AudioSettings.settings_changed.connect(_refresh_controls)
	_refresh_controls(AudioSettings.music_volume, AudioSettings.sfx_volume, AudioSettings.muted)
	RacingUITheme.style_button(toggle_button, false)
	RacingUITheme.style_button(mute_button, false)
	RacingUITheme.attach_button_motion(toggle_button)
	RacingUITheme.attach_button_motion(mute_button)


func _resize_root() -> void:
	root_control.size = get_viewport().get_visible_rect().size
	_layout_audio_controls()


func _layout_audio_controls() -> void:
	var available_width := root_control.size.x
	var screen_width := DisplayServer.screen_get_size().x
	if screen_width > 0.0:
		available_width = minf(available_width, float(screen_width))
	var right_edge := minf(maxf(available_width - 18.0, 158.0), 1008.0)

	toggle_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	toggle_button.position = Vector2(right_edge - 140.0, 18.0)
	toggle_button.size = Vector2(140.0, 38.0)
	settings_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	settings_panel.position = Vector2(maxf(18.0, right_edge - 274.0), 64.0)
	settings_panel.size = Vector2(274.0, 188.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_audio_mute") and not event.is_echo():
		AudioSettings.toggle_mute()
		get_viewport().set_input_as_handled()


func _on_toggle_pressed() -> void:
	settings_panel.visible = not settings_panel.visible


func _refresh_controls(music_volume: float, sfx_volume: float, muted: bool) -> void:
	music_slider.set_value_no_signal(music_volume)
	sfx_slider.set_value_no_signal(sfx_volume)
	mute_button.set_pressed_no_signal(muted)
	mute_button.text = "SILENCIO: SÍ" if muted else "SILENCIO: NO"
	toggle_button.text = "AUDIO (M)" if not muted else "AUDIO SILENCIADO"
