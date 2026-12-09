extends CanvasLayer

@export var vehicle_path: NodePath = NodePath("../PlayerCar")
@export var camera_rig_path: NodePath = NodePath("../VehicleCameraRig")

@onready var speed_label: Label = $Panel/Rows/Speed
@onready var camera_label: Label = $Panel/Rows/Camera
@onready var focus_label: Label = $Panel/Rows/Focus
@onready var key_label: Label = $Panel/Rows/LastKey

var _vehicle: ArcadeVehicleController
var _camera_rig: VehicleCameraRig


func _ready() -> void:
	_vehicle = get_node_or_null(vehicle_path) as ArcadeVehicleController
	_camera_rig = get_node_or_null(camera_rig_path) as VehicleCameraRig
	if _vehicle == null:
		push_error("VehicleTestHUD no encuentra el vehículo.")
	if _camera_rig == null:
		push_error("VehicleTestHUD no encuentra el rig de cámaras.")

	get_window().grab_focus()


func _process(_delta: float) -> void:
	if _vehicle != null:
		speed_label.text = "%03d km/h" % roundi(_vehicle.get_speed_kmh())
	if _camera_rig != null:
		camera_label.text = (
			"CÁMARA: PRIMERA PERSONA"
			if _camera_rig.current_mode == VehicleCameraRig.CameraMode.FIRST_PERSON
			else "CÁMARA: TERCERA PERSONA"
		)
	focus_label.text = "HAZ CLIC EN EL JUEGO SI EL TECLADO NO RESPONDE"


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key_code: Key = event.physical_keycode
		if key_code == KEY_NONE:
			key_code = event.keycode
		key_label.text = "TECLA RECIBIDA: " + OS.get_keycode_string(key_code)
