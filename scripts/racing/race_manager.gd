extends Node
class_name RaceManager

signal race_completed(results_text: String)
signal coins_changed(collected_count: int)

enum RaceState { COUNTDOWN, RACING, FINISHED }

@export var route_path: NodePath = NodePath("../AITestTrack/Rivals/Waypoints")
@export var player_path: NodePath = NodePath("../AITestTrack/VehicleTestTrack/PlayerCar")
@export var coin_field_path: NodePath = NodePath("../CoinField")
@export var coin_collection_enabled: bool = true
@export_range(1, 10, 1) var laps_to_complete: int = 3
@export_range(1.0, 10.0, 0.5) var countdown_duration: float = 3.0
@export_range(18.0, 48.0, 1.0) var checkpoint_gate_width: float = 40.0
@export_range(8.0, 30.0, 1.0) var checkpoint_validation_radius: float = 24.0
@export var race_reward_id: String = "race_test_track"
@export_range(0, 1000, 1) var completion_bonus_coins: int = 10

var race_state: RaceState = RaceState.COUNTDOWN
var countdown_text: String = ""
var race_time: float = 0.0
var participant_states: Array[Dictionary] = []
var checkpoint_areas: Array[Area3D] = []
var checkpoint_debug_counts: Dictionary = {
	"accepted": 0,
	"not_racing": 0,
	"not_registered": 0,
	"wrong_order": 0,
	"too_far": 0,
	"wrong_direction": 0,
}
var race_finished: bool = false

var route: WaypointRoute
var player_vehicle: ArcadeVehicleController
var coin_field: CoinField
var coins_collected_this_race: int = 0
var coin_value_this_race: int = 0
var completion_bonus_this_race: int = 0

var _rival_drivers: Array[RivalDriver] = []
var _participant_by_id: Dictionary = {}
var _countdown_remaining: float = 0.0
var _go_banner_remaining: float = 0.0
var _initialized: bool = false


func _ready() -> void:
	add_to_group("race_manager")
	call_deferred("_initialize_race")


func _initialize_race() -> void:
	route = get_node_or_null(route_path) as WaypointRoute
	player_vehicle = get_node_or_null(player_path) as ArcadeVehicleController
	if route == null or player_vehicle == null:
		push_error("RaceManager necesita ruta y coche del jugador.")
		return
	coin_field = get_node_or_null(coin_field_path) as CoinField
	if coin_collection_enabled and coin_field != null:
		coin_field.coin_collected.connect(_on_coin_collected)
		coin_field.coin_touched.connect(_on_coin_touched)
		coin_field.setup(player_vehicle)

	_rival_drivers.clear()
	for node in get_tree().get_nodes_in_group("ai_rival"):
		if node is RivalDriver:
			_rival_drivers.append(node as RivalDriver)
	_rival_drivers.sort_custom(
		func(first: RivalDriver, second: RivalDriver) -> bool:
			return first.profile.rival_name < second.profile.rival_name
	)
	if _rival_drivers.size() != 5:
		push_error("RaceManager esperaba cinco rivales; encontró %d." % _rival_drivers.size())
		return
	_create_checkpoints()
	_create_start_finish_visual()
	_hide_test_hud()
	_initialized = true
	_prepare_grid_and_countdown()


func _process(delta: float) -> void:
	if not _initialized:
		return

	if race_state == RaceState.COUNTDOWN:
		_countdown_remaining -= delta
		if _countdown_remaining <= 0.0:
			_start_race()
		else:
			countdown_text = str(maxi(1, ceili(_countdown_remaining)))
	elif race_state == RaceState.RACING:
		race_time += delta
		if _go_banner_remaining > 0.0:
			_go_banner_remaining -= delta
			countdown_text = "¡YA!"
		else:
			countdown_text = ""
		_update_standings()
		if _all_participants_finished():
			_finish_race()


func restart_race() -> void:
	if not _initialized:
		return
	if coin_collection_enabled and coin_field != null:
		coin_field.reset_for_race()
	_prepare_grid_and_countdown()


