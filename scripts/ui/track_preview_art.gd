extends Control
class_name TrackPreviewArt

const GREEN_VALLEY_ROUTE_PATH := "res://scenes/tracks/green_valley_route.tscn"

var preview_style: String = "green_valley"
var accent_color: Color = Color(0.18, 0.88, 0.52, 1.0)
var secondary_color: Color = Color(0.08, 0.24, 0.18, 1.0)
var compact: bool = false

var _cached_gv_points: PackedVector2Array = PackedVector2Array()


func _init() -> void:
	clip_contents = true


func configure(track: TrackDefinition, is_compact: bool = false) -> void:
	if track == null:
		return
	preview_style = track.preview_style
	accent_color = track.accent_color
	secondary_color = track.secondary_color
	compact = is_compact
	if preview_style == "green_valley" and _cached_gv_points.is_empty():
		_load_green_valley_silhouette()
	queue_redraw()


func _load_green_valley_silhouette() -> void:
	if not ResourceLoader.exists(GREEN_VALLEY_ROUTE_PATH):
		return
	var packed := ResourceLoader.load(GREEN_VALLEY_ROUTE_PATH) as PackedScene
	if packed == null:
		return
	var instance := packed.instantiate()
	var raw_points: Variant = instance.get("waypoint_positions")
	if raw_points is PackedVector3Array:
		for point in (raw_points as PackedVector3Array):
			_cached_gv_points.append(Vector2(point.x, point.z))
	instance.free()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	if rect.size.x < 10.0 or rect.size.y < 10.0:
		return

	# Base atmospheric backdrop
	draw_rect(rect, Color(0.035, 0.055, 0.095, 1.0))
	draw_rect(
		Rect2(Vector2(0.0, rect.size.y * 0.42), Vector2(rect.size.x, rect.size.y * 0.58)),
		Color(secondary_color.r, secondary_color.g, secondary_color.b, 0.45)
	)

	match preview_style:
		"green_valley":
			_draw_green_valley_art(rect)
		"neon_city":
			_draw_neon_city_art(rect)
		"mountain_rush":
			_draw_mountain_rush_art(rect)
		_:
			_draw_green_valley_art(rect)

	# Speed diagonal accents in top-left and bottom-right
	var stripe_col := Color(accent_color.r, accent_color.g, accent_color.b, 0.22)
	for idx in range(3):
		var offset := float(idx) * 14.0
		draw_line(
			Vector2(12.0 + offset, 0.0),
			Vector2(offset - 8.0, 22.0),
			stripe_col,
			3.0
		)

	# Crisp frame border
	draw_rect(rect, Color(accent_color.r, accent_color.g, accent_color.b, 0.55), false, 2.0)


func _draw_green_valley_art(rect: Rect2) -> void:
	var w := rect.size.x
	var h := rect.size.y
	# Sky horizon band
	draw_rect(Rect2(Vector2.ZERO, Vector2(w, h * 0.46)), Color(0.09, 0.20, 0.28, 0.9))
	# Warm sun glow
	draw_circle(Vector2(w * 0.82, h * 0.22), minf(w, h) * 0.14, Color(1.0, 0.84, 0.42, 0.22))
	draw_circle(Vector2(w * 0.82, h * 0.22), minf(w, h) * 0.075, Color(1.0, 0.88, 0.55, 0.55))

	# Low-poly mountain ridge
	var ridge := PackedVector2Array([
		Vector2(0.0, h * 0.52),
		Vector2(w * 0.16, h * 0.28),
		Vector2(w * 0.34, h * 0.44),
		Vector2(w * 0.52, h * 0.24),
		Vector2(w * 0.72, h * 0.42),
		Vector2(w * 0.9, h * 0.30),
		Vector2(w, h * 0.48),
		Vector2(w, h * 0.58),
		Vector2(0.0, h * 0.58),
	])
	draw_colored_polygon(ridge, Color(0.11, 0.25, 0.22, 0.95))

	# Low-poly forest silhouettes
	var tree_positions := [0.1, 0.18, 0.27, 0.74, 0.83, 0.92]
	for t_x in tree_positions:
		var base_y := h * 0.58
		var px := w * float(t_x)
		var tree_h := h * (0.12 if compact else 0.15)
		var tree_w := tree_h * 0.45
		var tri := PackedVector2Array([
			Vector2(px, base_y - tree_h),
			Vector2(px - tree_w, base_y),
			Vector2(px + tree_w, base_y),
		])
		draw_colored_polygon(tri, Color(0.08, 0.34, 0.19, 0.95))

	# Actual Green Valley closed loop silhouette
	if _cached_gv_points.size() >= 8:
		var mapped := _map_points_to_rect(
			_cached_gv_points,
			Rect2(Vector2(w * 0.12, h * 0.36), Vector2(w * 0.76, h * 0.54))
		)
		var closed := PackedVector2Array(mapped)
		closed.append(mapped[0])
		draw_polyline(closed, Color(0.04, 0.06, 0.08, 0.95), 9.0 if not compact else 6.0, true)
		draw_polyline(closed, accent_color, 4.0 if not compact else 2.8, true)
		# Start/finish marker on waypoint 0
		draw_circle(mapped[0], 5.5 if not compact else 4.0, Color(1.0, 0.84, 0.28, 1.0))


