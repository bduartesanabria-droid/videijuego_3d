extends CharacterBody3D
class_name ArcadeVehicleController

## Controlador arcade sencillo basado en velocidad longitudinal y derrape lateral.
@export_group("Conducción")
@export var player_input_enabled: bool = true
@export_range(5.0, 60.0, 1.0) var max_forward_speed: float = 34.0
@export_range(3.0, 25.0, 1.0) var max_reverse_speed: float = 11.0
@export_range(1.0, 40.0, 1.0) var acceleration: float = 15.0
@export_range(1.0, 30.0, 1.0) var reverse_acceleration: float = 9.0
@export_range(5.0, 50.0, 1.0) var brake_deceleration: float = 24.0
@export_range(0.0, 15.0, 0.5) var rolling_resistance: float = 4.0

@export_group("Dirección y derrape")
@export_range(0.5, 7.0, 0.1) var turn_rate: float = 1.8
@export_range(10.0, 55.0, 1.0) var max_steering_angle_deg: float = 38.0
@export_range(0.5, 1.8, 0.05) var steering_sensitivity: float = 1.0
@export_range(5.0, 40.0, 1.0) var steering_reference_speed: float = 22.0
@export_range(1.0, 14.0, 0.5) var steering_response: float = 7.0
@export_range(1.8, 4.0, 0.1) var wheelbase: float = 2.65
@export_range(0.2, 1.0, 0.05) var high_speed_steering_scale: float = 0.42
@export_range(0.5, 15.0, 0.5) var lateral_grip: float = 8.0
@export_range(0.0, 12.0, 0.5) var stability_recovery: float = 5.0
@export_range(0.2, 8.0, 0.1) var handbrake_lateral_grip: float = 0.85
@export_range(0.0, 24.0, 0.5) var handbrake_drift_force: float = 14.0
@export_range(5.0, 45.0, 0.5) var max_lateral_speed: float = 12.0
@export_range(0.1, 0.8, 0.05) var front_wheel_angle: float = 0.45

@export_group("Física y colisiones")
@export_range(0.0, 30.0, 0.5) var gravity: float = 9.8
@export_range(0.0, 1.0, 0.05) var impact_retention: float = 0.7
@export_range(0.15, 0.6, 0.05) var wheel_radius: float = 0.32

## Valores de estado accesibles para el HUD y las pruebas futuras.
var forward_speed: float = 0.0
var lateral_speed: float = 0.0
var steering_input: float = 0.0
var throttle_amount: float = 0.0
var brake_amount: float = 0.0
var is_handbraking: bool = false
var collisions_detected: int = 0

var _external_throttle: float = 0.0
var _external_brake: float = 0.0
var _external_steering: float = 0.0
var _external_handbrake: bool = false
var _external_allow_reverse: bool = false

@onready var front_left_pivot: Node3D = $Visuals/Wheels/FrontLeft
@onready var front_right_pivot: Node3D = $Visuals/Wheels/FrontRight
@onready var wheel_spins: Array[Node3D] = [
	$Visuals/Wheels/FrontLeft/Spin,
	$Visuals/Wheels/FrontRight/Spin,
	$Visuals/Wheels/RearLeft/Spin,
	$Visuals/Wheels/RearRight/Spin,
]

var _spawn_transform: Transform3D


func _ready() -> void:
	_spawn_transform = global_transform


func _physics_process(delta: float) -> void:
	if player_input_enabled and Input.is_action_just_pressed("reset_vehicle"):
		reset_to_spawn()

	if global_position.y < -10.0:
		reset_to_spawn()

	var throttle_input := 0.0
	var brake_input := 0.0
	var steering_target := 0.0
	var allow_reverse_input := false
	if player_input_enabled:
		throttle_input = Input.get_action_strength("accelerate")
		brake_input = Input.get_action_strength("brake_reverse")
		steering_target = Input.get_axis("steer_right", "steer_left")
		is_handbraking = Input.is_action_pressed("handbrake")
		allow_reverse_input = true
	else:
		throttle_input = _external_throttle
		brake_input = _external_brake
		steering_target = _external_steering
		is_handbraking = _external_handbrake
		allow_reverse_input = _external_allow_reverse

	steering_input = move_toward(
		steering_input,
		clampf(steering_target * steering_sensitivity, -1.0, 1.0),
		steering_response * delta
	)
	throttle_amount = throttle_input
	brake_amount = brake_input

	var horizontal_velocity := Vector3(velocity.x, 0.0, velocity.z)
	var forward := -global_basis.z
	forward_speed = horizontal_velocity.dot(forward)

	var steering_fade := smoothstep(
		steering_reference_speed * 0.55,
		steering_reference_speed,
		absf(forward_speed)
	)
	var effective_angle := deg_to_rad(max_steering_angle_deg)
	effective_angle *= lerpf(1.0, high_speed_steering_scale, steering_fade)
	var bicycle_yaw_rate := (
		absf(forward_speed)
		/ maxf(wheelbase, 0.1)
		* tan(effective_angle * steering_input)
	)
	var yaw_rate := clampf(bicycle_yaw_rate, -turn_rate, turn_rate)
	var travel_direction := -1.0 if forward_speed < -0.1 else 1.0
	rotate_y(yaw_rate * travel_direction * delta)

	forward = -global_basis.z
	var right := global_basis.x
	forward_speed = horizontal_velocity.dot(forward)
	lateral_speed = horizontal_velocity.dot(right)
	_apply_drive_input(delta, throttle_input, brake_input, allow_reverse_input)
	_apply_lateral_grip(delta)

	forward_speed = clampf(forward_speed, -max_reverse_speed, max_forward_speed)
	lateral_speed = clampf(lateral_speed, -max_lateral_speed, max_lateral_speed)
	var horizontal := forward * forward_speed + right * lateral_speed
	horizontal = horizontal.limit_length(max_forward_speed)

	if is_on_floor():
		if velocity.y < 0.0:
			velocity.y = 0.0
	else:
		velocity.y -= gravity * delta

	velocity.x = horizontal.x
	velocity.z = horizontal.z
	move_and_slide()
	_apply_collision_damping()
	_update_wheel_visuals(delta)

	forward_speed = Vector3(velocity.x, 0.0, velocity.z).dot(-global_basis.z)
	lateral_speed = Vector3(velocity.x, 0.0, velocity.z).dot(global_basis.x)


