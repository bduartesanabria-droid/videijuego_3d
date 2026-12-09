extends Node3D
class_name NeonCityTrackBuilder

## Generador modular de Neon City. Construye calzada, barreras, túnel, paso
## elevado, edificios, carteles, farolas y mobiliario sin invadir la ruta.

@export var route_path: NodePath = NodePath("../Rivals/Waypoints")
@export_range(16.0, 30.0, 1.0) var road_width: float = 22.0
@export_range(3, 10, 1) var samples_per_waypoint: int = 6
@export_range(1.0, 4.0, 0.5) var barrier_height: float = 1.1
@export var city_seed: int = 20261209

const TUNNEL_START_WP := 19
const TUNNEL_END_WP := 25

var route: WaypointRoute
var road_collision_body: StaticBody3D
var barrier_collision_body: StaticBody3D
var generated_sample_count: int = 0
var generated_building_count: int = 0
var generated_window_count: int = 0
var generated_light_count: int = 0
var generated_traffic_light_count: int = 0
var generated_pillar_count: int = 0
var generated_sign_count: int = 0
var tunnel_sample_range: Vector2i = Vector2i.ZERO
var elevated_sample_count: int = 0
var track_length: float = 0.0

var _samples: Array[Vector3] = []
var _generated_root: Node3D
var _random := RandomNumberGenerator.new()
var _dark_metal_material: StandardMaterial3D
var _concrete_material: StandardMaterial3D


func _ready() -> void:
	route = get_node_or_null(route_path) as WaypointRoute
	if route == null or route.get_waypoint_count() < 8:
		push_error("NeonCityTrackBuilder necesita una ruta cerrada válida.")
		set_process(false)
		return
	_random.seed = city_seed
	_samples = _sample_route()
	generated_sample_count = _samples.size()
	track_length = _measure_samples()
	_generated_root = Node3D.new()
	_generated_root.name = "GeneratedNeonCity"
	add_child(_generated_root)

	_dark_metal_material = _material(Color(0.045, 0.055, 0.075, 1), 0.7, 0.35)
	_concrete_material = _material(Color(0.075, 0.078, 0.1, 1), 0.95, 0.02)

	_build_road()
	_build_sidewalks()
	_build_markings()
	_build_barriers()
	_build_tunnel()
	_build_skyway_supports()
	_build_city_blocks()
	_build_street_lights()
	_build_traffic_lights()
	_build_signs()


func _sample_route() -> Array[Vector3]:
	var result: Array[Vector3] = []
	var point_count := route.get_waypoint_count()
	for index in range(point_count):
		var p0 := route.get_waypoint_position(route.previous_index(index))
		var p1 := route.get_waypoint_position(index)
		var p2 := route.get_waypoint_position(route.next_index(index))
		var p3 := route.get_waypoint_position(route.next_index(route.next_index(index)))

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
			point.y = maxf(point.y, 0.0)
			result.append(point)
	return result


func _measure_samples() -> float:
	var total := 0.0
	for index in range(_samples.size()):
		total += _samples[index].distance_to(
			_samples[(index + 1) % _samples.size()]
		)
	return total


func _tangent_at(index: int) -> Vector3:
	var previous := _samples[posmod(index - 1, _samples.size())]
	var following := _samples[posmod(index + 1, _samples.size())]
	var tangent := following - previous
	tangent.y = 0.0
	if tangent.length_squared() < 0.001:
		return Vector3.FORWARD
	return tangent.normalized()


func _right_at(index: int) -> Vector3:
	return _tangent_at(index).cross(Vector3.UP).normalized()


func _sample_index_for_waypoint(waypoint_index: int) -> int:
	return posmod(
		waypoint_index * samples_per_waypoint,
		maxi(_samples.size(), 1)
	)


func _build_road() -> void:
	var shoulder_material := _material(Color(0.06, 0.065, 0.085, 1), 0.94, 0.05)
	var road_material := _material(Color(0.028, 0.032, 0.045, 1), 0.72, 0.12)
	_add_ribbon("PavedShoulder", road_width + 4.0, 0.0, 0.012, shoulder_material)
	_add_ribbon("RaceSurface", road_width, 0.0, 0.035, road_material)
	var faces := _ribbon_faces(road_width, 0.0, 0.035)
	road_collision_body = _static_body_with_faces("RoadCollision", faces)


