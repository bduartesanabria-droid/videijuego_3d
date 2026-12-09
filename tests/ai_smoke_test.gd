extends Node

var failures: int = 0
var rivals: Array[RivalDriver] = []
var player_car: ArcadeVehicleController
var _phase: int = 0
var _phase_frame: int = 0
var _phase_duration: int = 0
var _start_positions: Dictionary = {}
var _start_headings: Dictionary = {}
var _initial_separation_valid: bool = false
var _deviation_start_distance: float = 0.0
var _stuck_start_position: Vector3
var _stuck_driver: RivalDriver


func _ready() -> void:
	player_car = get_node(
		"AITestTrack/VehicleTestTrack/PlayerCar"
	) as ArcadeVehicleController
	rivals.clear()
	for node in get_tree().get_nodes_in_group("ai_rival"):
		if node is RivalDriver:
			rivals.append(node as RivalDriver)

	for rival in rivals:
		_start_positions[rival.name] = rival.car.global_position
		_start_headings[rival.name] = rival.car.rotation.y

	_initial_separation_valid = _initial_positions_are_separate()
	_begin_phase(0, 360)
	print("AI_SMOKE_TEST: iniciado con %d rivales." % rivals.size())


func _physics_process(_delta: float) -> void:
	_phase_frame += 1
	if _phase_frame >= _phase_duration:
		_advance_test()


func _advance_test() -> void:
	match _phase:
		0:
			_expect(rivals.size() == 5, "aparecen los cinco rivales")
			_expect(
				_initial_separation_valid,
				"los rivales y el jugador aparecen separados"
			)
			_expect(_rivals_moved(), "los rivales avanzan siguiendo la ruta")
			_expect(_route_progressed(), "los índices de waypoint avanzan")
			_expect(_some_rival_turned(), "los rivales giran al seguir la ruta")
			_expect(_profiles_are_distinct(), "cada rival tiene parámetros diferenciados")
			_expect(
				_rival_slows_for_curves(),
				"el perfil cuidadoso reduce su velocidad objetivo en curvas"
			)

			var obstacle_driver := rivals[0]
			obstacle_driver.car.global_position = Vector3(0, 0, 10)
			obstacle_driver.car.rotation.y = 0.0
			obstacle_driver.car.velocity = Vector3.ZERO
			obstacle_driver.car.forward_speed = 0.0
			obstacle_driver.car.lateral_speed = 0.0
			obstacle_driver.current_waypoint_index = 6
			obstacle_driver.car.force_update_transform()
			_begin_phase(1, 3)
		1:
			_expect(
				rivals[0].obstacle_avoidance_active,
				"detectan un obstáculo delante del vehículo"
			)
			_expect(
				absf(rivals[0].steering_command) > 0.1,
				"desvían la dirección (%.2f; L=%s R=%s; evitación=%.2f)"
				% [
					rivals[0].steering_command,
					rivals[0].obstacle_left_clear,
					rivals[0].obstacle_right_clear,
					rivals[0].obstacle_avoidance_steering,
				]
			)
			_expect(
				rivals[0].target_speed <= rivals[0].profile.obstacle_speed + 0.1,
				"reducen velocidad ante el obstáculo"
			)

			var recovering_driver := rivals[3]
			recovering_driver.car.global_position = Vector3(30, 0, 0)
			recovering_driver.car.rotation.y = 0.0
			recovering_driver.car.velocity = Vector3.ZERO
			recovering_driver.car.forward_speed = 0.0
			recovering_driver.car.lateral_speed = 0.0
			recovering_driver.car.force_update_transform()
			_deviation_start_distance = _distance_to_route(recovering_driver)
			_begin_phase(2, 180)
		2:
			_expect(
				_distance_to_route(rivals[3]) < _deviation_start_distance - 1.0,
				"corrigen una desviación y vuelven hacia la ruta"
			)

			_stuck_driver = rivals[2]
			_stuck_driver.car.global_position = Vector3(44, 0, 0)
			_stuck_driver.car.rotation.y = -PI * 0.5
			_stuck_driver.car.velocity = Vector3.ZERO
			_stuck_driver.car.forward_speed = 0.0
			_stuck_driver.car.lateral_speed = 0.0
			_stuck_driver.car.force_update_transform()
			_stuck_start_position = _stuck_driver.car.global_position
			_begin_phase(3, 420)
		3:
			_expect(
				_stuck_driver.recovery_count > 0,
				"detectan falta de progreso e intentan recuperarse"
			)
			_expect(
				_stuck_driver.car.global_position.distance_to(_stuck_start_position) > 0.5,
				"el rival atascado logra separarse de la barrera"
			)

			var isolated_rival := rivals[4]
			isolated_rival.set_physics_process(false)
			isolated_rival.car.set_drive_command(0.0, 0.0, 0.0)
			isolated_rival.car.velocity = Vector3.ZERO
			isolated_rival.car.player_input_enabled = false
			isolated_rival.car.global_position = Vector3(15, 0, 5)
			isolated_rival.car.force_update_transform()
			Input.action_release("accelerate")
			_send_key(KEY_W, true)
			_begin_phase(4, 30)
		4:
			_send_key(KEY_W, false)
			_expect(
				Vector2(rivals[4].car.velocity.x, rivals[4].car.velocity.z).length() < 0.1,
				"un rival no responde al acelerador del jugador"
			)
			_send_key(KEY_R, true)
			_begin_phase(5, 2)
		5:
			_send_key(KEY_R, false)
			_expect(
				rivals[4].car.global_position.distance_to(Vector3(15, 0, 5)) < 0.5,
				"R del jugador no recoloca a los rivales"
			)
			_finish_tests()


