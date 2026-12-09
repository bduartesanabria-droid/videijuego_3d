extends Area3D
class_name CoinPickup

signal collected(coin_id: String, value: int)
signal consumed(coin_id: String)

@export var coin_id: String = ""
@export_range(1, 1000, 1) var value: int = 1
@export_range(0.5, 8.0, 0.1) var spin_speed: float = 2.8
@export_range(0.0, 0.5, 0.01) var float_amplitude: float = 0.16
@export_range(0.5, 5.0, 0.1) var float_frequency: float = 1.8
@export var hide_immediately_on_pickup: bool = false
@export var pickup_effect_path: NodePath

var player_vehicle: ArcadeVehicleController
var float_phase: float = 0.0
var _collection_active: bool = false
var _collected: bool = false
var _elapsed: float = 0.0
var _base_y: float = 0.0
var _pickup_effect: CPUParticles3D

@onready var visual_pivot: Node3D = $VisualPivot


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	monitorable = false
	_base_y = position.y
	if not pickup_effect_path.is_empty():
		_pickup_effect = get_node_or_null(pickup_effect_path) as CPUParticles3D
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if _collected:
		return
	_elapsed += delta
	visual_pivot.rotate_y(spin_speed * delta)
	position.y = _base_y + sin((_elapsed + float_phase) * float_frequency) * float_amplitude


func set_collection_active(active: bool) -> void:
	_collection_active = active


func has_been_collected() -> bool:
	return _collected


func try_collect_for_body(body: Node3D) -> bool:
	if (
		_collected
		or not _collection_active
		or player_vehicle == null
		or body != player_vehicle
	):
		return false
	var reward_added := CoinBank.try_collect_coin(coin_id, value)

	_collected = true
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	consumed.emit(coin_id)
	if reward_added:
		collected.emit(coin_id, value)

	if hide_immediately_on_pickup:
		visual_pivot.hide()
		if _pickup_effect != null:
			_pickup_effect.restart()
			_pickup_effect.emitting = true
		get_tree().create_timer(0.45).timeout.connect(queue_free)
		return true

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(visual_pivot, "scale", Vector3.ZERO, 0.2)
	tween.tween_property(
		visual_pivot,
		"rotation",
		visual_pivot.rotation + Vector3(0.0, TAU, 0.0),
		0.2
	)
	tween.chain().tween_callback(queue_free)
	return true


func _on_body_entered(body: Node3D) -> void:
	try_collect_for_body(body)
