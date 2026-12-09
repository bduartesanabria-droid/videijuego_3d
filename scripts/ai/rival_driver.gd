extends Node3D
class_name RivalDriver

signal waypoint_reached(waypoint_index: int)

@export var profile: RivalProfile
@export var route_path: NodePath = NodePath("../Waypoints")
@export var car_path: NodePath = NodePath("Car")
@export var starting_waypoint_index: int = 0

var car: ArcadeVehicleController
var route: WaypointRoute
var current_waypoint_index: int = 0
var navigation_target_position: Vector3 = Vector3.ZERO
var target_angle: float = 0.0
var target_speed: float = 0.0
var steering_command: float = 0.0
var obstacle_avoidance_active: bool = false
var obstacle_left_clear: bool = false
var obstacle_right_clear: bool = false
var obstacle_avoidance_steering: float = 0.0
var off_route: bool = false
var nearest_route_distance: float = 0.0
var recovery_count: int = 0
var race_enabled: bool = true
var race_checkpoint_mode: bool = false

var _last_position: Vector3
var _stuck_timer: float = 0.0
var _recovery_timer: float = 0.0
var _recovery_steering: float = 0.0
var _recovery_attempts: int = 0


func _ready() -> void:
	car = get_node_or_null(car_path) as ArcadeVehicleController
	route = get_node_or_null(route_path) as WaypointRoute
	if car == null or route == null or profile == null:
		push_error("%s necesita coche, ruta y perfil." % name)
		set_physics_process(false)
		return
	if route.get_waypoint_count() < 3:
		push_error("%s recibió una ruta sin suficientes waypoints." % name)
		set_physics_process(false)
		return

	add_to_group("ai_rival")
	car.add_to_group("race_vehicle")
	car.player_input_enabled = false
	car.max_forward_speed = minf(car.max_forward_speed, profile.max_speed)
	car.turn_rate *= 2.2
	car.max_steering_angle_deg = minf(car.max_steering_angle_deg, 28.0)
	car.steering_reference_speed = minf(car.steering_reference_speed, 16.0)
	current_waypoint_index = posmod(
		starting_waypoint_index,
		route.get_waypoint_count()
	)
	_apply_paint_color()
	_last_position = car.global_position


func _physics_process(delta: float) -> void:
	if not is_instance_valid(car) or not is_instance_valid(route):
		return

	if car.global_position.y < -2.0:
		_recover_to_route()
		return

	if not race_enabled:
		car.set_drive_command(0.0, 0.0, 0.0)
		_last_position = car.global_position
		return

	if _recovery_timer > 0.0:
		_recovery_timer = maxf(_recovery_timer - delta, 0.0)
		car.set_drive_command(0.0, 1.0, _recovery_steering, false, true)
		_last_position = car.global_position
		return

	_advance_waypoints()
	navigation_target_position = _lane_adjusted_waypoint(current_waypoint_index)
	var nearest_route_point := _find_nearest_route_point()
	nearest_route_distance = float(nearest_route_point["distance"])
	off_route = nearest_route_distance > profile.route_recovery_distance
	if off_route:
		navigation_target_position = nearest_route_point["target"]
		if not race_checkpoint_mode:
			current_waypoint_index = int(nearest_route_point["next_waypoint"])
	var local_target := car.global_basis.inverse() * (
		navigation_target_position - car.global_position
	)
	target_angle = atan2(local_target.x, -local_target.z)
	steering_command = clampf(
		-target_angle * profile.steering_gain,
		-1.0,
		1.0
	)

	target_speed = _calculate_corner_speed()
	if off_route:
		target_speed = minf(target_speed, profile.route_recovery_speed)
	var heading_slowdown := clampf(
		(absf(target_angle) - 0.25) / 1.3,
		0.0,
		1.0
	)
	target_speed = lerpf(
		target_speed,
		profile.corner_speed,
		heading_slowdown
	)
	if heading_slowdown > 0.6:
		target_speed = minf(target_speed, 3.5)
	obstacle_avoidance_active = false
	var obstacle := _detect_obstacle()
	if not obstacle.is_empty():
		obstacle_avoidance_active = true
		var avoidance_steering: float = obstacle["steering"]
		var urgency: float = obstacle["urgency"]
		steering_command = lerpf(
			steering_command,
			avoidance_steering,
			urgency
		)
		target_speed = minf(target_speed, profile.obstacle_speed)

	var speed_error := target_speed - car.forward_speed
	var throttle := clampf(speed_error * profile.acceleration_gain, 0.0, 1.0)
	var brake := clampf(-speed_error * profile.braking_gain, 0.0, 1.0)
	car.set_drive_command(throttle, brake, steering_command)
	_update_stuck_state(delta, throttle, navigation_target_position)


