extends Node

const MAX_RACE_FRAMES: int = 12000

var race_manager: RaceManager
var player: ArcadeVehicleController
var rivals: Array[RivalDriver] = []
var _race_frames: int = 0
var _player_moved_off_course: bool = false


func _ready() -> void:
	race_manager = get_node("RaceTestTrack/RaceManager") as RaceManager
	race_manager.countdown_duration = 0.5
	race_manager.laps_to_complete = 3
	player = get_node(
		"RaceTestTrack/AITestTrack/VehicleTestTrack/PlayerCar"
	) as ArcadeVehicleController
	for node in get_tree().get_nodes_in_group("ai_rival"):
		if node is RivalDriver:
			rivals.append(node as RivalDriver)
	call_deferred("_log_race_grid")
	print("RACE_AI_LAP_TEST: esperando que cada IA complete tres vueltas físicas.")


func _log_race_grid() -> void:
	print("RACE_AI_LAP_TEST: player grid=", player.global_position)
	print(
		"RACE_AI_LAP_TEST: wp0=",
		race_manager.route.get_waypoint_position(0),
		" wp1=",
		race_manager.route.get_waypoint_position(1),
		" wp21=",
		race_manager.route.get_waypoint_position(21),
		" cross=",
		(
			race_manager.route.get_waypoint_position(1)
			- race_manager.route.get_waypoint_position(0)
		).cross(Vector3.UP).normalized()
	)
	for rival in rivals:
		print(
			"RACE_AI_LAP_TEST: grid ",
			rival.profile.rival_name,
			"=",
			rival.car.global_position
		)


func _physics_process(_delta: float) -> void:
	if race_manager.race_state != RaceManager.RaceState.RACING:
		return

	player.player_input_enabled = false
	player.set_drive_command(0.0, 0.0, 0.0)
	if not _player_moved_off_course:
		player.global_position = Vector3(40.0, 0.0, 0.0)
		player.velocity = Vector3.ZERO
		player.force_update_transform()
		_player_moved_off_course = true
	_race_frames += 1
	if _race_frames % 600 == 0:
		for rival in rivals:
			print(
				"AI_LAP_PROGRESS ",
				rival.profile.rival_name,
				" wp=",
				rival.current_waypoint_index,
				" target=",
				rival.target_speed,
				" cp=",
				race_manager.get_expected_checkpoint(rival.car),
				" speed=",
				roundf(rival.car.forward_speed),
				" pos=",
				rival.car.global_position,
				" yaw=",
				roundf(rival.car.rotation.y),
				" forward=",
				-rival.car.global_basis.z,
				" steer=",
				rival.steering_command,
				" angle=",
				rival.target_angle,
				" target=",
				rival.navigation_target_position,
				" offroute=",
				rival.off_route,
				" obstacle=",
				rival.obstacle_avoidance_active,
				" checkpoints=",
				race_manager.checkpoint_debug_counts
			)

	var all_rivals_finished := rivals.size() == 5
	for rival in rivals:
		if race_manager.get_completed_laps(rival.car) < 3:
			all_rivals_finished = false

	if all_rivals_finished:
		print("RACE_AI_LAP_TEST: los cinco rivales cruzaron los checkpoints en tres vueltas.")
		for rival in rivals:
			print(
				"PASS: ",
				rival.profile.rival_name,
				" — vueltas=",
				race_manager.get_completed_laps(rival.car),
				" — recuperaciones=",
				rival.recovery_count
			)
		get_tree().quit(0)
		return

	if _race_frames >= MAX_RACE_FRAMES:
		printerr("RACE_AI_LAP_TEST: límite de tiempo alcanzado.")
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
