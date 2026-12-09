extends Node
class_name GameFlowService

signal transition_started(target_scene: String)
signal transition_finished(target_scene: String)

const MAIN_MENU_SCENE := "res://scenes/menus/main_menu.tscn"
const MENU_MUSIC_PATH := "res://assets/audio/menu_music.wav"
const UI_SELECT_SFX_PATH := "res://assets/audio/ui_select.wav"

var pending_menu_section: String = "home"
var transition_duration: float = 0.2

var _is_transitioning: bool = false
var _transition_layer: CanvasLayer
var _fade_rect: ColorRect
var _menu_music_player: AudioStreamPlayer
var _ui_sfx_player: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_transition_overlay()
	_build_menu_audio_players()


func _build_transition_overlay() -> void:
	_transition_layer = CanvasLayer.new()
	_transition_layer.name = "TransitionLayer"
	_transition_layer.layer = 100
	add_child(_transition_layer)

	_fade_rect = ColorRect.new()
	_fade_rect.name = "FadeRect"
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.03, 0.05, 0.09, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.visible = false
	_transition_layer.add_child(_fade_rect)


func _build_menu_audio_players() -> void:
	_menu_music_player = AudioStreamPlayer.new()
	_menu_music_player.name = "MenuMusicPlayer"
	_menu_music_player.bus = AudioSettingsService.MUSIC_BUS
	_menu_music_player.volume_db = -10.0
	add_child(_menu_music_player)

	if ResourceLoader.exists(MENU_MUSIC_PATH):
		var stream := ResourceLoader.load(MENU_MUSIC_PATH) as AudioStream
		if stream is AudioStreamWAV:
			var wav := stream as AudioStreamWAV
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			var bytes_per_sample := 2 if wav.format == AudioStreamWAV.FORMAT_16_BITS else 1
			var channels := 2 if wav.stereo else 1
			wav.loop_end = int(wav.data.size() / (bytes_per_sample * channels))
		_menu_music_player.stream = stream

	_ui_sfx_player = AudioStreamPlayer.new()
	_ui_sfx_player.name = "UISfxPlayer"
	_ui_sfx_player.bus = AudioSettingsService.SFX_BUS
	_ui_sfx_player.volume_db = -6.0
	add_child(_ui_sfx_player)

	if ResourceLoader.exists(UI_SELECT_SFX_PATH):
		_ui_sfx_player.stream = ResourceLoader.load(UI_SELECT_SFX_PATH) as AudioStream


func ensure_menu_music_playing() -> void:
	if _menu_music_player == null or _menu_music_player.stream == null:
		return
	if not _menu_music_player.playing:
		_menu_music_player.play()


func stop_menu_music() -> void:
	if _menu_music_player != null and _menu_music_player.playing:
		_menu_music_player.stop()


func play_ui_select() -> void:
	if _ui_sfx_player != null and _ui_sfx_player.stream != null:
		_ui_sfx_player.play()


func get_menu_music_player() -> AudioStreamPlayer:
	return _menu_music_player


func is_transitioning() -> bool:
	return _is_transitioning


func launch_track(track_id: String, immediate: bool = false) -> bool:
	var track := TrackCatalog.get_track_by_id(track_id)
	if track == null or not track.is_available:
		push_warning("Circuito no disponible para iniciar: %s" % track_id)
		return false
	if track.scene_path.is_empty() or not ResourceLoader.exists(track.scene_path):
		push_warning("Escena de circuito inexistente: %s" % track.scene_path)
		return false

	PlayerProfile.set_selected_track(track.id)
	stop_menu_music()
	await change_scene_to_file(track.scene_path, immediate)
	return true


func go_to_main_menu(section: String = "home", immediate: bool = false) -> void:
	pending_menu_section = section
	await change_scene_to_file(MAIN_MENU_SCENE, immediate)


func consume_pending_menu_section() -> String:
	var section := pending_menu_section
	pending_menu_section = "home"
	return section


func change_scene_to_file(scene_path: String, immediate: bool = false) -> void:
	if _is_transitioning:
		return
	if not ResourceLoader.exists(scene_path):
		push_error("No se encontró la escena solicitada: %s" % scene_path)
		return

	_is_transitioning = true
	transition_started.emit(scene_path)
	get_tree().paused = false

	var use_instant := immediate or DisplayServer.get_name() == "headless"
	if not use_instant:
		_fade_rect.visible = true
		_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
		var fade_out := create_tween()
		fade_out.tween_property(_fade_rect, "color:a", 1.0, transition_duration)
		await fade_out.finished

	var error := get_tree().change_scene_to_file(scene_path)
	if error != OK:
		push_error("Error al cambiar a la escena %s (código %d)." % [scene_path, error])
		_fade_rect.color.a = 0.0
		_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fade_rect.visible = false
		_is_transitioning = false
		return

	await get_tree().process_frame

	if not use_instant:
		var fade_in := create_tween()
		fade_in.tween_property(_fade_rect, "color:a", 0.0, transition_duration)
		await fade_in.finished
		_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fade_rect.visible = false

	_is_transitioning = false
	transition_finished.emit(scene_path)
