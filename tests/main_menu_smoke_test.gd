extends Node

const DEFAULT_WALLET_PATH := "user://racing_3d_wallet.cfg"
const DEFAULT_AUDIO_PATH := "user://racing_3d_audio.cfg"
const DEFAULT_PROFILE_PATH := "user://racing_3d_profile.cfg"

var failures: int = 0
var _wallet_path: String
var _audio_path: String
var _profile_path: String


func _ready() -> void:
	var stamp := "%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	_wallet_path = "user://menu_smoke_wallet_%s.cfg" % stamp
	_audio_path = "user://menu_smoke_audio_%s.cfg" % stamp
	_profile_path = "user://menu_smoke_profile_%s.cfg" % stamp

	CoinBank.set_save_path(_wallet_path)
	AudioSettings.set_save_path(_audio_path)
	PlayerProfile.set_save_path(_profile_path)
	call_deferred("_detach_and_run")


func _detach_and_run() -> void:
	reparent(get_tree().root)
	_run_tests()


func _run_tests() -> void:
	# 1. Main scene config
	_expect(
		String(ProjectSettings.get_setting("application/run/main_scene", ""))
		== "res://scenes/menus/main_menu.tscn",
		"el proyecto inicia en la escena de menú principal"
	)

	# Transition to MainMenu
	await GameFlow.go_to_main_menu("home", true)
	await _wait_frames(3)
	var menu := get_tree().current_scene as MainMenu
	_expect(menu != null, "se carga MainMenu como escena activa")
	if menu == null:
		_finish_tests()
		return

	var menu_music := GameFlow.get_menu_music_player()
	_expect(
		menu_music != null and _count_menu_music_players() == 1,
		"existe exactamente un reproductor de música de menú en GameFlow"
	)

	# 2. All 6 home buttons present and enabled
	_expect(
		menu.get_play_button() != null
		and menu.get_circuits_button() != null
		and menu.get_garage_button() != null
		and menu.get_profile_button() != null
		and menu.get_options_button() != null
		and menu.get_quit_button() != null,
		"el menú principal contiene los 6 botones requeridos"
	)

	# 3. Open & close circuit selector
	menu.get_circuits_button().pressed.emit()
	await _wait_frames(2)
	_expect(
		menu.get_current_section() == MainMenu.SECTION_CIRCUITS,
		"se abre el selector de circuitos"
	)
	var selector := menu.get_circuit_selector_view()
	_expect(selector != null, "CircuitSelectorView está inicializado")

	# 4. Green Valley available
	selector.get_card_button("green_valley").pressed.emit()
	await _wait_frames(1)
	var gv_track := selector.get_selected_track()
	_expect(
		gv_track != null
		and gv_track.is_available
		and not selector.get_race_button().disabled,
		"Green Valley aparece como disponible y habilita iniciar carrera"
	)

	# 5. Neon City & Mountain Rush marked Próximamente & cannot launch
	selector.get_card_button("neon_city").pressed.emit()
	await _wait_frames(1)
	var nc_track := selector.get_selected_track()
	_expect(
		nc_track != null
		and not nc_track.is_available
		and selector.get_race_button().disabled
		and selector.get_race_button().text.contains("PRÓXIMAMENTE"),
		"Neon City aparece como próximamente y bloquea el inicio"
	)

	selector.get_card_button("mountain_rush").pressed.emit()
	await _wait_frames(1)
	var mr_track := selector.get_selected_track()
	_expect(
		mr_track != null
		and not mr_track.is_available
		and selector.get_race_button().disabled
		and selector.get_race_button().text.contains("PRÓXIMAMENTE"),
		"Mountain Rush aparece como próximamente y bloquea el inicio"
	)
	_expect(
		not await GameFlow.launch_track("neon_city", true)
		and not await GameFlow.launch_track("mountain_rush", true),
		"GameFlow rechaza de forma segura lanzar circuitos no implementados"
	)

	# Close circuit selector back to home
	selector.get_back_button().pressed.emit()
	await _wait_frames(2)
	_expect(
		menu.get_current_section() == MainMenu.SECTION_HOME,
		"se puede cerrar el selector de circuitos y volver al menú"
	)

	# Garage check
	menu.get_garage_button().pressed.emit()
	await _wait_frames(2)
	_expect(menu.get_current_section() == MainMenu.SECTION_GARAGE, "se abre el garaje")
	var garage := menu.get_garage_view()
	var vehicle_lbl := garage.find_child("VehicleNameLabel", true, false) as Label
	var wallet_lbl := garage.find_child("WalletBalanceLabel", true, false) as Label
	_expect(
		vehicle_lbl != null and wallet_lbl != null,
		"el garaje muestra el vehículo actual y sus datos"
	)
	_expect(
		vehicle_lbl != null and vehicle_lbl.text == "APEX GT-01",
		"el garaje reutiliza y muestra el vehículo existente (APEX GT-01)"
	)
	garage.get_back_button().pressed.emit()
	await _wait_frames(1)

	# Profile check (before any race: honest empty state)
	menu.get_profile_button().pressed.emit()
	await _wait_frames(2)
	_expect(menu.get_current_section() == MainMenu.SECTION_PROFILE, "se abre el perfil/estadísticas")
	var profile_view := menu.get_profile_view()
	var best_race_lbl := profile_view.find_child("BestRaceMetric", true, false) as Label
	var races_lbl := profile_view.find_child("RacesMetric", true, false) as Label
	_expect(
		races_lbl != null and races_lbl.text == "0"
		and best_race_lbl != null and best_race_lbl.text == "Sin registro",
		"el perfil no inventa estadísticas y muestra estado vacío cuando no hay carreras"
	)
	profile_view.get_back_button().pressed.emit()
	await _wait_frames(1)

	# 12. Options & Audio settings check
	menu.get_options_button().pressed.emit()
	await _wait_frames(2)
	_expect(menu.get_current_section() == MainMenu.SECTION_OPTIONS, "se abre la pantalla de opciones")
	var options_view := menu.get_options_view()
	options_view.get_master_slider().value = 0.65
	options_view.get_music_slider().value = 0.42
	options_view.get_sfx_slider().value = 0.58
	_expect(
		is_equal_approx(AudioSettings.master_volume, 0.65)
		and is_equal_approx(AudioSettings.music_volume, 0.42)
		and is_equal_approx(AudioSettings.sfx_volume, 0.58),
		"las opciones de audio actualizan volumen general, música y efectos"
	)
	options_view.get_mute_button().button_pressed = true
	_expect(
		AudioServer.is_bus_mute(AudioSettings.get_bus_index("Master")),
		"el control de silencio mutea el bus Master desde opciones"
	)
	options_view.get_mute_button().button_pressed = false
	options_view.get_back_button().pressed.emit()
	await _wait_frames(1)

	# 6. Launch Green Valley from Circuit Selector
	menu.get_circuits_button().pressed.emit()
	await _wait_frames(1)
	selector.get_card_button("green_valley").pressed.emit()
	await _wait_frames(1)
	selector.get_race_button().pressed.emit()
	await _wait_frames(4)

	var gv := get_tree().current_scene as Node3D
	_expect(
		gv != null and gv.scene_file_path == "res://scenes/racing/green_valley.tscn",
		"seleccionar Green Valley carga su escena real"
	)
	if gv == null or gv.scene_file_path != "res://scenes/racing/green_valley.tscn":
		_finish_tests()
		return

	_expect(
		not menu_music.playing and _count_menu_music_players() == 1,
		"al entrar a carrera la música de menú se detiene sin duplicar reproductores"
	)

	var race_manager := gv.get_node("RaceManager") as RaceManager
	var coin_field := gv.get_node("CoinField") as CoinField
	var race_hud := gv.get_node("RaceHUD") as RaceHUD
	var race_audio := gv.get_node("RaceAudio") as RaceAudioController
	var player := gv.get_node("PlayerCar") as ArcadeVehicleController
	var rivals: Array[RivalDriver] = []
	for node in get_tree().get_nodes_in_group("ai_rival"):
		if node is RivalDriver:
			rivals.append(node as RivalDriver)

	_expect(
		coin_field.get_spawned_coin_count() == 30 and rivals.size() == 5,
		"Green Valley conserva sus 30 orbes y 5 rivales IA tras cargarse desde el menú"
	)
	_expect(
		race_audio != null and race_audio.music_player.playing,
		"el audio de carrera inicia correctamente en Green Valley"
	)

	# 7 & 8. Complete race, collect 1 orb, verify results & profile update
	race_manager.countdown_duration = 0.05
	race_manager.laps_to_complete = 1
	race_manager._countdown_remaining = 0.05
	await _wait_for_race_state(race_manager, RaceManager.RaceState.RACING)
	player.player_input_enabled = false
	for rival in rivals:
		rival.set_race_enabled(false)

	var pickup := coin_field.get_pickup("green_valley:coin:main_04")
	_expect(pickup != null, "el orbe de Green Valley existe en pista")
	if pickup != null:
		player.global_position = Vector3(pickup.global_position.x, 0.0, pickup.global_position.z)
		player.velocity = Vector3.ZERO
		player.force_update_transform()
		await _wait_physics_frames(4)

	var balance_before_finish := CoinBank.get_balance()
	_expect(balance_before_finish == 3, "el orbe recogido acredita su saldo (3)")
	_expect(
		_finish_all_participants(race_manager, player, rivals),
		"el jugador y los 5 rivales pueden completar la carrera desde el menú"
	)
	await _wait_frames(2)

	_expect(
		race_hud.results_panel.visible
		and race_hud.results_label.text.contains("RESULTADOS")
		and CoinBank.get_balance() == 18,
		"los resultados muestran monedas, bono de meta y saldo persistente (18)"
	)
	_expect(
		PlayerProfile.races_completed == 1 and PlayerProfile.best_lap_time > 0.0,
		"el perfil registra estadísticas reales al completar la carrera"
	)

	# 10. Restart race
	race_hud.restart_button.pressed.emit()
	await _wait_frames(3)
	_expect(
		not race_hud.results_panel.visible
		and race_manager.race_state == RaceManager.RaceState.COUNTDOWN
		and CoinBank.get_balance() == 18,
		"reiniciar carrera desde resultados reinicia el circuito y conserva el saldo"
	)

	# Pause & return to circuit selector
	race_hud.toggle_pause()
	await _wait_frames(1)
	_expect(
		get_tree().paused and race_hud.pause_panel.visible,
		"la pausa funciona durante la carrera"
	)
	race_hud.pause_select_circuit_button.pressed.emit()
	await _wait_frames(4)

	var returned_menu := get_tree().current_scene as MainMenu
	_expect(
		returned_menu != null
		and returned_menu.get_current_section() == MainMenu.SECTION_CIRCUITS,
		"volver a seleccionar circuito desde carrera abre directamente el selector"
	)
	_expect(
		_count_menu_music_players() == 1
		and get_tree().get_nodes_in_group("race_manager").is_empty(),
		"al volver al menú no quedan instancias duplicadas de música ni gestores de carrera"
	)
	_expect(
		CoinBank.get_balance() == 18,
		"el saldo de monedas (18) se conserva al volver al menú"
	)

	# Verify profile view now displays real updated stats
	returned_menu.show_section(MainMenu.SECTION_PROFILE, true)
	await _wait_frames(1)
	var updated_races := returned_menu.get_profile_view().find_child("RacesMetric", true, false) as Label
	var updated_coins := returned_menu.get_profile_view().find_child("CoinsMetric", true, false) as Label
	_expect(
		updated_races != null and updated_races.text == "1"
		and updated_coins != null and updated_coins.text == "018",
		"la pantalla de perfil refleja el saldo y carreras reales completadas"
	)

	# Launch again via JUGAR and return to Home
	returned_menu.show_section(MainMenu.SECTION_HOME, true)
	returned_menu.get_play_button().pressed.emit()
	await _wait_frames(4)
	var second_gv := get_tree().current_scene as Node3D
	_expect(
		second_gv != null and second_gv.scene_file_path == "res://scenes/racing/green_valley.tscn",
		"el botón JUGAR del menú principal inicia Green Valley"
	)
	var second_hud := second_gv.get_node("RaceHUD") as RaceHUD
	second_hud.pause_main_menu_button.pressed.emit()
	await _wait_frames(4)
	var final_menu := get_tree().current_scene as MainMenu
	_expect(
		final_menu != null
		and final_menu.get_current_section() == MainMenu.SECTION_HOME
		and _count_menu_music_players() == 1,
		"volver al menú principal funciona y mantiene una única instancia de música"
	)

	_finish_tests()