func _add_ribbon(
	node_name: String,
	width: float,
	lateral_offset: float,
	height: float,
	material: Material,
	start_sample: int = 0,
	end_sample: int = -1
) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var first := start_sample
	var last := end_sample if end_sample > start_sample else _samples.size()
	var distance_along := 0.0
	for index in range(first, last):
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
	if mesh == null or mesh.get_surface_count() == 0:
		return null
	mesh.surface_set_material(0, material)
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	mesh_instance.mesh = mesh
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_generated_root.add_child(mesh_instance)
	return mesh_instance


func _ribbon_faces(
	width: float,
	lateral_offset: float,
	height: float,
	start_sample: int = 0,
	end_sample: int = -1
) -> PackedVector3Array:
	var faces := PackedVector3Array()
	var first := start_sample
	var last := end_sample if end_sample > start_sample else _samples.size()
	for index in range(first, last):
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


func _build_sidewalks() -> void:
	var sidewalk_material := _material(Color(0.09, 0.095, 0.13, 1), 0.96, 0.05)
	for side: float in [-1.0, 1.0]:
		_add_ribbon(
			"Sidewalk_%s" % ("L" if side < 0.0 else "R"),
			3.0,
			side * (road_width * 0.5 + 2.8),
			0.18,
			sidewalk_material
		)
	var glow_material := _neon_material(Color(0.08, 0.75, 1.0, 1), 0.65)
	for side: float in [-1.0, 1.0]:
		_add_ribbon(
			"SidewalkGlow_%s" % ("L" if side < 0.0 else "R"),
			0.22,
			side * (road_width * 0.5 + 4.24),
			0.22,
			glow_material
		)


func _build_markings() -> void:
	var edge_material := _neon_material(Color(0.12, 0.95, 1.0, 1), 0.9)
	_add_ribbon(
		"LeftEdgeLine",
		0.18,
		-(road_width * 0.5 - 1.05),
		0.075,
		edge_material
	)
	_add_ribbon(
		"RightEdgeLine",
		0.18,
		road_width * 0.5 - 1.05,
		0.075,
		edge_material
	)

	var centerline := SurfaceTool.new()
	centerline.begin(Mesh.PRIMITIVE_TRIANGLES)
	var marking_material := _neon_material(Color(1.0, 0.45, 0.08, 1), 0.85)
	var distance_along := 0.0
	for index in range(_samples.size()):
		var next_index := (index + 1) % _samples.size()
		var start := _samples[index]
		var finish := _samples[next_index]
		var segment_length := start.distance_to(finish)
		if fposmod(distance_along, 18.0) < 10.0:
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
	var barrier_material := _material(Color(0.05, 0.06, 0.085, 1), 0.55, 0.35)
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
	var cyan_surface := SurfaceTool.new()
	var magenta_surface := SurfaceTool.new()
	cyan_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	magenta_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cyan_material := _neon_material(Color(0.05, 0.9, 1.0, 1), 1.0)
	var magenta_material := _neon_material(Color(1.0, 0.12, 0.72, 1), 1.0)
	var distance_along := 0.0
	for index in range(_samples.size()):
		var next_index := (index + 1) % _samples.size()
		var start := _samples[index]
		var finish := _samples[next_index]
		var segment_length := start.distance_to(finish)
		var surface := (
			cyan_surface
			if int(floor(distance_along / 6.0)) % 2 == 0
			else magenta_surface
		)
		for side: float in [-1.0, 1.0]:
			var start_right := _tangent_at(index).cross(Vector3.UP).normalized()
			var finish_right := _tangent_at(next_index).cross(Vector3.UP).normalized()
			var start_center := start + start_right * side * (road_width * 0.5 + 0.95)
			var finish_center := finish + finish_right * side * (road_width * 0.5 + 0.95)
			var a := start_center - start_right * side * 0.3 + Vector3.UP * (barrier_height + 0.02)
			var b := start_center + start_right * side * 0.3 + Vector3.UP * (barrier_height + 0.02)
			var c := finish_center - finish_right * side * 0.3 + Vector3.UP * (barrier_height + 0.02)
			var d := finish_center + finish_right * side * 0.3 + Vector3.UP * (barrier_height + 0.02)
			_emit_quad(surface, a, b, c, d, Vector3.UP, distance_along, segment_length)
		distance_along += segment_length
	_add_surface("BarrierCyanCaps", cyan_surface, cyan_material)
	_add_surface("BarrierMagentaCaps", magenta_surface, magenta_material)


