extends Node3D
class_name GreenValleyTrackBuilder

@export var route_path: NodePath = NodePath("../Rivals/Waypoints")
@export var tree_scene: PackedScene = preload("res://scenes/tracks/low_poly_tree.tscn")
@export_range(16.0, 30.0, 1.0) var road_width: float = 22.0
@export_range(3, 10, 1) var samples_per_waypoint: int = 6
@export_range(1.0, 4.0, 0.5) var barrier_height: float = 1.2
@export var forest_seed: int = 7062026

var route: WaypointRoute
var road_mesh_instance: MeshInstance3D
var road_collision_body: StaticBody3D
var barrier_collision_body: StaticBody3D
var generated_sample_count: int = 0
var generated_tree_count: int = 0

var _samples: Array[Vector3] = []
var _generated_root: Node3D
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	route = get_node_or_null(route_path) as WaypointRoute
	if route == null or route.get_waypoint_count() < 8:
		push_error("GreenValleyTrackBuilder necesita una ruta cerrada válida.")
		set_process(false)
		return
	_random.seed = forest_seed
	_samples = _sample_route()
	generated_sample_count = _samples.size()
	_generated_root = Node3D.new()
	_generated_root.name = "GeneratedGreenValley"
	add_child(_generated_root)

	_build_road()
	_build_curbs()
	_build_markings()
	_build_barriers()
	_build_forest()
	_build_mountains()


func _sample_route() -> Array[Vector3]:
	var result: Array[Vector3] = []
	var point_count := route.get_waypoint_count()
	for index in range(point_count):
		var p0 := route.get_waypoint_position(route.previous_index(index))
		var p1 := route.get_waypoint_position(index)
		var p2 := route.get_waypoint_position(route.next_index(index))
		var p3 := route.get_waypoint_position(route.next_index(route.next_index(index)))
		p0.y = 0.03
		p1.y = 0.03
		p2.y = 0.03
		p3.y = 0.03

		for step in range(samples_per_waypoint):
			var t := float(step) / float(samples_per_waypoint)
			var t2 := t * t
			var t3 := t2 * t
			var point := 0.5 * (
				2.0 * p1
				+ (-p0 + p2) * t
				+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
				+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
			)
			point.y = 0.03
			result.append(point)
	return result


func _tangent_at(index: int) -> Vector3:
	var previous := _samples[posmod(index - 1, _samples.size())]
	var following := _samples[posmod(index + 1, _samples.size())]
	var tangent := following - previous
	tangent.y = 0.0
	if tangent.length_squared() < 0.001:
		return Vector3.FORWARD
	return tangent.normalized()


func _build_road() -> void:
	var shoulder_material := _material(Color(0.31, 0.32, 0.29, 1))
	var road_material := _material(Color(0.105, 0.12, 0.13, 1))
	_add_ribbon("PavedShoulder", road_width + 4.0, 0.0, 0.012, shoulder_material)
	road_mesh_instance = _add_ribbon(
		"RaceSurface",
		road_width,
		0.0,
		0.035,
		road_material
	)
	var faces := _ribbon_faces(road_width, 0.0, 0.035)
	road_collision_body = _static_body_with_faces("RoadCollision", faces)


func _add_ribbon(
	node_name: String,
	width: float,
	lateral_offset: float,
	height: float,
	material: Material
) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var distance_along := 0.0
	for index in range(_samples.size()):
		var next_index := (index + 1) % _samples.size()
		var start := _samples[index]
		var finish := _samples[next_index]
		var segment_length := start.distance_to(finish)
		var tangent := _tangent_at(index)
		var next_tangent := _tangent_at(next_index)
		var start_right := tangent.cross(Vector3.UP).normalized()
		var finish_right := next_tangent.cross(Vector3.UP).normalized()
		var start_center := start + start_right * lateral_offset + Vector3.UP * height
		var finish_center := finish + finish_right * lateral_offset + Vector3.UP * height
		var half_width := width * 0.5
		var a := start_center - start_right * half_width
		var b := start_center + start_right * half_width
		var c := finish_center - finish_right * half_width
		var d := finish_center + finish_right * half_width
		_emit_quad(surface, a, b, c, d, Vector3.UP, distance_along, segment_length)
		distance_along += segment_length

	var mesh := surface.commit()
	mesh.surface_set_material(0, material)
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	mesh_instance.mesh = mesh
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_generated_root.add_child(mesh_instance)
	return mesh_instance


