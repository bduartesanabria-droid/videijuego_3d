extends Node3D
class_name VehicleCameraRig

enum CameraMode { THIRD_PERSON, FIRST_PERSON }

@export var target_path: NodePath
@export_range(2.0, 20.0, 0.5) var third_person_distance: float = 8.0
@export_range(1.0, 8.0, 0.25) var third_person_height: float = 3.2
@export_range(0.0, 3.0, 0.1) var look_at_height: float = 0.8
@export_range(0.0, 20.0, 0.5) var third_person_smoothing: float = 7.0
@export_range(0.0, 20.0, 0.5) var first_person_smoothing: float = 12.0
@export_range(0.0, 1.0, 0.05) var collision_padding: float = 0.3
@export_flags_3d_physics var camera_collision_mask: int = 1

@export_group("Primera persona")
@export var first_person_offset := Vector3(0.0, 1.8, -1.5)
@export_range(-15.0, 15.0, 0.5) var first_person_pitch_degrees: float = -2.5

@onready var third_person_camera: Camera3D = $ThirdPersonCamera
@onready var first_person_camera: Camera3D = $FirstPersonCamera

var target: CharacterBody3D
var current_mode: CameraMode = CameraMode.THIRD_PERSON
var _has_initialized_transforms: bool = false


func _ready() -> void:
	var target_node := get_node_or_null(target_path)
	if not target_node is CharacterBody3D:
		push_error("VehicleCameraRig necesita un CharacterBody3D en target_path.")
		set_physics_process(false)
		return

	target = target_node as CharacterBody3D
	third_person_camera.current = false
	first_person_camera.current = false
	_update_camera_transforms(0.0)
	_has_initialized_transforms = true
	_apply_active_camera()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(target):
		return

	if Input.is_action_just_pressed("change_camera"):
		current_mode = (
			CameraMode.FIRST_PERSON
			if current_mode == CameraMode.THIRD_PERSON
			else CameraMode.THIRD_PERSON
		)
		_apply_active_camera()

	_update_camera_transforms(delta)


func _update_camera_transforms(delta: float) -> void:
	if not is_instance_valid(target):
		return

	var target_basis := target.global_basis.orthonormalized()
	var look_point := target.global_position + Vector3.UP * look_at_height
	var third_position := (
		target.global_position
		+ target_basis * Vector3(0.0, third_person_height, third_person_distance)
	)
	var was_obstructed := false
	if delta > 0.0:
		var clipped_position := _clip_third_person_position(look_point, third_position)
		was_obstructed = not clipped_position.is_equal_approx(third_position)
		third_position = clipped_position
	var third_basis := Basis.looking_at(look_point - third_position, Vector3.UP)
	var third_transform := Transform3D(third_basis, third_position)

	var first_basis := (
		target_basis
		* Basis.from_euler(Vector3(deg_to_rad(first_person_pitch_degrees), 0.0, 0.0))
	)
	var first_transform := Transform3D(
		first_basis,
		target.global_transform * first_person_offset
	)

	if not _has_initialized_transforms:
		third_person_camera.global_transform = third_transform
		first_person_camera.global_transform = first_transform
		return

	var third_smoothing := third_person_smoothing
	if was_obstructed:
		third_smoothing = maxf(third_smoothing, 18.0)
	_smooth_camera(third_person_camera, third_transform, third_smoothing, delta)
	_smooth_camera(first_person_camera, first_transform, first_person_smoothing, delta)


func _clip_third_person_position(from: Vector3, to: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(
		from,
		to,
		camera_collision_mask,
		[target.get_rid()]
	)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return to

	var hit_position: Vector3 = hit["position"]
	var hit_normal: Vector3 = hit["normal"]
	return hit_position + hit_normal * collision_padding


func _smooth_camera(
	camera: Camera3D,
	desired_transform: Transform3D,
	smoothing_speed: float,
	delta: float
) -> void:
	if smoothing_speed <= 0.0 or delta <= 0.0:
		camera.global_transform = desired_transform
		return

	var weight := 1.0 - exp(-smoothing_speed * delta)
	camera.global_transform = camera.global_transform.interpolate_with(
		desired_transform,
		weight
	)


func _apply_active_camera() -> void:
	var use_first_person := current_mode == CameraMode.FIRST_PERSON
	first_person_camera.current = use_first_person
	third_person_camera.current = not use_first_person


func get_active_camera() -> Camera3D:
	return first_person_camera if current_mode == CameraMode.FIRST_PERSON else third_person_camera