func _build_tunnel() -> void:
	var start_sample := _sample_index_for_waypoint(TUNNEL_START_WP)
	var end_sample := _sample_index_for_waypoint(TUNNEL_END_WP)
	if end_sample <= start_sample:
		end_sample += _samples.size()
	tunnel_sample_range = Vector2i(start_sample, end_sample)

	var wall_surface := SurfaceTool.new()
	var ceiling_surface := SurfaceTool.new()
	var cyan_surface := SurfaceTool.new()
	var magenta_surface := SurfaceTool.new()
	var ceiling_strip_surface := SurfaceTool.new()
	wall_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	ceiling_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	cyan_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	magenta_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	ceiling_strip_surface.begin(Mesh.PRIMITIVE_TRIANGLES)

	var half_tunnel := road_width * 0.5 + 2.2
	var tunnel_height := 5.6
	for index in range(start_sample, end_sample):
		var next_index := (index + 1) % _samples.size()
		var start := _samples[index]
		var finish := _samples[next_index]
		var segment_length := start.distance_to(finish)
		var start_right := _tangent_at(index).cross(Vector3.UP).normalized()
		var finish_right := _tangent_at(next_index).cross(Vector3.UP).normalized()

		for side: float in [-1.0, 1.0]:
			var start_inner := start + start_right * side * half_tunnel
			var finish_inner := finish + finish_right * side * half_tunnel
			var a := start_inner + Vector3.UP * 0.02
			var b := start_inner + Vector3.UP * tunnel_height
			var c := finish_inner + Vector3.UP * tunnel_height
			var d := finish_inner + Vector3.UP * 0.02
			var inward := -start_right * side
			if side < 0.0:
				_emit_quad(wall_surface, a, d, c, b, inward, 0.0, segment_length)
			else:
				_emit_quad(wall_surface, a, b, c, d, inward, 0.0, segment_length)

			var strip_a := start + start_right * side * (half_tunnel - 0.03) + Vector3.UP * 1.15
			var strip_b := start + start_right * side * (half_tunnel - 0.03) + Vector3.UP * 1.35
			var strip_c := finish + finish_right * side * (half_tunnel - 0.03) + Vector3.UP * 1.35
			var strip_d := finish + finish_right * side * (half_tunnel - 0.03) + Vector3.UP * 1.15
			var strip_surface := cyan_surface if side < 0.0 else magenta_surface
			if side < 0.0:
				_emit_quad(strip_surface, strip_a, strip_d, strip_c, strip_b, inward, 0.0, segment_length)
			else:
				_emit_quad(strip_surface, strip_a, strip_b, strip_c, strip_d, inward, 0.0, segment_length)

		var left_start := start - start_right * half_tunnel + Vector3.UP * tunnel_height
		var right_start := start + start_right * half_tunnel + Vector3.UP * tunnel_height
		var left_finish := finish - finish_right * half_tunnel + Vector3.UP * tunnel_height
		var right_finish := finish + finish_right * half_tunnel + Vector3.UP * tunnel_height
		_emit_quad(
			ceiling_surface,
			left_start,
			right_start,
			left_finish,
			right_finish,
			Vector3.DOWN,
			0.0,
			segment_length
		)

		var strip_half := 0.55
		_emit_quad(
			ceiling_strip_surface,
			start - start_right * strip_half + Vector3.UP * (tunnel_height - 0.04),
			start + start_right * strip_half + Vector3.UP * (tunnel_height - 0.04),
			finish - finish_right * strip_half + Vector3.UP * (tunnel_height - 0.04),
			finish + finish_right * strip_half + Vector3.UP * (tunnel_height - 0.04),
			Vector3.DOWN,
			0.0,
			segment_length
		)

	var tunnel_material := _material(Color(0.035, 0.045, 0.075, 1), 0.6, 0.35)
	_add_surface("TunnelWalls", wall_surface, tunnel_material)
	_add_surface("TunnelCeiling", ceiling_surface, tunnel_material)
	_add_surface("TunnelCyanStrip", cyan_surface, _neon_material(Color(0.05, 0.85, 1.0, 1), 1.15))
	_add_surface("TunnelMagentaStrip", magenta_surface, _neon_material(Color(1.0, 0.1, 0.68, 1), 1.15))
	_add_surface("TunnelCeilingStrip", ceiling_strip_surface, _neon_material(Color(0.55, 0.95, 1.0, 1), 1.25))

	_build_tunnel_portal(start_sample, -1.0)
	_build_tunnel_portal(end_sample % _samples.size(), 1.0)


