extends Node

const DEFAULT_SAVE_PATH := "user://racing_3d_wallet.cfg"

var failures: int = 0
var race_manager: RaceManager
var coin_field: CoinField
var race_hud: RaceHUD
var race_audio: RaceAudioController
var player: ArcadeVehicleController
var rivals: Array[RivalDriver] = []
var _test_save_path: String
var _test_reward_id: String


func _ready() -> void:
	race_manager = get_node("RaceTestTrack/RaceManager") as RaceManager
	coin_field = get_node("RaceTestTrack/CoinField") as CoinField
	race_hud = get_node("RaceTestTrack/RaceHUD") as RaceHUD
	race_audio = get_node("RaceTestTrack/RaceAudio") as RaceAudioController
	player = get_node(
		"RaceTestTrack/AITestTrack/VehicleTestTrack/PlayerCar"
	) as ArcadeVehicleController
	for node in get_tree().get_nodes_in_group("ai_rival"):
		if node is RivalDriver:
			rivals.append(node as RivalDriver)

	_test_save_path = (
		"user://coin_system_smoke_%d_%d.cfg"
		% [OS.get_process_id(), Time.get_ticks_usec()]
	)
	_test_reward_id = "coin_system_smoke_%d" % OS.get_process_id()
	CoinBank.set_save_path(_test_save_path)
	race_manager.countdown_duration = 0.1
	race_manager.laps_to_complete = 1
	race_manager.completion_bonus_coins = 7
	race_manager.race_reward_id = _test_reward_id
	call_deferred("_run_tests")


func _run_tests() -> void:
	_expect(
		await _wait_for_race_state(RaceManager.RaceState.RACING),
		"la carrera de prueba alcanza el estado de carrera"
	)
	if race_manager.race_state != RaceManager.RaceState.RACING:
		_finish_tests()
		return

	_expect(
		coin_field.get_spawned_coin_count() == 20,
		"el layout distribuye 20 monedas configurables por la pista"
	)
	player.player_input_enabled = false
	for rival in rivals:
		rival.set_race_enabled(false)

	var first_coin_id := "race_test_track:coin:west_01"
	var first_pickup := coin_field.get_pickup(first_coin_id)
	_expect(first_pickup != null, "el layout instancia monedas con IDs estables")
	if first_pickup == null:
		_finish_tests()
		return

	player.global_position = Vector3(
		first_pickup.global_position.x,
		0.0,
		first_pickup.global_position.z
	)
	player.velocity = Vector3.ZERO
	player.force_update_transform()
	_expect(
		await _wait_for_collected_count(1),
		"el jugador recoge una moneda al tocar el Area3D"
	)
	_expect(
		CoinBank.has_collected_coin(first_coin_id),
		"el ID de la moneda queda registrado en el almacenamiento"
	)
	_expect(
		race_hud.coins_label.text == "MONEDAS: 001",
		"el HUD actualiza el contador tras recogerla"
	)
	_expect(
		race_audio.coin_player.playing,
		"la recogida real de una moneda dispara el efecto de sonido"
	)
	_expect(
		first_pickup.has_been_collected(),
		"la moneda desactiva su recogida tras el primer contacto"
	)
	_expect(
		not first_pickup.try_collect_for_body(player),
		"la misma moneda no puede recogerse dos veces"
	)
	_expect(
		CoinBank.get_balance() == 1,
		"el contacto duplicado no genera saldo adicional"
	)

	var second_coin_id := "race_test_track:coin:west_02"
	var second_pickup := coin_field.get_pickup(second_coin_id)
	var rival_car := rivals[0].car
	rival_car.global_position = Vector3(
		second_pickup.global_position.x,
		0.0,
		second_pickup.global_position.z
	)
	rival_car.velocity = Vector3.ZERO
	rival_car.force_update_transform()
	await _wait_physics_frames(4)
	_expect(
		not second_pickup.has_been_collected()
		and race_manager.coins_collected_this_race == 1,
		"un rival IA no recoge ni acredita monedas del jugador"
	)

	await _wait_physics_frames(20)
	_expect(
		not is_instance_valid(first_pickup),
		"la moneda recogida desaparece tras su animación de recogida"
	)

	CoinBank.reload()
	_expect(
		CoinBank.get_balance() == 1
		and CoinBank.has_collected_coin(first_coin_id),
		"el saldo y la moneda recogida sobreviven a una recarga"
	)

	_expect(
		_finish_all_participants(),
		"los participantes terminan para mostrar las recompensas"
	)
	var results := race_manager.get_results_text()
	_expect(
		results.contains("MONEDAS RECOGIDAS: 001")
		and results.contains("BONO DE META: 007")
		and results.contains("TOTAL GANADO: 008"),
		"los resultados separan recogidas y bono de meta"
	)
	_expect(
		race_hud.results_label.text.contains("BONO DE META: 007"),
		"el panel de resultados incorpora las recompensas"
	)
	_expect(
		CoinBank.get_balance() == 8,
		"las recogidas y el bono se acreditan al monedero persistente"
	)

	var completion_reward_id := "%s:completion" % _test_reward_id
	CoinBank.reload()
	_expect(
		CoinBank.has_claimed_reward(completion_reward_id)
		and CoinBank.get_balance() == 8,
		"la recompensa de meta queda guardada de forma persistente"
	)

	race_manager.restart_race()
	_expect(
		race_manager.coins_collected_this_race == 0
		and race_manager.completion_bonus_this_race == 0
		and race_hud.coins_label.text == "MONEDAS: 000",
		"reiniciar limpia los contadores de la carrera y del HUD"
	)
	_expect(
		coin_field.get_pickup(first_coin_id) == null
		and CoinBank.get_balance() == 8,
		"reiniciar no reaparece ni vuelve a pagar una moneda ya reclamada"
	)

	_expect(
		await _wait_for_race_state(RaceManager.RaceState.RACING),
		"la carrera puede repetirse tras el reinicio"
	)
	for rival in rivals:
		rival.set_race_enabled(false)
	_expect(
		_finish_all_participants(),
		"la carrera repetida también puede finalizar"
	)
	_expect(
		race_manager.completion_bonus_this_race == 0
		and CoinBank.get_balance() == 8,
		"repetir la carrera no duplica el bono de meta"
	)

	_finish_tests()


