extends Node

var failures: int = 0
var race_manager: RaceManager
var race_hud
var player: ArcadeVehicleController
var ai_drivers: Array[RivalDriver] = []
var _phase: int = 0
var _phase_frame: int = 0
var _phase_duration: int = 0
var _countdown_start_position: Vector3


func _ready() -> void:
	race_manager = get_node("RaceTestTrack/RaceManager") as RaceManager
	race_hud = get_node("RaceTestTrack/RaceHUD")
	race_manager.coin_collection_enabled = false
	race_manager.completion_bonus_coins = 0
	player = get_node(
		"RaceTestTrack/AITestTrack/VehicleTestTrack/PlayerCar"
	) as ArcadeVehicleController
	ai_drivers.clear()
	for node in get_tree().get_nodes_in_group("ai_rival"):
		if node is RivalDriver:
			ai_drivers.append(node as RivalDriver)
	ai_drivers.sort_custom(
		func(first: RivalDriver, second: RivalDriver) -> bool:
			return first.name < second.name
	)
	_begin_phase(0, 5)
	print("RACE_SMOKE_TEST: iniciado.")


func _physics_process(_delta: float) -> void:
	_phase_frame += 1
	if _phase_frame >= _phase_duration:
		_advance_test()


func _advance_test() -> void:
	match _phase:
		0:
			_countdown_start_position = player.global_position
			_expect(
				race_manager.race_state == RaceManager.RaceState.COUNTDOWN,
				"la carrera comienza en estado de cuenta regresiva"
			)
			_expect(
				race_manager.countdown_text == "3",
				"el HUD muestra la cuenta regresiva inicial"
			)
			_expect(
				race_manager.get_player_position() == 1,
				"la posición de salida sigue la parrilla inicial"
			)
			_expect(
				not player.player_input_enabled
				and _all_ai_drivers_disabled(),
				"los vehículos permanecen bloqueados antes de la salida"
			)
			_send_key(KEY_W, true)
			_begin_phase(1, 30)
		1:
			_send_key(KEY_W, false)
			_expect(
				player.global_position.distance_to(_countdown_start_position) < 0.4,
				"W no mueve al jugador durante la cuenta regresiva"
			)
			_begin_phase(2, 155)
		2:
			_expect(
				race_manager.race_state == RaceManager.RaceState.RACING,
				"la carrera comienza tras el conteo"
			)
			_expect(race_manager.countdown_text == "¡YA!", "el HUD muestra la salida")
			_expect(
				player.player_input_enabled and _all_ai_drivers_enabled(),
				"se liberan el jugador y los cinco rivales con la salida"
			)
			_expect(
				race_manager.participant_states.size() == 6,
				"la clasificación contiene seis participantes"
			)
			player.player_input_enabled = false
			for driver in ai_drivers:
				driver.set_race_enabled(false)

			var skipped_checkpoint := 2
			player.global_position = race_manager.get_checkpoint_position(skipped_checkpoint)
			player.velocity = race_manager.get_checkpoint_tangent(skipped_checkpoint) * 12.0
			player.force_update_transform()
			_expect(
				not race_manager.register_checkpoint(player, skipped_checkpoint),
				"un checkpoint adelantado no valida una vuelta"
			)
			_expect(
				race_manager.get_completed_laps(player) == 0,
				"un checkpoint saltado no incrementa vueltas"
			)

			# Cross checkpoint 1 through its Area3D gate, rather than a helper call.
			var first_checkpoint := 1
			var first_position := race_manager.get_checkpoint_position(first_checkpoint)
			var first_tangent := race_manager.get_checkpoint_tangent(first_checkpoint)
			player.velocity = Vector3.ZERO
			player.global_position = first_position - first_tangent * 6.0
			player.force_update_transform()
			_begin_phase(3, 3)
		3:
			var first_position := race_manager.get_checkpoint_position(1)
			var first_tangent := race_manager.get_checkpoint_tangent(1)
			player.global_position = first_position + first_tangent * 0.1
			player.velocity = first_tangent * 12.0
			player.force_update_transform()
			_begin_phase(4, 5)
		4:
			_expect(
				race_manager.race_time > 0.0,
				"el cronómetro avanza durante la carrera"
			)
			_expect(
				race_manager.get_expected_checkpoint(player) == 2,
				"el checkpoint físico registra el paso correcto"
			)
			var next_checkpoint := race_manager.get_expected_checkpoint(player)
			var skipped_next := race_manager.route.next_index(next_checkpoint)
			player.global_position = race_manager.get_checkpoint_position(skipped_next)
			player.velocity = race_manager.get_checkpoint_tangent(skipped_next) * 12.0
			_expect(
				not race_manager.register_checkpoint(player, skipped_next),
				"no se permite saltar sectores intermedios"
			)
			var distant_rival := ai_drivers[0].car
			distant_rival.global_position = race_manager.get_checkpoint_position(10)
			distant_rival.velocity = Vector3.ZERO
			distant_rival.force_update_transform()
			_expect(
				race_manager.get_player_position() == 1,
				"la posición depende del progreso validado, no de la distancia física"
			)
			_expect(
				_complete_remaining_laps(player),
				"el jugador completa todas las vueltas con la secuencia correcta"
			)
			_expect(
				bool(race_manager.get_player_state()["finished"]),
				"se registra el final del jugador"
			)
			_expect(
				float(race_manager.get_player_state()["last_lap_time"]) > 0.0
				and float(race_manager.get_player_state()["best_lap_time"]) > 0.0,
				"se calculan tiempo de vuelta y mejor vuelta"
			)
			_expect(
				race_manager.race_state == RaceManager.RaceState.RACING,
				"los resultados esperan a que terminen los cinco rivales"
			)
			_expect(
				race_manager.get_player_position() == 1,
				"la clasificación ordena el progreso de circuito"
			)

			var rival_completion_ok := true
			for driver in ai_drivers:
				rival_completion_ok = (
					_complete_remaining_laps(driver.car)
					and rival_completion_ok
				)
			_expect(
				rival_completion_ok,
				"los cinco rivales completan el mismo número de vueltas"
			)
			_begin_phase(5, 3)
		5:
			var finish_flags := PackedStringArray()
			for participant_state in race_manager.participant_states:
				finish_flags.append(str(participant_state["finished"]))
			print(
				"RACE_SMOKE_TEST: final state=",
				race_manager.race_state,
				" race_finished=",
				race_manager.race_finished,
				" participants=",
				finish_flags
			)
			_expect(
				race_manager.race_state == RaceManager.RaceState.FINISHED
				and race_manager.race_finished,
				"la carrera finaliza cuando termina todo el grupo"
			)
			_expect(
				race_hud.results_panel.visible
				and race_manager.get_results_text().contains("RESULTADOS"),
				"se muestra la pantalla de resultados"
			)
			_expect(
				race_manager.get_player_position() == 1,
				"el resultado conserva la posición final del jugador"
			)
			if OS.get_cmdline_user_args().has("--hold-results"):
				_phase = -1
				print("RACE_SMOKE_TEST: pantalla de resultados mantenida para inspección visual.")
				return
			race_hud.restart_button.pressed.emit()
			_begin_phase(6, 6)
		6:
			_expect(
				race_manager.race_state == RaceManager.RaceState.COUNTDOWN
				and not race_manager.race_finished,
				"el botón reinicia la carrera y vuelve a la cuenta regresiva"
			)
			_expect(
				race_manager.get_completed_laps(player) == 0
				and race_manager.get_expected_checkpoint(player) == 1,
				"el reinicio limpia vueltas y progreso de checkpoints"
			)
			_expect(
				not race_hud.results_panel.visible,
				"el reinicio oculta los resultados"
			)
			_finish_tests()


