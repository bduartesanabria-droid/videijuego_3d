extends Node

const DEFAULT_SAVE_PATH := "user://racing_3d_wallet.cfg"
const NEON_CITY_SCENE := preload("res://scenes/racing/neon_city.tscn")

var failures: int = 0
var neon_city: Node3D
var race_manager: RaceManager
var coin_field: CoinField
var race_hud: RaceHUD
var track_builder: NeonCityTrackBuilder
var player: ArcadeVehicleController
var rivals: Array[RivalDriver] = []
var _test_save_path: String
var _test_reward_id: String


func _ready() -> void:
	_test_save_path = (
		"user://neon_city_smoke_%d_%d.cfg"
		% [OS.get_process_id(), Time.get_ticks_usec()]
	)
	_test_reward_id = "neon_city_smoke_%d" % OS.get_process_id()
	CoinBank.set_save_path(_test_save_path)

	neon_city = NEON_CITY_SCENE.instantiate() as Node3D
	neon_city.name = "NeonCity"
	add_child(neon_city)
	race_manager = neon_city.get_node("RaceManager") as RaceManager
	coin_field = neon_city.get_node("CoinField") as CoinField
	race_hud = neon_city.get_node("RaceHUD") as RaceHUD
	track_builder = neon_city.get_node("TrackBuilder") as NeonCityTrackBuilder
	player = neon_city.get_node("PlayerCar") as ArcadeVehicleController
	for node in get_tree().get_nodes_in_group("ai_rival"):
		if node is RivalDriver:
			rivals.append(node as RivalDriver)
	rivals.sort_custom(
		func(first: RivalDriver, second: RivalDriver) -> bool:
			return first.name < second.name
	)

	race_manager.countdown_duration = 0.1
	race_manager.laps_to_complete = 1
	race_manager.completion_bonus_coins = 18
	race_manager.race_reward_id = _test_reward_id
	call_deferred("_run_tests")