func _build_tunnel_portal(sample_index: int, forward_sign: float) -> void:
	var sample := _samples[sample_index]
	var tangent := _tangent_at(sample_index) * forward_sign
	var right := tangent.cross(Vector3.UP).normalized()
	var half_tunnel := road_width * 0.5 + 2.2
	var basis := Basis.looking_at(tangent, Vector3.UP)
	var frame_material := _material(Color(0.045, 0.05, 0.075, 1), 0.5, 0.4)

	for side: float in [-1.0, 1.0]:
		var pillar := MeshInstance3D.new()
		pillar.name = "TunnelPortalPillar"
		var pillar_mesh := BoxMesh.new()
		pillar_mesh.size = Vector3(2.4, 6.8, 2.4)
		pillar.mesh = pillar_mesh
		pillar.material_override = frame_material
		pillar.transform = Transform3D(
			basis,
			sample + right * side * (half_tunnel + 1.2) + Vector3.UP * 3.4
		)
		pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_generated_root.add_child(pillar)

	var beam := MeshInstance3D.new()
	beam.name = "TunnelPortalBeam"
	var beam_mesh := BoxMesh.new()
	beam_mesh.size = Vector3(2.0 * half_tunnel + 5.0, 1.7, 2.4)
	beam.mesh = beam_mesh
	beam.material_override = frame_material
	beam.transform = Transform3D(
		basis,
		sample + Vector3.UP * 6.65
	)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_generated_root.add_child(beam)

	var trim := MeshInstance3D.new()
	trim.name = "TunnelPortalTrim"
	var trim_mesh := BoxMesh.new()
	trim_mesh.size = Vector3(2.0 * half_tunnel + 4.2, 0.22, 2.55)
	trim.mesh = trim_mesh
	trim.material_override = _neon_material(Color(0.05, 0.9, 1.0, 1), 1.2)
	trim.transform = Transform3D(
		basis,
		sample + Vector3.UP * 5.85
	)
	_generated_root.add_child(trim)

	var facing := tangent
	_create_text_label(
		"CYBER TUNNEL",
		sample + facing * 1.4 + Vector3.UP * 6.65,
		facing,
		Color(0.55, 0.98, 1.0, 1.0),
		64,
		0.026
	)


func _build_skyway_supports() -> void:
	var pillar_mesh := BoxMesh.new()
	pillar_mesh.size = Vector3.ONE
	var beam_mesh := BoxMesh.new()
	beam_mesh.size = Vector3.ONE
	var half_width := road_width * 0.5 + 3.0
	for index in range(0, _samples.size(), 3):
		var sample := _samples[index]
		if sample.y < 2.0:
			continue
		elevated_sample_count += 1
		var right := _right_at(index)
		var basis := Basis.looking_at(_tangent_at(index), Vector3.UP)
		for side: float in [-1.0, 1.0]:
			var height := sample.y - 0.15
			if height < 1.0:
				continue
			var pillar := MeshInstance3D.new()
			pillar.name = "SkywayPillar"
			pillar.mesh = pillar_mesh
			pillar.material_override = _concrete_material
			pillar.transform = Transform3D(
				Basis.from_scale(Vector3(1.5, height, 1.5)),
				sample + right * side * half_width + Vector3.UP * (height * 0.5 - 0.1)
			)
			pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			_generated_root.add_child(pillar)
			generated_pillar_count += 1

		var beam := MeshInstance3D.new()
		beam.name = "SkywayCrossBeam"
		beam.mesh = beam_mesh
		beam.material_override = _concrete_material
		beam.transform = Transform3D(
			basis * Basis.from_scale(Vector3(half_width * 2.0 + 1.0, 0.5, 1.4)),
			sample + Vector3.UP * (sample.y - 0.35)
		)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_generated_root.add_child(beam)