func _ribbon_faces(width: float, lateral_offset: float, height: float) -> PackedVector3Array:
	var faces := PackedVector3Array()
	for index in range(_samples.size()):
		var next_index := (index + 1) % _samples.size()
		var start := _samples[index]
		var finish := _samples[next_index]
		var start_right := _tangent_at(index).cross(Vector3.UP).normalized()
		var finish_right := _tangent_at(next_index).cross(Vector3.UP).normalized()
		var start_center := start + start_right * lateral_offset + Vector3.UP * height
		var finish_center := finish + finish_right * lateral_offset + Vector3.UP * height
		var half_width := width * 0.5
		var a := start_center - start_right * half_width
		var b := start_center + start_right * half_width
		var c := finish_center - finish_right * half_width
		var d := finish_center + finish_right * half_width
		_append_double_sided_quad(faces, a, b, c, d)
	return faces


func _build_curbs() -> void:
	var red_surface := SurfaceTool.new()
	var white_surface := SurfaceTool.new()
	red_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	white_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var red_material := _material(Color(0.82, 0.16, 0.1, 1))
	var white_material := _material(Color(0.9, 0.91, 0.84, 1))
	var distance_along := 0.0
	for index in range(_samples.size()):
		var next_index := (index + 1) % _samples.size()
		var start := _samples[index]
		var finish := _samples[next_index]
		var segment_length := start.distance_to(finish)
		var stripe_is_red := int(floor(distance_along / 4.0)) % 2 == 0
		var surface := red_surface if stripe_is_red else white_surface
		for side: float in [-1.0, 1.0]:
			var start_right := _tangent_at(index).cross(Vector3.UP).normalized()
			var finish_right := _tangent_at(next_index).cross(Vector3.UP).normalized()
			var start_center := start + start_right * side * (road_width * 0.5 - 0.55)
			var finish_center := finish + finish_right * side * (road_width * 0.5 - 0.55)
			var outer_direction := side
			var a := start_center - start_right * outer_direction * 0.45 + Vector3.UP * 0.06
			var b := start_center + start_right * outer_direction * 0.45 + Vector3.UP * 0.06
			var c := finish_center - finish_right * outer_direction * 0.45 + Vector3.UP * 0.06
			var d := finish_center + finish_right * outer_direction * 0.45 + Vector3.UP * 0.06
			_emit_quad(surface, a, b, c, d, Vector3.UP, distance_along, segment_length)
		distance_along += segment_length
	_add_surface("CurbRed", red_surface, red_material)
	_add_surface("CurbWhite", white_surface, white_material)


func _build_markings() -> void:
	var edge_material := _material(Color(0.92, 0.93, 0.86, 1))
	_add_ribbon("LeftEdgeLine", 0.18, -(road_width * 0.5 - 1.05), 0.075, edge_material)
	_add_ribbon("RightEdgeLine", 0.18, road_width * 0.5 - 1.05, 0.075, edge_material)

	var centerline := SurfaceTool.new()
	centerline.begin(Mesh.PRIMITIVE_TRIANGLES)
	var marking_material := _material(Color(0.96, 0.78, 0.26, 1))
	var distance_along := 0.0
	for index in range(_samples.size()):
		var next_index := (index + 1) % _samples.size()
		var start := _samples[index]
		var finish := _samples[next_index]
		var segment_length := start.distance_to(finish)
		if fposmod(distance_along, 16.0) < 9.0:
			var start_right := _tangent_at(index).cross(Vector3.UP).normalized()
			var finish_right := _tangent_at(next_index).cross(Vector3.UP).normalized()
			var a := start - start_right * 0.12 + Vector3.UP * 0.08
			var b := start + start_right * 0.12 + Vector3.UP * 0.08
			var c := finish - finish_right * 0.12 + Vector3.UP * 0.08
			var d := finish + finish_right * 0.12 + Vector3.UP * 0.08
			_emit_quad(centerline, a, b, c, d, Vector3.UP, distance_along, segment_length)
		distance_along += segment_length
	_add_surface("CenterMarkings", centerline, marking_material)