func _run_tests() -> void:
	await _wait_physics_frames(4)
	_expect(
		race_manager.route.get_waypoint_count() == 65,
		"Neon City define un circuito cerrado de 65 waypoints"
	)
	_expect(
		track_builder.generated_sample_count >= 300,
		"el generador crea una malla de pista suavizada y continua"
	)
	_expect(
		track_builder.track_length > 1230.0 and track_builder.track_length < 1290.0,
		"la longitud generada ronda 1,26 km por vuelta (%.1f m)" % track_builder.track_length
	)
	_expect(
		track_builder.road_collision_body != null
		and track_builder.barrier_collision_body != null,
		"la calzada y las barreras disponen de colisión física"
	)
	_expect(
		track_builder.tunnel_sample_range.y > track_builder.tunnel_sample_range.x,
		"el túnel ciberpunk se genera sobre el tramo previsto"
	)
	_expect(
		track_builder.elevated_sample_count > 0 and track_builder.generated_pillar_count > 0,
		"el paso elevado genera soportes hasta el suelo"
	)
	_expect(
		track_builder.generated_building_count >= 20,
		"la ciudad genera edificios modulares fuera de la ruta"
	)
	_expect(
		track_builder.generated_light_count >= 10
		and track_builder.generated_traffic_light_count == 5,
		"se generan farolas y semáforos sin invadir la calzada"
	)
	_expect(
		track_builder.generated_sign_count == 9,
		"los carteles de neón se distribuyen por los sectores"
	)
	_expect(
		race_manager.checkpoint_areas.size() == 65,
		"se crean checkpoints físicos para todos los waypoints"
	)
	_expect(
		coin_field.get_spawned_coin_count() == 30,
		"el circuito distribuye 30 orbes coleccionables"
	)
	_expect(_validate_coin_layout(), "los orbes tienen IDs únicos y valores entre 1 y 3")
	_expect(
		coin_field.coin_scene != null
		and coin_field.coin_scene.resource_path.ends_with("orb_pickup.tscn"),
		"los coleccionables reutilizan la escena de orbe existente"
	)
	_expect(rivals.size() == 5, "el circuito integra cinco rivales IA")

	_expect(
		await _wait_for_race_state(RaceManager.RaceState.RACING),
		"la carrera de Neon City alcanza el estado de carrera"
	)
	if race_manager.race_state != RaceManager.RaceState.RACING:
		_finish_tests()
		return

	_expect(
		race_manager.participant_states.size() == 6,
		"la clasificación contiene al jugador y cinco rivales"
	)
	_expect(
		player.player_input_enabled and _all_ai_drivers_enabled(),
		"la salida libera al jugador y a los cinco rivales"
	)
	player.player_input_enabled = false
	for rival in rivals:
		rival.set_race_enabled(false)

	var first_coin_id := "neon_city:coin:downtown_04"
	var first_pickup := coin_field.get_pickup(first_coin_id)
	_expect(first_pickup != null, "el orbe mantiene un ID estable de layout")
	if first_pickup == null:
		_finish_tests()
		return
	_expect(
		first_pickup.hide_immediately_on_pickup and first_pickup.value == 3,
		"el orbe usa recogida inmediata y valor configurable"
	)

	player.global_position = Vector3(
		first_pickup.global_position.x,
		first_pickup.global_position.y - 1.0,
		first_pickup.global_position.z
	)
	player.velocity = Vector3.ZERO
	player.force_update_transform()
	_expect(
		await _wait_for_collected_count(1),
		"el jugador recoge un orbe de neón al tocar su Area3D"
	)
	_expect(
		CoinBank.has_collected_coin(first_coin_id) and CoinBank.get_balance() == 3,
		"el orbe acredita su valor en el monedero persistente"
	)
	_expect(
		race_hud.coins_label.text == "MONEDAS: 001",
		"el HUD actualiza las recogidas al instante"
	)
	_expect(
		not first_pickup.visual_pivot.visible,
		"el orbe desaparece visualmente al primer contacto"
	)
	_expect(
		not first_pickup.try_collect_for_body(player),
		"el mismo orbe no puede recogerse dos veces"
	)
	_expect(CoinBank.get_balance() == 3, "el contacto duplicado no genera saldo adicional")

	var second_coin_id := "neon_city:coin:downtown_05"
	var second_pickup := coin_field.get_pickup(second_coin_id)
	var rival_car := rivals[0].car
	rival_car.global_position = Vector3(
		second_pickup.global_position.x,
		second_pickup.global_position.y - 1.0,
		second_pickup.global_position.z
	)
	rival_car.velocity = Vector3.ZERO
	rival_car.force_update_transform()
	await _wait_physics_frames(6)
	_expect(
		not second_pickup.has_been_collected()
		and race_manager.coins_collected_this_race == 1,
		"los rivales IA no recogen los orbes del jugador"
	)

	await _wait_physics_frames(40)
	_expect(
		not is_instance_valid(first_pickup),
		"el orbe recogido desaparece tras su animación breve"
	)
	_expect(
		coin_field.get_spawned_coin_count() == 29,
		"los orbes no recogidos permanecen durante la carrera"
	)

	_expect(
		_finish_all_participants(),
		"los seis participantes completan una vuelta en Neon City"
	)
	var results := race_manager.get_results_text()
	_expect(
		results.contains("MONEDAS RECOGIDAS: 001")
		and results.contains("VALOR DE RECOGIDAS: 003")
		and results.contains("BONO DE META: 018")
		and results.contains("TOTAL GANADO: 021"),
		"los resultados separan orbes, bono y total ganado"
	)
	_expect(
		CoinBank.get_balance() == 21
		and race_hud.results_label.text.contains("SALDO PERSISTENTE: 021"),
		"el saldo final incluye orbes y bono de meta"
	)

	var completion_reward_id := "%s:completion" % _test_reward_id
	CoinBank.reload()
	_expect(
		CoinBank.has_claimed_reward(completion_reward_id) and CoinBank.get_balance() == 21,
		"el bono de meta queda guardado de forma persistente"
	)

	race_manager.restart_race()
	_expect(
		race_manager.coins_collected_this_race == 0
		and race_manager.coin_value_this_race == 0
		and race_manager.completion_bonus_this_race == 0
		and race_hud.coins_label.text == "MONEDAS: 000",
		"reiniciar limpia los contadores de carrera y del HUD"
	)
	_expect(
		coin_field.get_pickup(first_coin_id) != null
		and coin_field.get_spawned_coin_count() == 30,
		"reiniciar restaura visualmente todos los orbes"
	)
	_expect(CoinBank.get_balance() == 21, "reiniciar no modifica el saldo ya cobrado")

	_expect(
		await _wait_for_race_state(RaceManager.RaceState.RACING),
		"la carrera de Neon City puede repetirse tras el reinicio"
	)
	player.player_input_enabled = false
	for rival in rivals:
		rival.set_race_enabled(false)

	var restored_pickup := coin_field.get_pickup(first_coin_id)
	_expect(restored_pickup != null, "el orbe ya pagado reaparece visualmente")
	if restored_pickup != null:
		player.global_position = Vector3(
			restored_pickup.global_position.x,
			restored_pickup.global_position.y - 1.0,
			restored_pickup.global_position.z
		)
		player.velocity = Vector3.ZERO
		player.force_update_transform()
		_expect(
			await _wait_for_collected_count(1),
			"el orbe restaurado puede tocarse de nuevo en la repetición"
		)
		_expect(
			CoinBank.get_balance() == 21 and race_manager.coin_value_this_race == 0,
			"tocar un orbe ya cobrado no duplica la recompensa"
		)

	_expect(
		_finish_all_participants(),
		"la carrera repetida también puede finalizar"
	)
	_expect(
		race_manager.completion_bonus_this_race == 0 and CoinBank.get_balance() == 21,
		"repetir la carrera no duplica el bono de meta"
	)
	_expect(
		race_manager.get_results_text().contains("BONO DE META: 000")
		and race_manager.get_results_text().contains("VALOR DE RECOGIDAS: 000"),
		"los resultados de la repetición reflejan que no hay pagos nuevos"
	)

	_finish_tests()


func _validate_coin_layout() -> bool:
	var layout := coin_field.layout
	if layout == null:
		return false
	if layout.layout_id != "neon_city":
		return false
	if layout.coin_positions.size() != 30 or layout.coin_ids.size() != 30:
		return false
	var seen: Dictionary = {}
	for index in range(layout.coin_positions.size()):
		var coin_id := layout.get_coin_id(index)
		var value := layout.get_coin_value(index)
		if coin_id.is_empty() or seen.has(coin_id):
			return false
		if value < 1 or value > 3:
			return false
		seen[coin_id] = true
	return true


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
	for _frame in range(160):
		if race_manager.coins_collected_this_race >= expected_count:
			return true
		await get_tree().physics_frame
	return race_manager.coins_collected_this_race >= expected_count


func _wait_physics_frames(frame_count: int) -> void:
	for _frame in range(frame_count):
		await get_tree().physics_frame


func _all_ai_drivers_enabled() -> bool:
	if rivals.size() != 5:
		return false
	for rival in rivals:
		if not rival.race_enabled:
			return false
	return true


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
		print("NEON_CITY_SMOKE_TEST: todas las pruebas pasaron.")
		get_tree().quit(0)
	else:
		printerr("NEON_CITY_SMOKE_TEST: %d prueba(s) fallaron." % failures)
		get_tree().quit(1)