func _build_city_blocks() -> void:
	var min_x := _samples[0].x
	var max_x := _samples[0].x
	var min_z := _samples[0].z
	var max_z := _samples[0].z
	for sample in _samples:
		min_x = minf(min_x, sample.x)
		max_x = maxf(max_x, sample.x)
		min_z = minf(min_z, sample.z)
		max_z = maxf(max_z, sample.z)

	var building_transforms: Array = [[], [], []]
	var strip_transforms: Array = [[], [], []]
	var beacon_transforms: Array = []
	var step := 38.0
	var origin_x := min_x - 64.0
	var origin_z := min_z - 64.0
	var columns := int(ceil((max_x - min_x + 128.0) / step))
	var rows := int(ceil((max_z - min_z + 128.0) / step))

	for column in range(columns):
		for row in range(rows):
			if _random.randf() < 0.14:
				continue
			var width := _random.randf_range(12.0, 21.0)
			var depth := _random.randf_range(12.0, 21.0)
			var height := _random.randf_range(18.0, 74.0)
			var footprint_radius := maxf(width, depth) * 0.5
			var candidate := Vector3(
				origin_x + column * step + _random.randf_range(-4.0, 4.0),
				0.0,
				origin_z + row * step + _random.randf_range(-4.0, 4.0)
			)
			if not _is_clear_of_track(
				candidate,
				road_width * 0.5 + 4.5 + footprint_radius
			):
				continue

			var variant := _random.randi_range(0, 2)
			var center := candidate + Vector3.UP * (height * 0.5 + 0.05)
			building_transforms[variant].append(
				Transform3D(
					Basis.from_scale(Vector3(width, height, depth)),
					center
				)
			)

			var strip_count := _random.randi_range(1, 3)
			for strip_index in range(strip_count):
				var fraction := _random.randf_range(0.22, 0.9)
				var strip_color := _random.randi_range(0, 2)
				strip_transforms[strip_color].append(
					Transform3D(
						Basis.from_scale(
							Vector3(width + 0.16, _random.randf_range(0.24, 0.44), depth + 0.16)
						),
						candidate + Vector3.UP * (height * fraction + 0.05)
					)
				)
				generated_window_count += 1

			if _random.randf() < 0.35:
				beacon_transforms.append(
					Transform3D(
						Basis.from_scale(Vector3(1.6, 0.5, 1.6)),
						candidate + Vector3.UP * (height + 0.35)
					)
				)
			generated_building_count += 1

	var body_colors := [
		Color(0.055, 0.065, 0.105, 1),
		Color(0.085, 0.06, 0.12, 1),
		Color(0.05, 0.085, 0.115, 1),
	]
	var strip_colors := [
		Color(0.05, 0.82, 1.0, 1),
		Color(1.0, 0.14, 0.72, 1),
		Color(1.0, 0.52, 0.1, 1),
	]
	for variant in range(3):
		_add_multimesh(
			"BuildingBodies_%d" % variant,
			building_transforms[variant],
			_material(body_colors[variant], 0.85, 0.12)
		)
		_add_multimesh(
			"BuildingWindows_%d" % variant,
			strip_transforms[variant],
			_neon_material(strip_colors[variant], 1.05)
		)
	_add_multimesh(
		"RooftopBeacons",
		beacon_transforms,
		_neon_material(Color(1.0, 0.2, 0.12, 1), 1.2)
	)