func _find_nearest_route_point(search_all_segments: bool = false) -> Dictionary:
	var best_distance := INF
	var best_position := car.global_position
	var best_tangent := Vector3.FORWARD
	var best_segment_index := current_waypoint_index
	var best_route_height := car.global_position.y
	var vehicle_position := car.global_position
	vehicle_position.y = 0.0
	var segment_candidates := (
		range(route.get_waypoint_count())
		if search_all_segments
		else range(-2, 3)
	)
	for offset in segment_candidates:
		var index: int = (
			offset
			if search_all_segments
			else posmod(
				current_waypoint_index + offset - 1,
				route.get_waypoint_count()
			)
		)
		var start_with_height := route.get_waypoint_position(index)
		var end_with_height := route.get_waypoint_position(route.next_index(index))
		var start := Vector3(start_with_height.x, 0.0, start_with_height.z)
		var end := Vector3(end_with_height.x, 0.0, end_with_height.z)
		var segment := end - start
		var length_squared := segment.length_squared()
		if length_squared < 0.001:
			continue
		var fraction := clampf(
			(vehicle_position - start).dot(segment) / length_squared,
			0.0,
			1.0
		)
		var candidate := start + segment * fraction
		var distance := vehicle_position.distance_to(candidate)
		if distance < best_distance:
			best_distance = distance
			best_position = candidate
			best_tangent = segment.normalized()
			best_segment_index = index
			best_route_height = lerpf(
				start_with_height.y,
				end_with_height.y,
				fraction
			)

	return {
		"target": best_position + best_tangent * 3.0 + Vector3.UP * best_route_height,
		"closest_position": best_position,
		"closest_height": best_route_height,
		"distance": best_distance,
		"next_waypoint": route.next_index(best_segment_index),
		"segment_index": best_segment_index,
	}


func _advance_waypoints() -> void:
	for _step in range(route.get_waypoint_count()):
		var waypoint_position := _lane_adjusted_waypoint(current_waypoint_index)
		var reached_waypoint := false
		if race_checkpoint_mode:
			var previous_position := _lane_adjusted_waypoint(
				route.previous_index(current_waypoint_index)
			)
			var incoming := waypoint_position - previous_position
			incoming.y = 0.0
			if incoming.length_squared() > 0.001:
				incoming = incoming.normalized()
				var from_waypoint := car.global_position - waypoint_position
				from_waypoint.y = 0.0
				var along_track := from_waypoint.dot(incoming)
				var lateral_distance := (
					from_waypoint - incoming * along_track
				).length()
				reached_waypoint = (
					along_track >= 0.0
					and lateral_distance <= profile.waypoint_radius
				)
		else:
			var to_waypoint := waypoint_position - car.global_position
			var distance := to_waypoint.length()
			var local_waypoint := car.global_basis.inverse() * to_waypoint
			reached_waypoint = distance <= profile.waypoint_radius or (
				local_waypoint.z > 0.0
				and distance <= maxf(profile.waypoint_radius * 2.8, 10.0)
			)

		if reached_waypoint:
			var reached_index := current_waypoint_index
			current_waypoint_index = route.next_index(current_waypoint_index)
			if race_checkpoint_mode:
				waypoint_reached.emit(reached_index)
				break
		else:
			break


func _lane_adjusted_waypoint(index: int) -> Vector3:
	var waypoint := route.get_waypoint_position(index)
	if is_zero_approx(profile.lane_offset):
		return waypoint
	var following := route.get_waypoint_position(route.next_index(index))
	var tangent := following - waypoint
	tangent.y = 0.0
	if tangent.length_squared() < 0.001:
		return waypoint
	return waypoint + tangent.normalized().cross(Vector3.UP) * profile.lane_offset


func set_race_enabled(enabled: bool) -> void:
	race_enabled = enabled
	if is_instance_valid(car):
		car.set_drive_command(0.0, 0.0, 0.0)
		_last_position = car.global_position
	_stuck_timer = 0.0
	_recovery_timer = 0.0


func set_race_checkpoint_mode(enabled: bool) -> void:
	race_checkpoint_mode = enabled


func reset_navigation(waypoint_index: int = 0) -> void:
	starting_waypoint_index = waypoint_index
	if is_instance_valid(route) and route.get_waypoint_count() > 0:
		current_waypoint_index = posmod(waypoint_index, route.get_waypoint_count())
	_stuck_timer = 0.0
	_recovery_timer = 0.0
	_recovery_attempts = 0
	if is_instance_valid(car):
		_last_position = car.global_position


func _calculate_corner_speed() -> float:
	var previous_position := route.get_waypoint_position(
		route.previous_index(current_waypoint_index)
	)
	var corner_position := route.get_waypoint_position(current_waypoint_index)
	var next_position := route.get_waypoint_position(
		route.next_index(current_waypoint_index)
	)
	var incoming := corner_position - previous_position
	var outgoing := next_position - corner_position
	incoming.y = 0.0
	outgoing.y = 0.0
	if incoming.length_squared() < 0.001 or outgoing.length_squared() < 0.001:
		return profile.cruise_speed

	var turn_angle: float = acos(
		clampf(
			incoming.normalized().dot(outgoing.normalized()),
			-1.0,
			1.0
		)
	)
	var turn_severity := clampf(turn_angle / (PI * 0.5), 0.0, 1.0)
	turn_severity *= profile.corner_slowdown
	return lerpf(profile.cruise_speed, profile.corner_speed, turn_severity)


