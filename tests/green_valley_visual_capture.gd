extends Node

const GREEN_VALLEY_SCENE := preload("res://scenes/racing/green_valley.tscn")

var green_valley: Node3D
var race_manager: RaceManager
var player: ArcadeVehicleController
var camera_rig: VehicleCameraRig
var rivals: Array[RivalDriver] = []
var _capture_camera: Camera3D
var _frames: int = 0
var _step: int = 0


func _ready() -> void:
	green_valley = GREEN_VALLEY_SCENE.instantiate() as Node3D
	green_valley.name = "GreenValley"
	add_child(green_valley)
	race_manager = green_valley.get_node("RaceManager") as RaceManager
	player = green_valley.get_node("PlayerCar") as ArcadeVehicleController
	camera_rig = green_valley.get_node("VehicleCameraRig") as VehicleCameraRig
	for node in get_tree().get_nodes_in_group("ai_rival"):
		if node is RivalDriver:
			rivals.append(node as RivalDriver)
	race_manager.countdown_duration = 1.0
	call_deferred("_run_captures")


func _run_captures() -> void:
	await _wait_frames(6)
	await _capture("01_grid")

	_capture_camera = Camera3D.new()
	_capture_camera.fov = 55.0
	green_valley.add_child(_capture_camera)
	_capture_camera.current = true

	_place_camera(Vector3(30.0, 320.0, 190.0), Vector3(20.0, 0.0, 10.0))
	await _capture("02_overview")

	_capture_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_capture_camera.size = 540.0
	_capture_camera.global_position = Vector3(25.0, 300.0, 10.0)
	_capture_camera.look_at(Vector3(25.0, 0.0, 10.0), Vector3(0.0, 0.0, -1.0))
	await _capture("02b_top_down")

	_capture_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	_capture_camera.fov = 55.0
	_place_camera(Vector3(-38.0, 30.0, 160.0), Vector3(-12.0, 1.0, 92.0))
	await _capture("03_start_pits")

	_place_camera(Vector3(150.0, 30.0, 130.0), Vector3(82.0, 0.0, 66.0))
	await _capture("04_chicane")

	_place_camera(Vector3(95.0, 28.0, 25.0), Vector3(35.0, 0.0, -58.0))
	await _capture("05_back_forest")

	_place_camera(Vector3(-215.0, 32.0, 20.0), Vector3(-160.0, 0.0, 24.0))
	await _capture("06_west_loop")

	_capture_camera.current = false
	camera_rig.current_mode = VehicleCameraRig.CameraMode.FIRST_PERSON
	camera_rig._apply_active_camera()
	await _wait_frames(80)
	await _capture("07_first_person_grid")

	camera_rig.current_mode = VehicleCameraRig.CameraMode.THIRD_PERSON
	camera_rig._apply_active_camera()
	player.global_transform = Transform3D(
		Basis.looking_at(Vector3(1.0, 0.0, 0.0), Vector3.UP),
		Vector3(55.0, 0.0, 90.0)
	)
	player.velocity = Vector3.ZERO
	player.force_update_transform()
	player.player_input_enabled = true
	player.set_drive_command(0.62, 0.0, 0.0)
	await _wait_frames(75)
	await _capture("08_driving_third_person")

	camera_rig.current_mode = VehicleCameraRig.CameraMode.FIRST_PERSON
	camera_rig._apply_active_camera()
	await _wait_frames(25)
	player.set_drive_command(0.5, 0.0, 0.08)
	await _wait_frames(45)
	await _capture("09_driving_first_person")

	player.set_drive_command(0.0, 1.0, 0.0)
	_finish_all_participants()
	await _wait_frames(8)
	await _capture("10_results")
	print("GREEN_VALLEY_VISUAL_CAPTURE: capturas completadas.")
	get_tree().quit(0)


func _place_camera(camera_position: Vector3, look_position: Vector3) -> void:
	_capture_camera.global_position = camera_position
	_capture_camera.look_at(look_position, Vector3.UP)


func _capture(capture_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := "user://green_valley_capture_%s.png" % capture_name
	image.save_png(path)
	print("CAPTURE: ", ProjectSettings.globalize_path(path))


func _wait_frames(frame_count: int) -> void:
	for _index in range(frame_count):
		await get_tree().process_frame


func _finish_all_participants() -> void:
	var vehicles: Array[ArcadeVehicleController] = [player]
	for rival in rivals:
		vehicles.append(rival.car)
	for vehicle in vehicles:
		var guard := 0
		while not bool(race_manager.get_participant_state(vehicle).get("finished", false)):
			var checkpoint_index := race_manager.get_expected_checkpoint(vehicle)
			if checkpoint_index < 0:
				return
			vehicle.global_position = race_manager.get_checkpoint_position(checkpoint_index)
			vehicle.velocity = race_manager.get_checkpoint_tangent(checkpoint_index) * 15.0
			vehicle.force_update_transform()
			if not race_manager.register_checkpoint(vehicle, checkpoint_index):
				return
			guard += 1
			if guard > race_manager.route.get_waypoint_count() + 1:
				return