func _add_multimesh(
	node_name: String,
	transforms: Array,
	material: Material
) -> void:
	if transforms.is_empty():
		return
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = box
	multimesh.instance_count = transforms.size()
	for index in range(transforms.size()):
		multimesh.set_instance_transform(index, transforms[index] as Transform3D)
	var instance := MultiMeshInstance3D.new()
	instance.name = node_name
	instance.multimesh = multimesh
	instance.material_override = material
	instance.custom_aabb = AABB(
		Vector3(-350.0, -20.0, -220.0),
		Vector3(1000.0, 220.0, 900.0)
	)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_generated_root.add_child(instance)


func _build_street_lights() -> void:
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.12
	pole_mesh.bottom_radius = 0.18
	pole_mesh.height = 5.4
	pole_mesh.radial_segments = 6
	pole_mesh.rings = 1
	var arm_mesh := BoxMesh.new()
	arm_mesh.size = Vector3.ONE
	var lamp_mesh := BoxMesh.new()
	lamp_mesh.size = Vector3.ONE
	var pole_material := _material(Color(0.08, 0.09, 0.12, 1), 0.5, 0.5)
	var lamp_material := _neon_material(Color(0.75, 0.95, 1.0, 1), 1.5)
	var half_width := road_width * 0.5

	for index in range(0, _samples.size(), 14):
		if _is_inside_tunnel(index):
			continue
		var side := -1.0 if (index / 14) % 2 == 0 else 1.0
		var sample := _samples[index]
		var right := _right_at(index)
		var basis := Basis.looking_at(_tangent_at(index), Vector3.UP)
		var base := sample + right * side * (half_width + 3.3)
		if _is_clear_for_light(base) == false:
			continue

		var pole_height := sample.y + 5.4
		var ground_pole := CylinderMesh.new()
		ground_pole.top_radius = 0.12
		ground_pole.bottom_radius = 0.18
		ground_pole.height = pole_height
		ground_pole.radial_segments = 6
		ground_pole.rings = 1
		var pole := MeshInstance3D.new()
		pole.name = "StreetLightPole"
		pole.mesh = ground_pole
		pole.material_override = pole_material
		pole.position = Vector3(base.x, pole_height * 0.5, base.z)
		pole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_generated_root.add_child(pole)

		var arm := MeshInstance3D.new()
		arm.name = "StreetLightArm"
		arm.mesh = arm_mesh
		arm.material_override = pole_material
		arm.transform = Transform3D(
			basis * Basis.from_scale(Vector3(0.16, 0.16, 1.6)),
			base + right * -side * 0.75 + Vector3.UP * 5.35
		)
		_generated_root.add_child(arm)

		var lamp := MeshInstance3D.new()
		lamp.name = "StreetLightLamp"
		lamp.mesh = lamp_mesh
		lamp.material_override = lamp_material
		lamp.transform = Transform3D(
			basis * Basis.from_scale(Vector3(0.55, 0.18, 0.55)),
			base + right * -side * 1.5 + Vector3.UP * 5.25
		)
		_generated_root.add_child(lamp)
		generated_light_count += 1

		if generated_light_count % 4 == 0:
			var light := OmniLight3D.new()
			light.name = "StreetLightGlow"
			light.light_color = Color(0.42, 0.72, 1.0, 1)
			light.light_energy = 0.55
			light.omni_range = 16.0
			light.shadow_enabled = false
			light.position = base + right * -side * 1.5 + Vector3.UP * 4.9
			_generated_root.add_child(light)