func _apply_drive_input(
	delta: float,
	throttle: float,
	brake: float,
	allow_reverse: bool
) -> void:
	if throttle > brake and throttle > 0.05:
		if forward_speed < -0.25:
			forward_speed = move_toward(
				forward_speed,
				0.0,
				brake_deceleration * throttle * delta
			)
		else:
			forward_speed += acceleration * throttle * delta
	elif brake > 0.05:
		if forward_speed > 0.25:
			forward_speed = move_toward(
				forward_speed,
				0.0,
				brake_deceleration * brake * delta
			)
		elif allow_reverse:
			forward_speed -= reverse_acceleration * brake * delta
		else:
			forward_speed = move_toward(
				forward_speed,
				0.0,
				brake_deceleration * brake * delta
			)
	else:
		forward_speed = move_toward(
			forward_speed,
			0.0,
			rolling_resistance * delta
		)

	if is_handbraking and throttle < 0.05 and brake < 0.05:
		forward_speed = move_toward(forward_speed, 0.0, brake_deceleration * 0.2 * delta)


func _apply_lateral_grip(delta: float) -> void:
	var speed_ratio := clampf(absf(forward_speed) / max_forward_speed, 0.0, 1.0)
	if is_handbraking:
		lateral_speed -= (
			steering_input
			* handbrake_drift_force
			* speed_ratio
			* delta
		)
		lateral_speed = move_toward(
			lateral_speed,
			0.0,
			handbrake_lateral_grip * delta
		)
	else:
		var recovery_grip := lateral_grip + stability_recovery * speed_ratio
		lateral_speed = move_toward(lateral_speed, 0.0, recovery_grip * delta)


func _apply_collision_damping() -> void:
	for index in get_slide_collision_count():
		var collision := get_slide_collision(index)
		if absf(collision.get_normal().y) < 0.6:
			collisions_detected += 1
			velocity = velocity.slide(collision.get_normal()) * impact_retention


func _update_wheel_visuals(delta: float) -> void:
	front_left_pivot.rotation.y = steering_input * front_wheel_angle
	front_right_pivot.rotation.y = steering_input * front_wheel_angle
	var wheel_rotation := -forward_speed / wheel_radius * delta
	for wheel_spin in wheel_spins:
		wheel_spin.rotation.x = wrapf(
			wheel_spin.rotation.x + wheel_rotation,
			-TAU,
			TAU
		)


func reset_to_spawn() -> void:
	global_transform = _spawn_transform
	velocity = Vector3.ZERO
	forward_speed = 0.0
	lateral_speed = 0.0
	steering_input = 0.0
	throttle_amount = 0.0
	brake_amount = 0.0
	is_handbraking = false
	force_update_transform()


func set_drive_command(
	throttle: float,
	brake: float,
	steering: float,
	handbrake: bool = false,
	allow_reverse: bool = false
) -> void:
	_external_throttle = clampf(throttle, 0.0, 1.0)
	_external_brake = clampf(brake, 0.0, 1.0)
	_external_steering = clampf(steering, -1.0, 1.0)
	_external_handbrake = handbrake
	_external_allow_reverse = allow_reverse


func set_spawn_transform(spawn_transform: Transform3D) -> void:
	_spawn_transform = spawn_transform


func get_speed_kmh() -> float:
	return Vector3(velocity.x, 0.0, velocity.z).length() * 3.6
