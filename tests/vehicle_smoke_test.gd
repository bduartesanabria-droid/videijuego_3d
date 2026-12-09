extends Node

const ArcadeVehicleController = preload("res://scripts/vehicles/arcade_vehicle_controller.gd")

var failures: int = 0
var car: ArcadeVehicleController
var camera_rig
var _spawn_position: Vector3
var _phase: int = -1
var _phase_frame: int = 0
var _phase_duration: int = 0
var _initial_z: float = 0.0
var _speed_before_braking: float = 0.0
var _heading_before_turn: float = 0.0
var _heading_before_right_turn: float = 0.0
var _drift_before_recovery: float = 0.0
var _collisions_before: int = 0


func _ready() -> void:
	print("VEHICLE_SMOKE_TEST: iniciado.")
	car = get_node("VehicleTestTrack/PlayerCar") as ArcadeVehicleController
	camera_rig = get_node("VehicleTestTrack/VehicleCameraRig")
	_spawn_position = car.global_position
	_release_all_inputs()
	_begin_phase(0, 5)


func _physics_process(_delta: float) -> void:
	if _phase < 0:
		return
	_phase_frame += 1
	if _phase_frame >= _phase_duration:
		_advance_test()


func _advance_test() -> void:
	match _phase:
		0:
			_expect_key_mapped("accelerate", KEY_W, "W")
			_expect_key_mapped("accelerate", KEY_UP, "Flecha arriba")
			_expect_key_mapped("brake_reverse", KEY_S, "S")
			_expect_key_mapped("brake_reverse", KEY_DOWN, "Flecha abajo")
			_expect_key_mapped("steer_left", KEY_A, "A")
			_expect_key_mapped("steer_left", KEY_LEFT, "Flecha izquierda")
			_expect_key_mapped("steer_right", KEY_D, "D")
			_expect_key_mapped("steer_right", KEY_RIGHT, "Flecha derecha")
			_expect_key_mapped("handbrake", KEY_SPACE, "Espacio")
			_expect_key_mapped("change_camera", KEY_C, "C")
			_expect_key_mapped("reset_vehicle", KEY_R, "R")
			_expect(
				camera_rig.third_person_camera.current
				and not camera_rig.first_person_camera.current,
				"la tercera persona está activa al iniciar"
			)
			_initial_z = car.global_position.z
			_send_physical_key(KEY_W, true)
			_begin_phase(1, 150)
		1:
			_send_physical_key(KEY_W, false)
			_expect(
				car.global_position.z < _initial_z - 5.0,
				"aceleración desplaza el vehículo hacia delante"
			)
			_expect(
				car.forward_speed > 20.0
				and car.forward_speed <= car.max_forward_speed + 0.1,
				"aceleración respeta el límite (actual %.2f / máximo %.2f)"
				% [car.forward_speed, car.max_forward_speed]
			)
			var third_person_distance: float = car.global_position.distance_to(
				camera_rig.third_person_camera.global_position
			)
			_expect(
				third_person_distance > 5.0 and third_person_distance < 25.0,
				"la cámara trasera sigue al vehículo durante la aceleración"
			)
			_send_physical_key(KEY_C, true)
			_begin_phase(2, 2)
		2:
			_send_physical_key(KEY_C, false)
			_expect(
				camera_rig.first_person_camera.current
				and not camera_rig.third_person_camera.current,
				"C cambia a primera persona"
			)
			_expect(
				car.global_position.distance_to(
					camera_rig.first_person_camera.global_position
				) < 2.5,
				"la cámara de primera persona sigue al vehículo"
			)
			_speed_before_braking = car.forward_speed
			_send_physical_key(KEY_S, true)
			_begin_phase(3, 20)
		3:
			_expect(
				car.forward_speed < _speed_before_braking,
				"el freno reduce progresivamente la velocidad"
			)
			_expect(
				car.global_position.distance_to(
					camera_rig.first_person_camera.global_position
				) < 2.5,
				"la primera persona mantiene seguimiento durante el frenado"
			)
			_begin_phase(4, 100)
		4:
			_send_physical_key(KEY_S, false)
			_expect(car.forward_speed < -1.0, "S activa la marcha atrás tras frenar")
			_expect(
				car.forward_speed >= -car.max_reverse_speed - 0.1,
				"la marcha atrás respeta su límite de velocidad"
			)
			_send_physical_key(KEY_W, true)
			_begin_phase(5, 90)
		5:
			car.reset_to_spawn()
			car.velocity = -car.global_basis.z * 12.0
			car.forward_speed = 12.0
			car.lateral_speed = 0.0
			car.force_update_transform()
			_heading_before_turn = car.rotation.y
			_send_physical_key(KEY_A, true)
			_send_physical_key(KEY_C, true)
			_begin_phase(6, 60)
		6:
			_send_physical_key(KEY_C, false)
			_expect(
				absf(car.front_left_pivot.rotation.y) > 0.1
				and absf(car.front_right_pivot.rotation.y) > 0.1,
				"las ruedas delanteras acompañan visualmente el giro"
			)
			_send_physical_key(KEY_A, false)
			_send_physical_key(KEY_W, false)
			_expect(
				absf(wrapf(car.rotation.y - _heading_before_turn, -PI, PI)) > 0.05,
				"la dirección cambia el rumbo progresivamente"
			)
			_expect(
				camera_rig.third_person_camera.current,
				"C vuelve a tercera persona mientras el vehículo gira"
			)
			var turning_camera_distance: float = car.global_position.distance_to(
				camera_rig.third_person_camera.global_position
			)
			_expect(
				turning_camera_distance > 5.0 and turning_camera_distance < 25.0,
				"la cámara trasera continúa siguiendo al girar"
			)
			car.reset_to_spawn()
			_begin_phase(7, 2)
		7:
			_send_physical_key(KEY_W, true)
			_begin_phase(8, 90)
		8:
			_heading_before_right_turn = car.rotation.y
			_send_physical_key(KEY_D, true)
			_begin_phase(9, 60)
		9:
			_send_physical_key(KEY_D, false)
			_send_physical_key(KEY_W, false)
			_expect(
				wrapf(car.rotation.y - _heading_before_right_turn, -PI, PI) < -0.05,
				"D gira a la derecha"
			)
			car.reset_to_spawn()
			_begin_phase(10, 2)
		10:
			_send_physical_key(KEY_W, true)
			_begin_phase(11, 90)
		11:
			_send_physical_key(KEY_A, true)
			_send_physical_key(KEY_SPACE, true)
			_begin_phase(12, 60)
		12:
			_drift_before_recovery = absf(car.lateral_speed)
			_send_physical_key(KEY_SPACE, false)
			_send_physical_key(KEY_A, false)
			_send_physical_key(KEY_W, false)
			_begin_phase(13, 60)
		13:
			_expect(
				_drift_before_recovery > 0.2,
				"el freno de mano genera derrape (lateral %.2f, longitudinal %.2f)"
				% [_drift_before_recovery, car.forward_speed]
			)
			_expect(
				absf(car.lateral_speed) < _drift_before_recovery,
				"la estabilidad recupera agarre al soltar el freno de mano"
			)
			car.reset_to_spawn()
			_begin_phase(14, 2)
		14:
			car.global_position = Vector3(0.0, 0.0, 10.0)
			car.rotation.y = 0.0
			car.velocity = Vector3.ZERO
			car.forward_speed = 0.0
			car.lateral_speed = 0.0
			car.force_update_transform()
			_collisions_before = car.collisions_detected
			_send_physical_key(KEY_W, true)
			_begin_phase(15, 300)
		15:
			_send_physical_key(KEY_W, false)
			_expect(
				car.collisions_detected > _collisions_before,
				"el vehículo detecta una colisión contra un obstáculo"
			)
			car.global_position = Vector3(0, 8, 0)
			car.rotation.y = 1.0
			_send_physical_key(KEY_R, true)
			_begin_phase(16, 2)
		16:
			_send_physical_key(KEY_R, false)
			_expect(
				car.global_position.distance_to(_spawn_position) < 0.5,
				"R recoloca el vehículo en su posición inicial"
			)
			car.global_position = Vector3(0.0, 0.0, 42.0)
			car.velocity = Vector3.ZERO
			_begin_phase(17, 5)
		17:
			_expect(
				camera_rig.third_person_camera.global_position.z < 45.5,
				"la cámara trasera se acerca al vehículo ante una barrera"
			)
			_finish_tests()


func _begin_phase(phase: int, duration: int) -> void:
	_phase = phase
	_phase_frame = 0
	_phase_duration = duration


func _finish_tests() -> void:
	_phase = -1
	_release_all_inputs()
	if failures == 0:
		print("VEHICLE_SMOKE_TEST: todas las pruebas pasaron.")
		get_tree().quit(0)
	else:
		printerr("VEHICLE_SMOKE_TEST: %d prueba(s) fallaron." % failures)
		get_tree().quit(1)


func _expect(condition: bool, description: String) -> void:
	if condition:
		print("PASS: ", description)
	else:
		failures += 1
		printerr("FAIL: ", description)


func _expect_key_mapped(action: String, key: Key, key_name: String) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	_expect(
		InputMap.event_is_action(event, action, false),
		"%s está asignada a %s" % [key_name, action]
	)


func _send_physical_key(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)


func _release_all_inputs() -> void:
	for action in [
		"accelerate",
		"brake_reverse",
		"steer_left",
		"steer_right",
		"handbrake",
		"change_camera",
	]:
		Input.action_release(action)
	for key in [KEY_W, KEY_UP, KEY_S, KEY_DOWN, KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT, KEY_SPACE, KEY_C, KEY_R]:
		_send_physical_key(key, false)