func _build_barriers() -> void:
	var barrier_surface := SurfaceTool.new()
	barrier_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var barrier_faces := PackedVector3Array()
	var barrier_material := _material(Color(0.25, 0.31, 0.29, 1))
	var height := barrier_height
	var half_width := road_width * 0.5

	for index in range(_samples.size()):
		var next_index := (index + 1) % _samples.size()
		var start := _samples[index]
		var finish := _samples[next_index]
		var start_right := _tangent_at(index).cross(Vector3.UP).normalized()
		var finish_right := _tangent_at(next_index).cross(Vector3.UP).normalized()
		for side: float in [-1.0, 1.0]:
			var start_inner := start + start_right * side * (half_width + 0.65)
			var finish_inner := finish + finish_right * side * (half_width + 0.65)
			var start_outer := start + start_right * side * (half_width + 1.25)
			var finish_outer := finish + finish_right * side * (half_width + 1.25)
			var bottom := Vector3.UP * 0.05
			var top := Vector3.UP * height

			var a := start_inner + bottom
			var b := start_inner + top
			var c := finish_inner + top
			var d := finish_inner + bottom
			var inside_normal := -start_right * side
			if side < 0.0:
				_emit_quad(barrier_surface, a, d, c, b, inside_normal, 0.0, 1.0)
				_append_double_sided_quad(barrier_faces, a, d, c, b)
			else:
				_emit_quad(barrier_surface, a, b, c, d, inside_normal, 0.0, 1.0)
				_append_double_sided_quad(barrier_faces, a, b, c, d)

			var top_a := start_inner + top
			var top_b := start_outer + top
			var top_c := finish_outer + top
			var top_d := finish_inner + top
			_emit_quad(barrier_surface, top_a, top_b, top_d, top_c, Vector3.UP, 0.0, 1.0)
			_append_double_sided_quad(barrier_faces, top_a, top_b, top_d, top_c)

	_add_surface("SafetyBarriers", barrier_surface, barrier_material)
	barrier_collision_body = _static_body_with_faces("BarrierCollision", barrier_faces)
	_build_barrier_caps()


func _build_barrier_caps() -> void:
	var red_surface := SurfaceTool.new()
	var white_surface := SurfaceTool.new()
	red_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	white_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var red_material := _material(Color(0.82, 0.16, 0.1, 1))
	var white_material := _material(Color(0.9, 0.91, 0.84, 1))
	var distance_along := 0.0
	for index in range(_samples.size()):
		var next_index := (index + 1) % _samples.size()
		var start := _samples[index]
		var finish := _samples[next_index]
		var segment_length := start.distance_to(finish)
		var surface := red_surface if int(floor(distance_along / 5.0)) % 2 == 0 else white_surface
		for side: float in [-1.0, 1.0]:
			var start_right := _tangent_at(index).cross(Vector3.UP).normalized()
			var finish_right := _tangent_at(next_index).cross(Vector3.UP).normalized()
			var start_center := start + start_right * side * (road_width * 0.5 + 0.95)
			var finish_center := finish + finish_right * side * (road_width * 0.5 + 0.95)
			var a := start_center - start_right * side * 0.32 + Vector3.UP * (barrier_height + 0.02)
			var b := start_center + start_right * side * 0.32 + Vector3.UP * (barrier_height + 0.02)
			var c := finish_center - finish_right * side * 0.32 + Vector3.UP * (barrier_height + 0.02)
			var d := finish_center + finish_right * side * 0.32 + Vector3.UP * (barrier_height + 0.02)
			_emit_quad(surface, a, b, c, d, Vector3.UP, distance_along, segment_length)
		distance_along += segment_length
	_add_surface("BarrierRedCaps", red_surface, red_material)
	_add_surface("BarrierWhiteCaps", white_surface, white_material)


func _build_forest() -> void:
	if tree_scene == null:
		push_warning("Green Valley se carga sin árboles: tree_scene no está asignada.")
		return
	var forest := Node3D.new()
	forest.name = "ForestTrees"
	_generated_root.add_child(forest)

	for index in range(5, _samples.size(), 8):
		var position := _samples[index]
		var tangent := _tangent_at(index)
		var right := tangent.cross(Vector3.UP).normalized()
		for side: float in [-1.0, 1.0]:
			_spawn_tree(
				forest,
				position
				+ tangent * _random.randf_range(-4.0, 4.0)
				+ right * side * (road_width * 0.5 + _random.randf_range(8.0, 16.0))
			)
			if index % 16 == 5:
				_spawn_tree(
					forest,
					position
					+ tangent * _random.randf_range(-7.0, 7.0)
					+ right * side * (road_width * 0.5 + _random.randf_range(19.0, 29.0))
				)