func _prepare_grid_and_countdown() -> void:
	race_state = RaceState.COUNTDOWN
	race_finished = false
	race_time = 0.0
	countdown_text = str(ceili(countdown_duration))
	_countdown_remaining = countdown_duration
	_go_banner_remaining = 0.0
	participant_states.clear()
	_participant_by_id.clear()
	coins_collected_this_race = 0
	coin_value_this_race = 0
	completion_bonus_this_race = 0
	coins_changed.emit(coins_collected_this_race)
	if coin_field != null:
		coin_field.set_collection_active(false)

	var start_position := route.get_waypoint_position(0)
	var previous_position := route.get_waypoint_position(route.previous_index(0))
	var start_tangent := (start_position - previous_position).normalized()
	var grid_right := start_tangent.cross(Vector3.UP).normalized()
	var grid_basis := Basis.looking_at(start_tangent, Vector3.UP)
	var vehicles: Array[CharacterBody3D] = [player_vehicle]
	var grid_slots: Array[Vector2] = [Vector2(0.0, 5.0)]
	for driver in _rival_drivers:
		vehicles.append(driver.car)
		grid_slots.append(_grid_slot_for_rival(driver))

	for index in range(vehicles.size()):
		var vehicle := vehicles[index] as ArcadeVehicleController
		var slot := grid_slots[index]
		var grid_position := (
			start_position
			- start_tangent * slot.y
			+ grid_right * slot.x
		)
		grid_position.y = 0.0
		var spawn_transform := Transform3D(grid_basis, grid_position)
		vehicle.global_transform = spawn_transform
		vehicle.collision_layer = 2
		vehicle.collision_mask = 1
		vehicle.velocity = Vector3.ZERO
		vehicle.forward_speed = 0.0
		vehicle.lateral_speed = 0.0
		vehicle.set_drive_command(0.0, 0.0, 0.0)
		vehicle.set_spawn_transform(spawn_transform)
		vehicle.player_input_enabled = false
		vehicle.force_update_transform()

		var driver: RivalDriver = null
		if index > 0:
			driver = _rival_drivers[index - 1]
			driver.reset_navigation(0)
			driver.set_race_enabled(false)
			driver.set_race_checkpoint_mode(false)

		var participant_name := "JUGADOR"
		if driver != null:
			participant_name = driver.profile.rival_name
		var state := {
			"vehicle": vehicle,
			"driver": driver,
			"label": participant_name,
			"is_player": index == 0,
			"laps_completed": 0,
			"last_checkpoint_index": 0,
			"next_checkpoint_index": 1,
			"has_started": false,
			"grid_position": index + 1,
			"lap_started_at": 0.0,
			"last_lap_time": 0.0,
			"best_lap_time": -1.0,
			"finished": false,
			"finish_time": -1.0,
			"position": index + 1,
		}
		participant_states.append(state)
		_participant_by_id[vehicle.get_instance_id()] = state

	_update_standings()


func _grid_slot_for_rival(driver: RivalDriver) -> Vector2:
	match driver.profile.rival_name:
		"Equilibrado":
			return Vector2(-2.0, 11.0)
		"Agresivo":
			return Vector2(2.0, 17.0)
		"Conservador":
			return Vector2(-1.0, 23.0)
		"Rápido en rectas":
			return Vector2(1.0, 29.0)
		"Cuidadoso en curvas":
			return Vector2(0.0, 35.0)
		_:
			return Vector2(0.0, 35.0)


func _start_race() -> void:
	race_state = RaceState.RACING
	race_time = 0.0
	countdown_text = "¡YA!"
	_go_banner_remaining = 0.8
	for state in participant_states:
		var vehicle := state["vehicle"] as ArcadeVehicleController
		vehicle.player_input_enabled = state["is_player"]
		vehicle.set_drive_command(0.0, 0.0, 0.0)
		if not state["is_player"]:
			var driver := state["driver"] as RivalDriver
			driver.set_race_enabled(true)
			driver.set_race_checkpoint_mode(true)
	if coin_collection_enabled and coin_field != null:
		coin_field.set_collection_active(true)