func _complete_remaining_laps(vehicle: ArcadeVehicleController) -> bool:
	var guard := 0
	while not bool(race_manager.get_participant_state(vehicle).get("finished", false)):
		var checkpoint_index := race_manager.get_expected_checkpoint(vehicle)
		if checkpoint_index < 0:
			return false
		vehicle.global_position = race_manager.get_checkpoint_position(checkpoint_index)
		vehicle.velocity = race_manager.get_checkpoint_tangent(checkpoint_index) * 14.0
		vehicle.force_update_transform()
		if not race_manager.register_checkpoint(vehicle, checkpoint_index):
			return false
		if checkpoint_index == 0:
			race_manager.race_time += 1.25
		guard += 1
		if guard > race_manager.route.get_waypoint_count() * race_manager.laps_to_complete:
			return false
	return true


func _all_ai_drivers_disabled() -> bool:
	if ai_drivers.size() != 5:
		return false
	for driver in ai_drivers:
		if driver.race_enabled:
			return false
	return true


func _all_ai_drivers_enabled() -> bool:
	if ai_drivers.size() != 5:
		return false
	for driver in ai_drivers:
		if not driver.race_enabled:
			return false
	return true


func _begin_phase(phase: int, duration: int) -> void:
	_phase = phase
	_phase_frame = 0
	_phase_duration = duration


func _expect(condition: bool, description: String) -> void:
	if condition:
		print("PASS: ", description)
	else:
		failures += 1
		printerr("FAIL: ", description)


func _send_key(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)


func _finish_tests() -> void:
	_phase = -1
	_send_key(KEY_W, false)
	if failures == 0:
		print("RACE_SMOKE_TEST: todas las pruebas pasaron.")
		if OS.get_cmdline_user_args().has("--hold-results"):
			print("RACE_SMOKE_TEST: resultados visibles; cierra la ventana para salir.")
			return
		get_tree().quit(0)
	else:
		printerr("RACE_SMOKE_TEST: %d prueba(s) fallaron." % failures)
		get_tree().quit(1)
