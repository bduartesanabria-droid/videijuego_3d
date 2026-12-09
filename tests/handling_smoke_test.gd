extends Node

var failures: int = 0
var car: ArcadeVehicleController


func _ready() -> void:
	car = get_node("VehicleTestTrack/PlayerCar") as ArcadeVehicleController
	car.player_input_enabled = false
	call_deferred("_run_tests")


func _run_tests() -> void:
	_expect(
		car.max_steering_angle_deg >= 35.0
		and car.wheelbase > 2.0
		and car.steering_response > 0.0,
		"el modelo expone ángulo, wheelbase y respuesta configurables"
	)
	_expect(
		car.lateral_grip > car.handbrake_lateral_grip
		and car.handbrake_drift_force > 0.0
		and car.stability_recovery > 0.0,
		"el agarre normal, el derrape y la recuperación son ajustables"
	)

	car.velocity = -car.global_basis.z * 5.0
	car.forward_speed = 5.0
	car.set_drive_command(0.0, 0.0, 1.0)
	var low_speed_heading := car.rotation.y
	await _wait_physics_frames(30)
	var low_speed_turn := wrapf(car.rotation.y - low_speed_heading, -PI, PI)
	_expect(
		low_speed_turn > 0.35 and low_speed_turn < 1.8,
		"toma un giro cerrado y estable a baja velocidad (%.2f rad)" % low_speed_turn
	)

	car.reset_to_spawn()
	car.velocity = -car.global_basis.z * 14.0
	car.forward_speed = 14.0
	car.set_drive_command(0.0, 0.0, 1.0)
	var medium_speed_heading := car.rotation.y
	await _wait_physics_frames(24)
	var medium_speed_turn := wrapf(car.rotation.y - medium_speed_heading, -PI, PI)
	_expect(
		medium_speed_turn > 0.55 and medium_speed_turn < 1.9,
		"mantiene respuesta de curva a velocidad media (%.2f rad)" % medium_speed_turn
	)

	car.reset_to_spawn()
	car.velocity = -car.global_basis.z * 12.0
	car.forward_speed = 12.0
	car.set_drive_command(0.0, 0.0, 0.85, true)
	await _wait_physics_frames(36)
	var drift_amount := absf(car.lateral_speed)
	var heading_after_drift := car.rotation.y
	_expect(
		drift_amount > 0.8 and drift_amount < car.max_lateral_speed,
		"el freno de mano genera un derrape controlable (%.2f m/s)" % drift_amount
	)
	_expect(
		absf(wrapf(car.rotation.y - heading_after_drift, -PI, PI)) < PI,
		"el giro permanece acotado durante el derrape"
	)

	car.set_drive_command(0.0, 0.0, 0.0, false)
	await _wait_physics_frames(36)
	_expect(
		absf(car.lateral_speed) < drift_amount,
		"el agarre lateral recupera estabilidad al soltar el freno de mano"
	)
	car.set_drive_command(0.0, 0.0, 0.0)
	_finish_tests()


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
	if failures == 0:
		print("HANDLING_SMOKE_TEST: todas las pruebas pasaron.")
		get_tree().quit(0)
	else:
		printerr("HANDLING_SMOKE_TEST: %d prueba(s) fallaron." % failures)
		get_tree().quit(1)