func _create_checkpoints() -> void:
	for existing_checkpoint in checkpoint_areas:
		if is_instance_valid(existing_checkpoint):
			existing_checkpoint.queue_free()
	checkpoint_areas.clear()

	var checkpoint_count := route.get_waypoint_count()
	for index in range(checkpoint_count):
		var previous_position := route.get_waypoint_position(
			route.previous_index(index)
		)
		var checkpoint_position := route.get_waypoint_position(index)
		var tangent := checkpoint_position - previous_position
		tangent.y = 0.0
		if tangent.length_squared() < 0.001:
			tangent = Vector3.FORWARD

		var checkpoint := Area3D.new()
		checkpoint.name = "Checkpoint_%02d" % index
		checkpoint.collision_layer = 0
		checkpoint.collision_mask = 2
		checkpoint.monitoring = true
		checkpoint.position = checkpoint_position
		checkpoint.basis = Basis.looking_at(-tangent.normalized(), Vector3.UP)

		var collision := CollisionShape3D.new()
		var gate_shape := BoxShape3D.new()
		gate_shape.size = Vector3(checkpoint_gate_width, 4.0, 1.2)
		collision.shape = gate_shape
		checkpoint.add_child(collision)
		checkpoint.body_entered.connect(
			_on_checkpoint_body_entered.bind(index)
		)
		add_child(checkpoint)
		checkpoint_areas.append(checkpoint)


func _create_start_finish_visual() -> void:
	var old_visual := get_node_or_null("StartFinishVisual")
	if old_visual != null:
		old_visual.queue_free()

	var visual_root := Node3D.new()
	visual_root.name = "StartFinishVisual"
	var start_position := route.get_waypoint_position(0)
	var previous_position := route.get_waypoint_position(
		route.previous_index(0)
	)
	var tangent := (start_position - previous_position).normalized()
	visual_root.global_transform = Transform3D(
		Basis.looking_at(-tangent, Vector3.UP),
		start_position + Vector3.UP * 0.04
	)
	add_child(visual_root)

	var black_material := StandardMaterial3D.new()
	black_material.albedo_color = Color(0.035, 0.04, 0.045, 1)
	var white_material := StandardMaterial3D.new()
	white_material.albedo_color = Color(0.95, 0.95, 0.9, 1)
	var tile_mesh := BoxMesh.new()
	tile_mesh.size = Vector3(1.1, 0.045, 0.65)

	for tile_index in range(22):
		var tile := MeshInstance3D.new()
		tile.name = "FinishTile_%02d" % tile_index
		tile.mesh = tile_mesh
		tile.material_override = (
			white_material if tile_index % 2 == 0 else black_material
		)
		tile.position = Vector3((tile_index - 10.5) * 1.1, 0.0, 0.0)
		visual_root.add_child(tile)


func _hide_test_hud() -> void:
	var debug_hud := get_node_or_null(
		"../AITestTrack/VehicleTestTrack/VehicleTestHUD"
	) as CanvasLayer
	if debug_hud != null:
		debug_hud.visible = false


func _on_checkpoint_body_entered(body: Node3D, checkpoint_index: int) -> void:
	if body is CharacterBody3D:
		register_checkpoint(body as CharacterBody3D, checkpoint_index)


