extends WaypointRoute
class_name GreenValleyRoute

@export var waypoint_positions: PackedVector3Array = PackedVector3Array()


func _enter_tree() -> void:
	for index in range(waypoint_positions.size()):
		var marker := Marker3D.new()
		marker.name = "Waypoint%02d" % index
		marker.position = waypoint_positions[index]
		add_child(marker)
