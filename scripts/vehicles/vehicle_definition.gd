extends Resource
class_name VehicleDefinition

@export var id: String = ""
@export var display_name: String = ""
@export var category: String = "Deportivo Low Poly"
@export_multiline var description: String = ""
@export_file("*.tscn") var scene_path: String = ""
@export var max_speed_kmh: int = 122
@export_range(0.0, 1.0, 0.01) var speed_rating: float = 0.78
@export_range(0.0, 1.0, 0.01) var acceleration_rating: float = 0.72
@export_range(0.0, 1.0, 0.01) var handling_rating: float = 0.80
@export var accent_color: Color = Color(0.88, 0.22, 0.1, 1.0)
@export var unlocked_by_default: bool = true
@export var unlock_price_coins: int = 0
@export var sort_order: int = 0
