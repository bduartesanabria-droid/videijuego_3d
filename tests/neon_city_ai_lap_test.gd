extends Node

const MAX_RACE_FRAMES: int = 42000
const TARGET_LAPS: int = 3

var race_manager: RaceManager
var player: ArcadeVehicleController
var rivals: Array[RivalDriver] = []
var _race_frames: int = 0
var _player_moved_off_course: bool = false
var _max_recoveries: Dictionary = {}


func _ready() -> void:
	var neon_city := preload("res://scenes/racing/neon_city.tscn").instantiate() as Node3D
	neon_city.name = "NeonCity"
	add_child(neon_city)
	race_manager = neon_city.get_node("RaceManager") as RaceManager
	race_manager.countdown_duration = 0.5
	race_manager.laps_to_complete = TARGET_LAPS
	player = neon_city.get_node("PlayerCar") as ArcadeVehicleController
	for node in get_tree().get_nodes_in_group("ai_rival"):
		if node is RivalDriver:
			rivals.append(node as RivalDriver)
	rivals.sort_custom(
		func(first: RivalDriver, second: RivalDriver) -> bool:
			return first.name < second.name
	)
	for rival in rivals:
		_max_recoveries[rival.name] = 0
	print("NEON_CITY_AI_LAP_TEST: esperando tres vueltas físicas de los cinco rivales.")


func _physics_process(_delta: float) -> void:
	if race_manager.race_state != RaceManager.RaceState.RACING:
		return

	player.player_input_enabled = false
	player.set_drive_command(0.0, 0.0, 0.0)
	if not _player_moved_off_course:
		player.global_position = Vector3(0.0, 0.0, -60.0)
		player.velocity = Vector3.ZERO
		player.force_update_transform()
		_player_moved_off_course = true
	_race_frames += 1
	for rival in rivals:
		_max_recoveries[rival.name] = maxi(
			int(_max_recoveries[rival.name]),
			rival.recovery_count
		)
	if _race_frames % 1200 == 0:
		for rival in rivals:
			print(
				"NC_AI_PROGRESS ",
				rival.profile.rival_name,
				" wp=",
				rival.current_waypoint_index,
				" cp=",
				race_manager.get_expected_checkpoint(rival.car),
				" laps=",
				race_manager.get_completed_laps(rival.car),
				" speed=",
				roundf(rival.car.forward_speed),
				" pos=",
				rival.car.global_position,
				" offroute=",
				rival.off_route,
				" recoveries=",
				rival.recovery_count,
				" checkpoints=",
				race_manager.checkpoint_debug_counts
			)

	var all_rivals_finished := rivals.size() == 5
	for rival in rivals:
		if race_manager.get_completed_laps(rival.car) < TARGET_LAPS:
			all_rivals_finished = false

	if all_rivals_finished:
		print(
			"NEON_CITY_AI_LAP_TEST: los cinco rivales cruzaron los checkpoints en tres vueltas."
		)
		var excessive_recoveries := false
		for rival in rivals:
			print(
				"PASS: ",
				rival.profile.rival_name,
				" — vueltas=",
				race_manager.get_completed_laps(rival.car),
				" — recuperaciones=",
				rival.recovery_count
			)
			if int(_max_recoveries[rival.name]) >= 20:
				excessive_recoveries = true
				printerr(
					"FAIL: %s necesitó demasiadas recuperaciones (%d)."
					% [rival.profile.rival_name, int(_max_recoveries[rival.name])]
				)
		if int(race_manager.checkpoint_debug_counts.get("wrong_order", 0)) > 400:
			excessive_recoveries = true
			printerr(
				"FAIL: demasiados cruces de checkpoint fuera de orden (%d)."
				% int(race_manager.checkpoint_debug_counts.get("wrong_order", 0))
			)
		if excessive_recoveries:
			get_tree().quit(1)
			return
		print("NEON_CITY_AI_LAP_TEST: todas las pruebas pasaron.")
		get_tree().quit(0)
		return

	if _race_frames >= MAX_RACE_FRAMES:
		printerr("NEON_CITY_AI_LAP_TEST: límite de tiempo alcanzado.")
		for rival in rivals:
			printerr(
				rival.profile.rival_name,
				" — vueltas=",
				race_manager.get_completed_laps(rival.car),
				" — checkpoint=",
				race_manager.get_expected_checkpoint(rival.car),
				" — recuperaciones=",
				rival.recovery_count,
				" — ruta=",
				rival.current_waypoint_index,
				" — velocidad=",
				roundf(rival.car.forward_speed),
				" — posición=",
				rival.car.global_position,
				" — objetivo=",
				rival.target_speed,
				" — obstáculo=",
				rival.obstacle_avoidance_active
			)
		printerr("CHECKPOINT_COUNTS=", race_manager.checkpoint_debug_counts)
		get_tree().quit(1)
