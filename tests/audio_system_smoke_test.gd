extends Node

const DEFAULT_SAVE_PATH := "user://racing_3d_audio.cfg"

var failures: int = 0
var race_audio: RaceAudioController
var race_manager: RaceManager
var race_hud
var player: ArcadeVehicleController
var audio_panel: AudioSettingsPanel
var _test_save_path: String


func _ready() -> void:
	race_audio = get_node("RaceTestTrack/RaceAudio") as RaceAudioController
	race_manager = get_node("RaceTestTrack/RaceManager") as RaceManager
	race_manager.countdown_duration = 10.0
	race_hud = get_node("RaceTestTrack/RaceHUD")
	player = get_node(
		"RaceTestTrack/AITestTrack/VehicleTestTrack/PlayerCar"
	) as ArcadeVehicleController
	audio_panel = get_node("RaceTestTrack/AudioSettingsPanel") as AudioSettingsPanel
	_test_save_path = (
		"user://audio_system_smoke_%d_%d.cfg"
		% [OS.get_process_id(), Time.get_ticks_usec()]
	)
	AudioSettings.set_save_path(_test_save_path)
	call_deferred("_run_tests")


func _run_tests() -> void:
	await _wait_physics_frames(1)
	_expect(
		AudioSettings.get_bus_index("Master") >= 0
		and AudioSettings.get_bus_index("Music") >= 0
		and AudioSettings.get_bus_index("SFX") >= 0,
		"se inicializan buses independientes Master, Music y SFX"
	)
	_expect(
		await _wait_for_playback(race_audio.countdown_player, true, 30),
		"RaceManager inicia automáticamente los avisos de cuenta regresiva"
	)
	_expect(
		race_audio.music_player.stream != null
		and race_audio.engine_player.stream is AudioStreamWAV
		and race_audio.brake_player.stream is AudioStreamWAV
		and race_audio.drift_player.stream is AudioStreamWAV
		and race_audio.coin_player.stream is AudioStreamWAV,
		"los buses reciben clips WAV originales y no referencias vacías"
	)
	var all_audio_samples_present := true
	for player_node in [
		race_audio.music_player,
		race_audio.engine_player,
		race_audio.brake_player,
		race_audio.drift_player,
		race_audio.coin_player,
		race_audio.countdown_player,
		race_audio.go_player,
		race_audio.finish_player,
		race_audio.victory_player,
	]:
		var wav := _get_player_stream(player_node)
		if wav == null or wav.data.is_empty():
			all_audio_samples_present = false
	_expect(
		all_audio_samples_present,
		"cada recurso de audio contiene muestras WAV reales"
	)
	_expect(
		(race_audio.engine_player.stream as AudioStreamWAV).loop_mode
		== AudioStreamWAV.LOOP_FORWARD
		and (race_audio.music_player.stream as AudioStreamWAV).loop_mode
		== AudioStreamWAV.LOOP_FORWARD,
		"el motor y la música tienen bucles continuos"
	)
	var optional_player := AudioStreamPlayer.new()
	add_child(optional_player)
	race_audio._load_player_stream(
		optional_player,
		"res://assets/audio/optional_future_menu_music.wav"
	)
	_expect(
		not race_audio._player_has_stream(optional_player)
		and not race_audio._play_if_available(optional_player),
		"un recurso opcional ausente no causa errores ni reproducción inválida"
	)
	optional_player.queue_free()
	_expect(
		race_audio.music_player.playing
		and race_audio.engine_player.playing
		and race_audio.engine_start_count == 1,
		"música y un solo motor comienzan al cargar la carrera"
	)
	var audio_button_rect := audio_panel.toggle_button.get_global_rect()
	var viewport_rect := get_viewport().get_visible_rect()
	var headless_small_viewport := viewport_rect.size.x < 640.0
	_expect(
		audio_panel.toggle_button.visible
		and (
			headless_small_viewport
			or viewport_rect.intersects(audio_button_rect)
		),
		"el botón de audio está dentro del área visible del HUD"
	)

	audio_panel.toggle_button.pressed.emit()
	_expect(audio_panel.settings_panel.visible, "el botón AUDIO muestra controles de volumen")
	audio_panel.music_slider.value = 0.37
	audio_panel.sfx_slider.value = 0.44
	_expect(
		is_equal_approx(
			AudioServer.get_bus_volume_db(AudioSettings.get_bus_index("Music")),
			linear_to_db(0.37)
		)
		and is_equal_approx(
			AudioServer.get_bus_volume_db(AudioSettings.get_bus_index("SFX")),
			linear_to_db(0.44)
		),
		"los sliders cambian el volumen de cada bus por separado"
	)
	AudioSettings.set_save_path(_test_save_path)
	_expect(
		is_equal_approx(AudioSettings.music_volume, 0.37)
		and is_equal_approx(AudioSettings.sfx_volume, 0.44),
		"los volúmenes elegidos se conservan al recargar la configuración"
	)
	audio_panel.mute_button.button_pressed = true
	_expect(
		AudioServer.is_bus_mute(AudioSettings.get_bus_index("Master")),
		"el control SILENCIO mutea el bus Master"
	)
	audio_panel.mute_button.button_pressed = false

	var mute_event := InputEventKey.new()
	mute_event.physical_keycode = KEY_M
	mute_event.pressed = true
	_expect(
		InputMap.event_is_action(mute_event, "toggle_audio_mute"),
		"M conserva su asignación física al silencio"
	)
	audio_panel._unhandled_input(mute_event)
	_expect(AudioSettings.muted, "M activa el silencio de audio")
	var mute_release := InputEventKey.new()
	mute_release.physical_keycode = KEY_M
	mute_release.pressed = false
	audio_panel._unhandled_input(mute_release)
	_expect(AudioSettings.muted, "soltar M no alterna el silencio accidentalmente")
	var unmute_event := InputEventKey.new()
	unmute_event.physical_keycode = KEY_M
	unmute_event.pressed = true
	audio_panel._unhandled_input(unmute_event)
	_expect(not AudioSettings.muted, "una segunda pulsación de M vuelve a habilitar audio")
	var unmute_release := InputEventKey.new()
	unmute_release.physical_keycode = KEY_M
	unmute_release.pressed = false
	audio_panel._unhandled_input(unmute_release)

	race_audio.play_countdown_tick()
	_expect(race_audio.countdown_player.playing, "se reproduce el aviso de cuenta regresiva")
	race_audio.play_race_go()
	_expect(race_audio.go_player.playing, "se reproduce el aviso de salida")
	race_audio.play_coin_pickup_at(player.global_position)
	_expect(race_audio.coin_player.playing, "se reproduce el efecto de recoger monedas")
	race_audio.play_race_finish()
	_expect(race_audio.finish_player.playing, "se reproduce el sonido de finalización")
	race_audio.play_victory()
	_expect(race_audio.victory_player.playing, "se reproduce el sonido de victoria")

	player.player_input_enabled = false
	player.global_position = Vector3(6.0, 0.0, 30.0)
	player.velocity = -player.global_basis.z * 12.0
	player.forward_speed = 12.0
	player.set_drive_command(0.0, 1.0, 0.0)
	_expect(
		await _wait_for_playback(race_audio.brake_player, true, 30),
		"el frenado dispara su efecto 3D"
	)
	player.set_drive_command(0.0, 0.0, 0.8, true)
	_expect(
		await _wait_for_playback(race_audio.drift_player, true, 30),
		"el freno de mano inicia el sonido de derrape"
	)
	player.set_drive_command(0.0, 0.0, 0.0)
	_expect(
		await _wait_for_playback(race_audio.drift_player, false, 30),
		"el sonido de derrape se detiene al soltarlo"
	)

	var idle_pitch := race_audio.last_engine_pitch
	var idle_engine_volume := race_audio.last_engine_volume_db
	player.velocity = -player.global_basis.z * 18.0
	player.forward_speed = 18.0
	player.set_drive_command(1.0, 0.0, 0.0)
	await _wait_physics_frames(12)
	_expect(
		race_audio.last_engine_pitch > idle_pitch
		and race_audio.last_engine_volume_db > idle_engine_volume
		and race_audio.engine_player.playing
		and race_audio.engine_start_count == 1,
		"el tono del motor sigue velocidad/aceleración sin duplicar instancias"
	)
	player.set_drive_command(0.0, 0.0, 0.0)

	await _finish_tests()