func _initial_positions_are_separate() -> bool:
	var positions: Array[Vector3] = [player_car.global_position]
	for rival in rivals:
		positions.append(rival.car.global_position)
	for first_index in range(positions.size()):
		for second_index in range(first_index + 1, positions.size()):
			if positions[first_index].distance_to(positions[second_index]) < 3.5:
				return false
	return true


func _rivals_moved() -> bool:
	var moved_count := 0
	for rival in rivals:
		var start: Vector3 = _start_positions[rival.name]
		if rival.car.global_position.distance_to(start) > 1.5:
			moved_count += 1
	return moved_count >= 4


func _route_progressed() -> bool:
	for rival in rivals:
		if rival.current_waypoint_index != rival.starting_waypoint_index:
			return true
	return false


func _some_rival_turned() -> bool:
	for rival in rivals:
		var start_heading: float = _start_headings[rival.name]
		if absf(wrapf(rival.car.rotation.y - start_heading, -PI, PI)) > 0.12:
			return true
	return false


func _profiles_are_distinct() -> bool:
	var names: Dictionary = {}
	var colors: Array[Color] = []
	for rival in rivals:
		names[rival.profile.rival_name] = true
		colors.append(rival.profile.paint_color)
	return names.size() == 5 and _colors_are_distinct(colors)


func _rival_slows_for_curves() -> bool:
	var careful_rival := rivals[4]
	var original_index := careful_rival.current_waypoint_index
	careful_rival.current_waypoint_index = 6
	var curve_speed := careful_rival._calculate_corner_speed()
	careful_rival.current_waypoint_index = 1
	var straight_speed := careful_rival._calculate_corner_speed()
	careful_rival.current_waypoint_index = original_index
	return (
		curve_speed < careful_rival.profile.cruise_speed
		and curve_speed < straight_speed
	)


func _colors_are_distinct(colors: Array[Color]) -> bool:
	for first_index in range(colors.size()):
		for second_index in range(first_index + 1, colors.size()):
			if colors[first_index].is_equal_approx(colors[second_index]):
				return false
	return true


func _distance_to_route(rival: RivalDriver) -> float:
	var minimum_distance := INF
	for index in range(rival.route.get_waypoint_count()):
		minimum_distance = minf(
			minimum_distance,
			rival.car.global_position.distance_to(
				rival.route.get_waypoint_position(index)
			)
		)
	return minimum_distance


func _begin_phase(phase: int, duration: int) -> void:
	_phase = phase
	_phase_frame = 0
	_phase_duration = duration
	print("AI_SMOKE_TEST: fase ", phase, " (", duration, " ticks)")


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
		print("AI_SMOKE_TEST: todas las pruebas pasaron.")
		get_tree().quit(0)
	else:
		printerr("AI_SMOKE_TEST: %d prueba(s) fallaron." % failures)
		get_tree().quit(1)