func _build_traffic_lights() -> void:
	var traffic_waypoints := [7, 13, 26, 41, 55]
	var pole_material := _material(Color(0.07, 0.08, 0.1, 1), 0.5, 0.5)
	var red_material := _neon_material(Color(1.0, 0.08, 0.05, 1), 1.3)
	var green_material := _neon_material(Color(0.1, 1.0, 0.45, 1), 1.3)
	var amber_material := _neon_material(Color(1.0, 0.65, 0.05, 1), 1.3)
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.1
	pole_mesh.bottom_radius = 0.16
	pole_mesh.height = 4.8
	pole_mesh.radial_segments = 6
	pole_mesh.rings = 1
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3.ONE

	for traffic_index in range(traffic_waypoints.size()):
		var waypoint_index := int(traffic_waypoints[traffic_index])
		var sample_index := _sample_index_for_waypoint(waypoint_index)
		var sample := _samples[sample_index]
		var side := -1.0 if traffic_index % 2 == 0 else 1.0
		var right := _right_at(sample_index)
		var basis := Basis.looking_at(_tangent_at(sample_index), Vector3.UP)
		var base := sample + right * side * (road_width * 0.5 + 3.3)
		if _is_inside_tunnel(sample_index):
			continue

		var pole_height := sample.y + 4.8
		var ground_pole := CylinderMesh.new()
		ground_pole.top_radius = 0.1
		ground_pole.bottom_radius = 0.16
		ground_pole.height = pole_height
		ground_pole.radial_segments = 6
		ground_pole.rings = 1
		var pole := MeshInstance3D.new()
		pole.name = "TrafficLightPole"
		pole.mesh = ground_pole
		pole.material_override = pole_material
		pole.position = Vector3(base.x, pole_height * 0.5, base.z)
		_generated_root.add_child(pole)

		var housing := MeshInstance3D.new()
		housing.name = "TrafficLightHousing"
		housing.mesh = box_mesh
		housing.material_override = pole_material
		housing.transform = Transform3D(
			basis * Basis.from_scale(Vector3(0.62, 1.5, 0.5)),
			base + Vector3.UP * 4.4
		)
		_generated_root.add_child(housing)

		var lit_index := traffic_index % 3
		for light_index in range(3):
			var light_box := MeshInstance3D.new()
			light_box.name = "TrafficLightLamp_%d" % light_index
			light_box.mesh = box_mesh
			var color_material := red_material
			if light_index == 1:
				color_material = amber_material
			elif light_index == 2:
				color_material = green_material
			light_box.material_override = (
				color_material
				if light_index == lit_index
				else _material(Color(0.04, 0.045, 0.05, 1), 0.8, 0.05)
			)
			light_box.transform = Transform3D(
				basis * Basis.from_scale(Vector3(0.32, 0.32, 0.38)),
				base
				+ Vector3.UP * (4.85 - light_index * 0.42)
				+ right * -side * 0.0
			)
			_generated_root.add_child(light_box)
		generated_traffic_light_count += 1


func _build_signs() -> void:
	_create_route_sign(3, -1.0, "NEON CITY", Color(0.1, 0.92, 1.0, 1.0), 15.0, 4.2, 4.6)
	_create_route_sign(8, 1.0, "APEX FUEL", Color(1.0, 0.16, 0.72, 1.0), 11.0, 3.4, 5.2)
	_create_route_sign(12, -1.0, "NEON BLVD", Color(1.0, 0.16, 0.72, 1.0), 12.0, 3.2, 3.4)
	_create_route_sign(15, 1.0, "NOVA RAMEN", Color(1.0, 0.55, 0.12, 1.0), 11.0, 3.2, 4.0)
	_create_route_sign(30, -1.0, "VOLT ARCADE", Color(0.1, 0.92, 1.0, 1.0), 12.0, 3.4, 5.0)
	_create_route_sign(34, -1.0, "SKYWAY", Color(0.1, 0.92, 1.0, 1.0), 10.0, 3.0, 4.4)
	_create_route_sign(48, 1.0, "INDUSTRIAL", Color(1.0, 0.55, 0.12, 1.0), 13.0, 3.6, 4.6)
	_create_route_sign(53, -1.0, "HYPERDRIVE", Color(0.1, 0.92, 1.0, 1.0), 13.0, 3.6, 4.2)
	_create_route_sign(57, 1.0, "KITSUNE TUNING", Color(1.0, 0.16, 0.72, 1.0), 15.0, 3.6, 3.6)


