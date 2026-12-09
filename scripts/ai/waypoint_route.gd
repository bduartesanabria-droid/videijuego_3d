extends Node3D
class_name WaypointRoute

@export var closed_loop: bool = true

var _waypoints: Array[Marker3D] = []


func _ready() -> void:
	_waypoints.clear()
	for child in get_children():
		if child is Marker3D:
			_waypoints.append(child as Marker3D)

	if _waypoints.size() < 3:
		push_error("WaypointRoute necesita al menos tres Marker3D.")


func get_waypoint_count() -> int:
	return _waypoints.size()


func get_waypoint_position(index: int) -> Vector3:
	if _waypoints.is_empty():
		return global_position
	return _waypoints[posmod(index, _waypoints.size())].global_position


func next_index(index: int) -> int:
	if _waypoints.is_empty():
		return 0
	if closed_loop:
		return posmod(index + 1, _waypoints.size())
	return mini(index + 1, _waypoints.size() - 1)


func previous_index(index: int) -> int:
	if _waypoints.is_empty():
		return 0
	if closed_loop:
		return posmod(index - 1, _waypoints.size())
	return maxi(index - 1, 0)