func _draw_neon_city_art(rect: Rect2) -> void:
	var w := rect.size.x
	var h := rect.size.y
	draw_rect(Rect2(Vector2.ZERO, Vector2(w, h * 0.56)), Color(0.05, 0.04, 0.14, 0.95))
	# Perspective neon grid
	var horizon := h * 0.56
	for i in range(1, 6):
		var y := horizon + (h - horizon) * (float(i) / 5.0)
		draw_line(Vector2(0.0, y), Vector2(w, y), Color(0.08, 0.88, 1.0, 0.18), 1.0)
	for i in range(-4, 5):
		draw_line(
			Vector2(w * 0.5 + float(i) * w * 0.08, horizon),
			Vector2(w * 0.5 + float(i) * w * 0.24, h),
			Color(0.85, 0.22, 0.95, 0.18),
			1.0
		)

	# Cyberpunk low-poly skyline
	var buildings := [
		[0.06, 0.12, 0.28], [0.17, 0.10, 0.38], [0.29, 0.13, 0.24],
		[0.44, 0.11, 0.42], [0.58, 0.14, 0.31], [0.74, 0.10, 0.39], [0.85, 0.12, 0.26]
	]
	for b in buildings:
		var bx := w * float(b[0])
		var bw := w * float(b[1])
		var bh := h * float(b[2])
		var by := horizon - bh
		draw_rect(Rect2(Vector2(bx, by), Vector2(bw, bh)), Color(0.08, 0.09, 0.20, 0.98))
		draw_line(Vector2(bx, by), Vector2(bx + bw, by), accent_color, 2.0)
		draw_rect(
			Rect2(Vector2(bx + bw * 0.2, by + bh * 0.22), Vector2(bw * 0.6, 3.0)),
			Color(1.0, 0.25, 0.78, 0.75)
		)

	# Stylized urban circuit loop
	var loop_pts := PackedVector2Array([
		Vector2(w * 0.20, h * 0.66),
		Vector2(w * 0.78, h * 0.66),
		Vector2(w * 0.84, h * 0.78),
		Vector2(w * 0.66, h * 0.88),
		Vector2(w * 0.54, h * 0.76),
		Vector2(w * 0.34, h * 0.88),
		Vector2(w * 0.16, h * 0.80),
		Vector2(w * 0.20, h * 0.66),
	])
	draw_polyline(loop_pts, Color(0.03, 0.04, 0.08, 0.95), 8.0 if not compact else 5.5, true)
	draw_polyline(loop_pts, accent_color, 3.5 if not compact else 2.5, true)


func _draw_mountain_rush_art(rect: Rect2) -> void:
	var w := rect.size.x
	var h := rect.size.y
	draw_rect(Rect2(Vector2.ZERO, Vector2(w, h * 0.5)), Color(0.11, 0.15, 0.24, 0.95))
	# Alpine peaks
	var peaks := [
		[0.0, 0.56, 0.24, 0.18, 0.48, 0.56, Color(0.16, 0.20, 0.28, 0.96)],
		[0.32, 0.56, 0.58, 0.14, 0.86, 0.56, Color(0.20, 0.24, 0.32, 0.98)],
		[0.64, 0.56, 0.86, 0.22, 1.0, 0.56, Color(0.14, 0.18, 0.26, 0.98)],
	]
	for p in peaks:
		var poly := PackedVector2Array([
			Vector2(w * float(p[0]), h * float(p[1])),
			Vector2(w * float(p[2]), h * float(p[3])),
			Vector2(w * float(p[4]), h * float(p[5])),
		])
		draw_colored_polygon(poly, p[6] as Color)
		var peak_x := w * float(p[2])
		var peak_y := h * float(p[3])
		var snow := PackedVector2Array([
			Vector2(peak_x, peak_y),
			Vector2(peak_x - w * 0.055, peak_y + h * 0.10),
			Vector2(peak_x + w * 0.055, peak_y + h * 0.10),
		])
		draw_colored_polygon(snow, Color(0.88, 0.92, 0.97, 0.85))

	# Switchback hairpin mountain circuit
	var switchbacks := PackedVector2Array([
		Vector2(w * 0.18, h * 0.78),
		Vector2(w * 0.42, h * 0.62),
		Vector2(w * 0.56, h * 0.78),
		Vector2(w * 0.72, h * 0.62),
		Vector2(w * 0.86, h * 0.72),
		Vector2(w * 0.74, h * 0.88),
		Vector2(w * 0.26, h * 0.88),
		Vector2(w * 0.18, h * 0.78),
	])
	draw_polyline(switchbacks, Color(0.05, 0.05, 0.07, 0.95), 8.0 if not compact else 5.5, true)
	draw_polyline(switchbacks, accent_color, 3.5 if not compact else 2.5, true)


func _map_points_to_rect(points: PackedVector2Array, target: Rect2) -> PackedVector2Array:
	var min_p := points[0]
	var max_p := points[0]
	for p in points:
		min_p.x = minf(min_p.x, p.x)
		min_p.y = minf(min_p.y, p.y)
		max_p.x = maxf(max_p.x, p.x)
		max_p.y = maxf(max_p.y, p.y)
	var span_x := maxf(max_p.x - min_p.x, 1.0)
	var span_y := maxf(max_p.y - min_p.y, 1.0)
	var scale := minf(target.size.x / span_x, target.size.y / span_y)
	var offset_x := target.position.x + (target.size.x - span_x * scale) * 0.5
	var offset_y := target.position.y + (target.size.y - span_y * scale) * 0.5

	var mapped := PackedVector2Array()
	for p in points:
		mapped.append(Vector2(
			offset_x + (p.x - min_p.x) * scale,
			offset_y + (p.y - min_p.y) * scale
		))
	return mapped