func _count_menu_music_players() -> int:
	var count := 0
	for child in GameFlow.get_children():
		if child is AudioStreamPlayer and child.name == "MenuMusicPlayer":
			count += 1
	return count


func _finish_all_participants(
	race_manager: RaceManager,
	player: ArcadeVehicleController,
	rivals: Array[RivalDriver]
) -> bool:
	var vehicles: Array[ArcadeVehicleController] = [player]
	for rival in rivals:
		vehicles.append(rival.car)
	for vehicle in vehicles:
		var guard := 0
		while not bool(race_manager.get_participant_state(vehicle).get("finished", false)):
			var cp := race_manager.get_expected_checkpoint(vehicle)
			if cp < 0:
				return false
			vehicle.global_position = race_manager.get_checkpoint_position(cp)
			vehicle.velocity = race_manager.get_checkpoint_tangent(cp) * 15.0
			vehicle.force_update_transform()
			if not race_manager.register_checkpoint(vehicle, cp):
				return false
			guard += 1
			if guard > race_manager.route.get_waypoint_count() + 1:
				return false
	return race_manager.race_state == RaceManager.RaceState.FINISHED


func _wait_for_race_state(race_manager: RaceManager, expected: int) -> bool:
	for _frame in range(180):
		if race_manager.race_state == expected:
			return true
		await get_tree().physics_frame
	return race_manager.race_state == expected


func _wait_frames(count: int) -> void:
	for _i in range(count):
		await get_tree().process_frame


func _wait_physics_frames(count: int) -> void:
	for _i in range(count):
		await get_tree().physics_frame


func _expect(condition: bool, description: String) -> void:
	if condition:
		print("PASS: ", description)
	else:
		failures += 1
		printerr("FAIL: ", description)


func _finish_tests() -> void:
	GameFlow.stop_menu_music()
	CoinBank.set_save_path(DEFAULT_WALLET_PATH)
	AudioSettings.set_save_path(DEFAULT_AUDIO_PATH)
	PlayerProfile.set_save_path(DEFAULT_PROFILE_PATH)
	for temp_path in [_wallet_path, _audio_path, _profile_path]:
		var abs_path := ProjectSettings.globalize_path(temp_path)
		if FileAccess.file_exists(abs_path):
			DirAccess.remove_absolute(abs_path)

	if failures == 0:
		print("MAIN_MENU_SMOKE_TEST: todas las pruebas pasaron.")
		queue_free()
		get_tree().quit(0)
	else:
		printerr("MAIN_MENU_SMOKE_TEST: %d prueba(s) fallaron." % failures)
		queue_free()
		get_tree().quit(1)