func register_checkpoint(
	vehicle: CharacterBody3D,
	checkpoint_index: int,
	validate_direction: bool = true
) -> bool:
	if race_state != RaceState.RACING or route.get_waypoint_count() == 0:
		checkpoint_debug_counts["not_racing"] += 1
		return false
	var state_variant: Variant = _participant_by_id.get(
		vehicle.get_instance_id(),
		null
	)
	if state_variant == null:
		checkpoint_debug_counts["not_registered"] += 1
		return false
	var state: Dictionary = state_variant
	if state["finished"] or checkpoint_index != state["next_checkpoint_index"]:
		checkpoint_debug_counts["wrong_order"] += 1
		return false

	var checkpoint_position := route.get_waypoint_position(checkpoint_index)
	if vehicle.global_position.distance_to(checkpoint_position) > checkpoint_validation_radius:
		checkpoint_debug_counts["too_far"] += 1
		return false

	if validate_direction:
		var previous_position := route.get_waypoint_position(
			route.previous_index(checkpoint_index)
		)
		var direction := checkpoint_position - previous_position
		direction.y = 0.0
		if direction.length_squared() < 0.001:
			return false
		var forward_progress := Vector3(
			vehicle.velocity.x,
			0.0,
			vehicle.velocity.z
		).dot(direction.normalized())
		if forward_progress < 0.2:
			checkpoint_debug_counts["wrong_direction"] += 1
			return false
	checkpoint_debug_counts["accepted"] += 1

	state["last_checkpoint_index"] = checkpoint_index
	state["next_checkpoint_index"] = route.next_index(checkpoint_index)
	state["has_started"] = true
	if checkpoint_index == 0:
		state["laps_completed"] += 1
		var lap_time := race_time - float(state["lap_started_at"])
		state["last_lap_time"] = lap_time
		if float(state["best_lap_time"]) < 0.0 or lap_time < float(state["best_lap_time"]):
			state["best_lap_time"] = lap_time
		state["lap_started_at"] = race_time
		if int(state["laps_completed"]) >= laps_to_complete:
			state["finished"] = true
			state["finish_time"] = race_time
			vehicle.player_input_enabled = false
			vehicle.set_drive_command(0.0, 0.0, 0.0)
			vehicle.velocity = Vector3.ZERO
			var driver := state["driver"] as RivalDriver
			if driver != null:
				driver.set_race_enabled(false)
				driver.set_race_checkpoint_mode(false)
			if bool(state["is_player"]):
				_award_completion_bonus()
				_record_player_profile(state)
				if coin_field != null:
					coin_field.set_collection_active(false)

	_update_standings()
	if _all_participants_finished():
		_finish_race()
	return true


func get_player_state() -> Dictionary:
	return _participant_by_id.get(player_vehicle.get_instance_id(), {})


func get_participant_state(vehicle: CharacterBody3D) -> Dictionary:
	var state_variant: Variant = _participant_by_id.get(vehicle.get_instance_id(), null)
	if state_variant == null:
		return {}
	return state_variant as Dictionary


func get_player_position() -> int:
	var state := get_player_state()
	return int(state.get("position", participant_states.size()))


func get_player_lap_time() -> float:
	var state := get_player_state()
	if state.is_empty():
		return 0.0
	if state["finished"]:
		return float(state["last_lap_time"])
	return race_time - float(state["lap_started_at"])


func get_results_text() -> String:
	var lines := PackedStringArray()
	lines.append("RESULTADOS")
	lines.append("MONEDAS RECOGIDAS: %03d" % coins_collected_this_race)
	lines.append("VALOR DE RECOGIDAS: %03d" % coin_value_this_race)
	lines.append("BONO DE META: %03d" % completion_bonus_this_race)
	lines.append(
		"TOTAL GANADO: %03d"
		% (coin_value_this_race + completion_bonus_this_race)
	)
	lines.append("SALDO PERSISTENTE: %03d" % CoinBank.get_balance())
	for index in range(participant_states.size()):
		var state: Dictionary = participant_states[index]
		var time_value := (
			float(state["finish_time"])
			if state["finished"]
			else race_time
		)
		var status := "META" if state["finished"] else "EN CARRERA"
		lines.append(
			"%d. %s — %s — %s"
			% [index + 1, state["label"], status, format_time(time_value)]
		)
	return "\n".join(lines)


func _on_coin_collected(_coin_id: String, value: int) -> void:
	if race_state != RaceState.RACING or value <= 0:
		return
	var player_state := get_player_state()
	if player_state.is_empty() or bool(player_state.get("finished", false)):
		return
	coin_value_this_race += value


func _on_coin_touched(_coin_id: String) -> void:
	if race_state != RaceState.RACING:
		return
	var player_state := get_player_state()
	if player_state.is_empty() or bool(player_state.get("finished", false)):
		return
	coins_collected_this_race += 1
	coins_changed.emit(coins_collected_this_race)


func _award_completion_bonus() -> void:
	if completion_bonus_coins <= 0 or race_reward_id.is_empty():
		return
	var reward_id := "%s:completion" % race_reward_id
	if CoinBank.try_claim_reward(reward_id, completion_bonus_coins):
		completion_bonus_this_race = completion_bonus_coins