func _finish_all_participants() -> bool:
	var vehicles: Array[ArcadeVehicleController] = [player]
	for rival in rivals:
		vehicles.append(rival.car)

	for vehicle in vehicles:
		var guard := 0
		while not bool(race_manager.get_participant_state(vehicle).get("finished", false)):
			var checkpoint_index := race_manager.get_expected_checkpoint(vehicle)
			if checkpoint_index < 0:
				return false
			vehicle.global_position = race_manager.get_checkpoint_position(checkpoint_index)
			vehicle.velocity = race_manager.get_checkpoint_tangent(checkpoint_index) * 15.0
			vehicle.force_update_transform()
			if not race_manager.register_checkpoint(vehicle, checkpoint_index):
				return false
			guard += 1
			if guard > race_manager.route.get_waypoint_count() + 1:
				return false
	return race_manager.race_state == RaceManager.RaceState.FINISHED


func _wait_for_race_state(expected_state: int) -> bool:
	for _frame in range(180):
		if race_manager.race_state == expected_state:
			return true
		await get_tree().physics_frame
	return race_manager.race_state == expected_state


func _wait_for_collected_count(expected_count: int) -> bool:
	for _frame in range(120):
		if race_manager.coins_collected_this_race >= expected_count:
			return true
		await get_tree().physics_frame
	return race_manager.coins_collected_this_race >= expected_count


func _wait_physics_frames(frame_count: int) -> void:
	for _frame in range(frame_count):
		await get_tree().physics_frame


func _expect(condition: bool, description: String) -> void:
	if condition:
		print("PASS: ", description)
	else:
		failures += 1
		printerr("FAIL: ", description)


func _finish_tests() -> void:
	CoinBank.set_save_path(DEFAULT_SAVE_PATH)
	var absolute_test_path := ProjectSettings.globalize_path(_test_save_path)
	if FileAccess.file_exists(absolute_test_path):
		DirAccess.remove_absolute(absolute_test_path)

	if failures == 0:
		print("COIN_SYSTEM_SMOKE_TEST: todas las pruebas pasaron.")
		get_tree().quit(0)
	else:
		printerr("COIN_SYSTEM_SMOKE_TEST: %d prueba(s) fallaron." % failures)
		get_tree().quit(1)
