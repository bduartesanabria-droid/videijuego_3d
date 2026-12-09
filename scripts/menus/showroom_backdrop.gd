extends Node3D
class_name ShowroomBackdrop

@onready var camera_pivot: Node3D = $CameraPivot
@onready var camera: Camera3D = $CameraPivot/Camera3D
@onready var car_stage: Node3D = $CarStage
@onready var vehicle: ArcadeVehicleController = $CarStage/PlayerCar
@onready var accent_light: OmniLight3D = $AccentLight
@onready var rim_light: SpotLight3D = $RimLight
@onready var stage_ring: MeshInstance3D = $StageRing
@onready var speed_pylons: Node3D = $SpeedPylons

var _time: float = 0.0
var _target_accent: Color = Color(0.98, 0.45, 0.12, 1.0)
var _current_accent: Color = Color(0.98, 0.45, 0.12, 1.0)
var _camera_target_offset: Vector3 = Vector3(-1.35, 0.12, 0.0)
var _camera_target_distance: float = 6.4
var _ring_material: StandardMaterial3D


func _ready() -> void:
	if car_stage != null:
		car_stage.rotation.y = 2.55
	if vehicle != null:
		vehicle.set_physics_process(false)
	if stage_ring != null:
		_ring_material = stage_ring.get_surface_override_material(0) as StandardMaterial3D
	_apply_accent_color(_current_accent)


func _process(delta: float) -> void:
	_time += delta
	if car_stage != null:
		car_stage.rotate_y(delta * 0.24)
	if camera_pivot != null:
		var sway_yaw := sin(_time * 0.35) * 0.16 - 0.42
		var sway_pitch := -0.20 + cos(_time * 0.28) * 0.03
		camera_pivot.rotation.y = lerpf(camera_pivot.rotation.y, sway_yaw, clampf(delta * 3.0, 0.0, 1.0))
		camera_pivot.rotation.x = lerpf(camera_pivot.rotation.x, sway_pitch, clampf(delta * 3.0, 0.0, 1.0))
	if camera != null:
		camera.position = camera.position.lerp(
			Vector3(_camera_target_offset.x, _camera_target_offset.y, _camera_target_distance),
			clampf(delta * 3.5, 0.0, 1.0)
		)
	if speed_pylons != null:
		for child in speed_pylons.get_children():
			var node := child as Node3D
			if node == null:
				continue
			node.position.z += delta * 18.0
			if node.position.z > 24.0:
				node.position.z = -48.0

	if not _current_accent.is_equal_approx(_target_accent):
		_current_accent = _current_accent.lerp(_target_accent, clampf(delta * 4.0, 0.0, 1.0))
		_apply_accent_color(_current_accent)


func set_accent_color(color: Color) -> void:
	_target_accent = color


func set_focus_mode(mode: String) -> void:
	match mode:
		"garage":
			_camera_target_offset = Vector3(1.15, 0.02, 0.0)
			_camera_target_distance = 5.4
		"circuits":
			_camera_target_offset = Vector3(0.0, 0.25, 0.0)
			_camera_target_distance = 6.8
		_:
			_camera_target_offset = Vector3(-1.35, 0.12, 0.0)
			_camera_target_distance = 6.4


func _apply_accent_color(color: Color) -> void:
	if accent_light != null:
		accent_light.light_color = color
	if rim_light != null:
		rim_light.light_color = color.lerp(Color.WHITE, 0.35)
	if _ring_material != null:
		_ring_material.albedo_color = color
		_ring_material.emission = color