func _spawn_tree(parent: Node3D, tree_position: Vector3) -> void:
	if not _is_clear_of_track(tree_position):
		return
	var tree := tree_scene.instantiate() as Node3D
	tree.position = tree_position
	tree.position.y = 0.0
	var tree_scale := _random.randf_range(0.8, 1.45)
	tree.scale = Vector3.ONE * tree_scale
	tree.rotation.y = _random.randf_range(-PI, PI)
	parent.add_child(tree)
	generated_tree_count += 1


func _is_clear_of_track(candidate: Vector3) -> bool:
	var minimum_distance := road_width * 0.5 + 4.5
	for sample in _samples:
		var flat_sample := Vector3(sample.x, 0.0, sample.z)
		var flat_candidate := Vector3(candidate.x, 0.0, candidate.z)
		if flat_candidate.distance_to(flat_sample) < minimum_distance:
			return false
	return true


func _build_mountains() -> void:
	var mountain_mesh := SphereMesh.new()
	mountain_mesh.radius = 1.0
	mountain_mesh.height = 2.0
	mountain_mesh.radial_segments = 7
	mountain_mesh.rings = 3
	var colors := [
		Color(0.11, 0.25, 0.19, 1),
		Color(0.16, 0.31, 0.22, 1),
		Color(0.2, 0.34, 0.24, 1),
	]
	var positions := [
		Vector3(-155, 0, 15),
		Vector3(-100, 0, 160),
		Vector3(25, 0, 174),
		Vector3(155, 0, 152),
		Vector3(238, 0, 55),
		Vector3(225, 0, -90),
		Vector3(120, 0, -158),
		Vector3(-15, 0, -166),
		Vector3(-165, 0, -125),
	]
	for index in range(positions.size()):
		var hill := MeshInstance3D.new()
		hill.name = "ForestMountain_%02d" % index
		hill.mesh = mountain_mesh
		hill.material_override = _material(colors[index % colors.size()])
		var scale_x := _random.randf_range(32.0, 60.0)
		var scale_z := _random.randf_range(28.0, 54.0)
		var height := _random.randf_range(17.0, 33.0)
		hill.scale = Vector3(scale_x, height, scale_z)
		hill.position = positions[index] + Vector3.UP * height * 0.8
		hill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_generated_root.add_child(hill)


func _static_body_with_faces(body_name: String, faces: PackedVector3Array) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	var collision := CollisionShape3D.new()
	collision.name = "CollisionShape3D"
	collision.shape = shape
	body.add_child(collision)
	_generated_root.add_child(body)
	return body


func _add_surface(
	node_name: String,
	surface: SurfaceTool,
	material: Material
) -> MeshInstance3D:
	var mesh := surface.commit()
	if mesh == null or mesh.get_surface_count() == 0:
		return null
	mesh.surface_set_material(0, material)
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_generated_root.add_child(instance)
	return instance


func _emit_quad(
	surface: SurfaceTool,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	d: Vector3,
	normal: Vector3,
	u: float,
	segment_length: float
) -> void:
	var safe_normal := normal.normalized()
	surface.set_normal(safe_normal)
	surface.set_uv(Vector2(u / 8.0, 0.0))
	surface.add_vertex(a)
	surface.set_normal(safe_normal)
	surface.set_uv(Vector2(u / 8.0, 1.0))
	surface.add_vertex(b)
	surface.set_normal(safe_normal)
	surface.set_uv(Vector2((u + segment_length) / 8.0, 0.0))
	surface.add_vertex(c)

	surface.set_normal(safe_normal)
	surface.set_uv(Vector2(u / 8.0, 1.0))
	surface.add_vertex(b)
	surface.set_normal(safe_normal)
	surface.set_uv(Vector2((u + segment_length) / 8.0, 1.0))
	surface.add_vertex(d)
	surface.set_normal(safe_normal)
	surface.set_uv(Vector2((u + segment_length) / 8.0, 0.0))
	surface.add_vertex(c)


func _append_double_sided_quad(
	faces: PackedVector3Array,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	d: Vector3
) -> void:
	faces.append(a)
	faces.append(b)
	faces.append(c)
	faces.append(b)
	faces.append(d)
	faces.append(c)
	faces.append(c)
	faces.append(b)
	faces.append(a)
	faces.append(c)
	faces.append(d)
	faces.append(b)


func _material(color: Color) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = 0.92
	result.cull_mode = BaseMaterial3D.CULL_DISABLED
	return result