func _record_player_profile(player_state: Dictionary) -> void:
	var profile := get_node_or_null("/root/PlayerProfile") as PersistentPlayerProfile
	if profile == null:
		return
	if profile.save_path == PersistentPlayerProfile.DEFAULT_SAVE_PATH:
		var current := get_tree().current_scene
		if current != null and current.scene_file_path.begins_with("res://tests/"):
			return
	_update_standings()
	profile.record_race_result(
		race_reward_id,
		int(player_state.get("position", 1)),
		float(player_state.get("finish_time", race_time)),
		float(player_state.get("best_lap_time", -1.0))
	)


func get_expected_checkpoint(vehicle: CharacterBody3D) -> int:
	var state: Dictionary = _participant_by_id.get(vehicle.get_instance_id(), {})
	return int(state.get("next_checkpoint_index", -1))


func get_completed_laps(vehicle: CharacterBody3D) -> int:
	var state: Dictionary = _participant_by_id.get(vehicle.get_instance_id(), {})
	return int(state.get("laps_completed", 0))


func get_checkpoint_position(checkpoint_index: int) -> Vector3:
	return route.get_waypoint_position(checkpoint_index)


func get_checkpoint_tangent(checkpoint_index: int) -> Vector3:
	var from := route.get_waypoint_position(route.previous_index(checkpoint_index))
	var to := route.get_waypoint_position(checkpoint_index)
	var tangent := to - from
	tangent.y = 0.0
	return tangent.normalized()


func _update_standings() -> void:
	if race_state == RaceState.COUNTDOWN:
		for grid_index in range(participant_states.size()):
			participant_states[grid_index]["position"] = grid_index + 1
		return

	participant_states.sort_custom(_compare_participants)
	for index in range(participant_states.size()):
		participant_states[index]["position"] = index + 1


func _compare_participants(first: Dictionary, second: Dictionary) -> bool:
	var first_progress := _participant_progress(first)
	var second_progress := _participant_progress(second)
	if not is_equal_approx(first_progress, second_progress):
		return first_progress > second_progress

	if first["finished"] and second["finished"]:
		return float(first["finish_time"]) < float(second["finish_time"])
	if first["finished"] != second["finished"]:
		return bool(first["finished"])
	return String(first["label"]) < String(second["label"])


func _participant_progress(state: Dictionary) -> float:
	if state["finished"]:
		return float(laps_to_complete * route.get_waypoint_count()) + 1.0
	if not state["has_started"]:
		return 1.0 - float(state["grid_position"]) * 0.001

	var checkpoint_count := route.get_waypoint_count()
	var last_checkpoint := int(state["last_checkpoint_index"])
	var next_checkpoint := int(state["next_checkpoint_index"])
	var segment_start := route.get_waypoint_position(last_checkpoint)
	var segment_end := route.get_waypoint_position(next_checkpoint)
	var segment := segment_end - segment_start
	var length_squared := segment.length_squared()
	if length_squared < 0.001:
		return float(int(state["laps_completed"] * checkpoint_count + last_checkpoint))

	var vehicle := state["vehicle"] as CharacterBody3D
	var fraction := clampf(
		(vehicle.global_position - segment_start).dot(segment) / length_squared,
		0.0,
		0.99
	)
	return (
		float(int(state["laps_completed"]) * checkpoint_count + last_checkpoint)
		+ fraction
	)


func _all_participants_finished() -> bool:
	if participant_states.is_empty():
		return false
	for state in participant_states:
		if not state["finished"]:
			return false
	return true


func _finish_race() -> void:
	race_state = RaceState.FINISHED
	race_finished = true
	countdown_text = ""
	if coin_field != null:
		coin_field.set_collection_active(false)
	for state in participant_states:
		var vehicle := state["vehicle"] as ArcadeVehicleController
		vehicle.player_input_enabled = false
		vehicle.set_drive_command(0.0, 0.0, 0.0)
		vehicle.velocity = Vector3.ZERO
		var driver := state["driver"] as RivalDriver
		if driver != null:
			driver.set_race_enabled(false)
			driver.set_race_checkpoint_mode(false)
	_update_standings()
	race_completed.emit(get_results_text())


func format_time(time_value: float) -> String:
	var minutes := int(floor(time_value / 60.0))
	var seconds := fmod(time_value, 60.0)
	return "%02d:%05.2f" % [minutes, seconds]