func _create_route_sign(
	waypoint_index: int,
	side: float,
	text: String,
	color: Color,
	width: float,
	height: float,
	elevation: float
) -> void:
	var sample_index := _sample_index_for_waypoint(waypoint_index)
	var sample := _samples[sample_index]
	var outward := _right_at(sample_index) * side
	var center := sample + outward * (road_width * 0.5 + 3.9) + Vector3.UP * (elevation + height * 0.5)
	var facing := -outward
	var root := Node3D.new()
	root.name = "Sign_%s" % text.replace(" ", "_")
	root.position = center
	root.rotation.y = atan2(facing.x, facing.z)
	_generated_root.add_child(root)

	var backing := MeshInstance3D.new()
	backing.name = "Backing"
	var backing_mesh := BoxMesh.new()
	backing_mesh.size = Vector3(width, height, 0.35)
	backing.mesh = backing_mesh
	backing.material_override = _material(Color(0.03, 0.035, 0.06, 1), 0.55, 0.4)
	root.add_child(backing)

	for edge: float in [-1.0, 1.0]:
		var trim := MeshInstance3D.new()
		trim.name = "Trim"
		var trim_mesh := BoxMesh.new()
		trim_mesh.size = Vector3(width + 0.24, 0.16, 0.42)
		trim.mesh = trim_mesh
		trim.material_override = _neon_material(color, 1.15)
		trim.position = Vector3(0.0, edge * (height * 0.5 + 0.06), 0.0)
		root.add_child(trim)

	var post_length := maxf(center.y - height * 0.5, 0.2)
	for post_x: float in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		post.name = "Post"
		var post_mesh := BoxMesh.new()
		post_mesh.size = Vector3(0.24, post_length, 0.24)
		post.mesh = post_mesh
		post.material_override = _dark_metal_material
		post.position = Vector3(
			post_x * width * 0.36,
			-(height * 0.5 + post_length * 0.5),
			0.0
		)
		root.add_child(post)

	var font_size := 96
	if text.length() > 10:
		font_size = 72
	if text.length() > 14:
		font_size = 56
	var label := Label3D.new()
	label.name = "Text"
	label.text = text
	label.font_size = font_size
	label.pixel_size = (height * 0.42) / float(font_size)
	label.modulate = color
	label.outline_size = 10
	label.outline_modulate = Color(0.015, 0.02, 0.04, 1.0)
	label.shaded = false
	label.double_sided = false
	label.position = Vector3(0.0, 0.0, 0.24)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	root.add_child(label)
	generated_sign_count += 1


func _create_text_label(
	text: String,
	position: Vector3,
	facing: Vector3,
	color: Color,
	font_size: int,
	pixel_size: float
) -> Label3D:
	var label := Label3D.new()
	label.name = "Label_%s" % text.replace(" ", "_")
	label.text = text
	label.font_size = font_size
	label.pixel_size = pixel_size
	label.modulate = color
	label.outline_size = 12
	label.outline_modulate = Color(0.015, 0.02, 0.04, 1.0)
	label.shaded = false
	label.double_sided = false
	label.position = position
	label.rotation.y = atan2(facing.x, facing.z)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_generated_root.add_child(label)
	return label


func _is_inside_tunnel(sample_index: int) -> bool:
	var start := tunnel_sample_range.x
	var end := tunnel_sample_range.y
	if start == end:
		return false
	if start < end:
		return sample_index >= start and sample_index < end
	return sample_index >= start or sample_index < end


func _is_clear_of_track(candidate: Vector3, minimum_distance: float) -> bool:
	var squared_distance := minimum_distance * minimum_distance
	for sample in _samples:
		var dx := sample.x - candidate.x
		var dz := sample.z - candidate.z
		if dx * dx + dz * dz < squared_distance:
			return false
	return true


func _is_clear_for_light(candidate: Vector3) -> bool:
	for sample in _samples:
		var dx := sample.x - candidate.x
		var dz := sample.z - candidate.z
		if dx * dx + dz * dz < (road_width * 0.5 + 2.0) ** 2:
			return false
	return true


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


func _material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = roughness
	result.metallic = metallic
	result.cull_mode = BaseMaterial3D.CULL_DISABLED
	return result


func _neon_material(color: Color, energy: float) -> StandardMaterial3D:
	var result := _material(color, 0.32, 0.15)
	result.emission_enabled = true
	result.emission = color
	result.emission_energy_multiplier = energy
	return result
