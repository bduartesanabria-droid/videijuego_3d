extends Resource
class_name TrackDefinition

@export var id: String = ""
@export var display_name: String = ""
@export var subtitle: String = ""
@export_multiline var description: String = ""
@export var difficulty: String = "Media"
@export var approx_distance: String = "~1.0 km / vuelta"
@export var laps: int = 3
@export var is_available: bool = false
@export_file("*.tscn") var scene_path: String = ""
@export var accent_color: Color = Color(0.18, 0.9, 0.54, 1.0)
@export var secondary_color: Color = Color(0.08, 0.24, 0.2, 1.0)
@export var environment_summary: String = ""
@export var features: PackedStringArray = PackedStringArray()
@export var preview_style: String = "green_valley"
@export var sort_order: int = 0