func _wait_physics_frames(frame_count: int) -> void:
	for _frame in range(frame_count):
		await get_tree().physics_frame


func _wait_for_playback(player_node: Node, expected: bool, frame_limit: int) -> bool:
	for _frame in range(frame_limit):
		var currently_playing := bool(player_node.get("playing"))
		if currently_playing == expected:
			return true
		await get_tree().physics_frame
	return bool(player_node.get("playing")) == expected


func _get_player_stream(player_node: Node) -> AudioStreamWAV:
	if player_node is AudioStreamPlayer:
		return (player_node as AudioStreamPlayer).stream as AudioStreamWAV
	if player_node is AudioStreamPlayer3D:
		return (player_node as AudioStreamPlayer3D).stream as AudioStreamWAV
	return null


func _expect(condition: bool, description: String) -> void:
	if condition:
		print("PASS: ", description)
	else:
		failures += 1
		printerr("FAIL: ", description)


func _finish_tests() -> void:
	player.set_drive_command(0.0, 0.0, 0.0)
	for player_node in [
		race_audio.music_player,
		race_audio.engine_player,
		race_audio.brake_player,
		race_audio.drift_player,
		race_audio.coin_player,
		race_audio.countdown_player,
		race_audio.go_player,
		race_audio.finish_player,
		race_audio.victory_player,
	]:
		player_node.stop()
		if player_node is AudioStreamPlayer:
			(player_node as AudioStreamPlayer).stream = null
		elif player_node is AudioStreamPlayer3D:
			(player_node as AudioStreamPlayer3D).stream = null
	race_audio.queue_free()
	audio_panel.queue_free()
	await _wait_physics_frames(20)
	AudioSettings.set_save_path(DEFAULT_SAVE_PATH)
	var absolute_test_path := ProjectSettings.globalize_path(_test_save_path)
	if FileAccess.file_exists(absolute_test_path):
		DirAccess.remove_absolute(absolute_test_path)
	if failures == 0:
		print("AUDIO_SYSTEM_SMOKE_TEST: todas las pruebas pasaron.")
		if OS.get_cmdline_user_args().has("--hold-audio"):
			audio_panel.settings_panel.visible = true
			print("AUDIO_SYSTEM_SMOKE_TEST: controles de audio mantenidos para inspección.")
			return
		get_tree().quit(0)
	else:
		printerr("AUDIO_SYSTEM_SMOKE_TEST: %d prueba(s) fallaron." % failures)
		get_tree().quit(1)