func _detect_obstacle() -> Dictionary:
	var forward := -car.global_basis.z
	var right := car.global_basis.x
	var ray_origin := car.global_position + Vector3.UP * 0.65 + forward * 1.4
	var center_hit := _raycast_ai_obstacle(
		ray_origin,
		forward,
		profile.obstacle_lookahead
	)
	if center_hit.is_empty():
		return {}

	var hit_position: Vector3 = center_hit["position"]
	var distance := ray_origin.distance_to(hit_position)
	var side_origin_offset := right * 1.5
	var left_clear := _raycast_ai_obstacle(
		ray_origin - side_origin_offset,
		forward,
		profile.obstacle_lookahead
	).is_empty()
	var right_clear := _raycast_ai_obstacle(
		ray_origin + side_origin_offset,
		forward,
		profile.obstacle_lookahead
	).is_empty()
	obstacle_left_clear = left_clear
	obstacle_right_clear = right_clear

	var avoidance_steering := 0.0
	if left_clear and right_clear:
		avoidance_steering = (
			profile.obstacle_steering
			if profile.lane_offset <= 0.0
			else -profile.obstacle_steering
		)
	elif left_clear:
		avoidance_steering = profile.obstacle_steering
	elif right_clear:
		avoidance_steering = -profile.obstacle_steering
	obstacle_avoidance_steering = avoidance_steering

	var urgency := clampf(
		1.0 - distance / profile.obstacle_lookahead,
		0.35,
		1.0
	)
	return {
		"position": hit_position,
		"steering": avoidance_steering,
		"urgency": urgency,
	}


func _raycast_ai_obstacle(
	origin: Vector3,
	direction: Vector3,
	distance: float
) -> Dictionary:
	var excluded_rids: Array[RID] = []
	for vehicle in get_tree().get_nodes_in_group("race_vehicle"):
		if vehicle is CollisionObject3D:
			excluded_rids.append((vehicle as CollisionObject3D).get_rid())

	var query := PhysicsRayQueryParameters3D.create(
		origin,
		origin + direction.normalized() * distance,
		1,
		excluded_rids
	)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return {}
	var collider := hit.get("collider") as Node
	if collider == null or not collider.is_in_group("ai_obstacle"):
		return {}
	return hit


func _update_stuck_state(
	delta: float,
	throttle: float,
	target_position: Vector3
) -> void:
	var movement := car.global_position.distance_to(_last_position)
	if movement < 0.025 and absf(car.forward_speed) < 1.0 and throttle > 0.35:
		_stuck_timer += delta
	else:
		_stuck_timer = maxf(_stuck_timer - delta * 0.5, 0.0)
		if movement > 0.35:
			_recovery_attempts = 0

	_last_position = car.global_position
	if _stuck_timer < profile.stuck_timeout:
		return

	_stuck_timer = 0.0
	recovery_count += 1
	_recovery_attempts += 1
	if _recovery_attempts > profile.max_recovery_attempts:
		_recover_to_route()
		return

	var local_target := car.global_basis.inverse() * (
		target_position - car.global_position
	)
	_recovery_steering = signf(local_target.x) * 0.7
	if is_zero_approx(_recovery_steering):
		_recovery_steering = 0.65
	_recovery_timer = profile.recovery_reverse_duration


func _recover_to_route() -> void:
	var nearest := _find_nearest_route_point(true)
	var segment_index := int(nearest["segment_index"])
	current_waypoint_index = route.next_index(segment_index)
	var segment_start := route.get_waypoint_position(segment_index)
	var segment_end := route.get_waypoint_position(route.next_index(segment_index))
	var tangent := segment_end - segment_start
	tangent.y = 0.0
	if tangent.length_squared() < 0.001:
		tangent = -car.global_basis.z
	tangent = tangent.normalized()
	var right := tangent.cross(Vector3.UP)
	var recovered_position: Vector3 = nearest["closest_position"] - tangent * 3.0
	recovered_position += right * profile.lane_offset
	recovered_position.y = float(nearest["closest_height"]) + 0.05
	car.global_transform = Transform3D(
		Basis.looking_at(tangent, Vector3.UP),
		recovered_position
	)
	car.velocity = Vector3.ZERO
	car.forward_speed = 0.0
	car.lateral_speed = 0.0
	car.set_drive_command(0.0, 0.0, 0.0)
	car.force_update_transform()
	_recovery_attempts = 0
	_recovery_timer = 0.0
	_stuck_timer = 0.0
	_last_position = car.global_position


func _apply_paint_color() -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = profile.paint_color
	paint.roughness = 0.48
	paint.metallic = 0.18
	for mesh_name in ["Body", "Cabin", "Hood", "Trunk", "Roof"]:
		var mesh := car.get_node_or_null("Visuals/" + mesh_name) as MeshInstance3D
		if mesh != null:
			mesh.material_override = paint
