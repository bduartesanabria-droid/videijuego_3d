extends Node3D
class_name CoinField

signal coin_collected(coin_id: String, value: int)
signal coin_touched(coin_id: String)

@export var layout: CoinLayout
@export var coin_scene: PackedScene
@export var respawn_paid_coins: bool = false

var _pickups: Dictionary = {}
var _player_vehicle: ArcadeVehicleController
var _collection_active: bool = false
var _initialized: bool = false


func setup(player: ArcadeVehicleController) -> void:
	if _initialized:
		set_collection_active(false)
		return
	if layout == null or coin_scene == null or player == null:
		push_error("CoinField necesita una distribución, una escena y el vehículo jugador.")
		return
	if layout.layout_id.is_empty():
		push_error("CoinLayout necesita un layout_id estable.")
		return
	if layout.coin_ids.size() != layout.coin_positions.size():
		push_error("CoinLayout necesita un ID estable por cada posición.")
		return
	if not layout.coin_values.is_empty() and layout.coin_values.size() != layout.coin_positions.size():
		push_error("CoinLayout necesita un valor por cada ID, o dejar coin_values vacío.")
		return

	var seen_ids: Dictionary = {}
	for index in range(layout.coin_positions.size()):
		var configured_id := layout.get_coin_id(index)
		if configured_id.is_empty() or seen_ids.has(configured_id):
			push_error("CoinLayout contiene un ID vacío o duplicado: %s." % configured_id)
			return
		seen_ids[configured_id] = true

	_player_vehicle = player
	_spawn_pickups()
	_initialized = true
	set_collection_active(false)


func reset_for_race() -> void:
	if not _initialized or layout == null or coin_scene == null or _player_vehicle == null:
		return
	set_collection_active(false)
	for pickup_variant in _pickups.values():
		if is_instance_valid(pickup_variant):
			(pickup_variant as Node).queue_free()
	_pickups.clear()
	_spawn_pickups()


func _spawn_pickups() -> void:
	for index in range(layout.coin_positions.size()):
		var coin_id := layout.get_coin_id(index)
		if CoinBank.has_collected_coin(coin_id) and not respawn_paid_coins:
			continue

		var pickup := coin_scene.instantiate() as CoinPickup
		if pickup == null:
			push_error("La escena asignada a CoinField no tiene un CoinPickup como raíz.")
			return
		pickup.coin_id = coin_id
		pickup.value = layout.get_coin_value(index)
		pickup.player_vehicle = _player_vehicle
		pickup.float_phase = float(index) * 0.37
		pickup.position = layout.coin_positions[index]
		pickup.collected.connect(_on_pickup_collected)
		pickup.consumed.connect(_on_pickup_consumed)
		add_child(pickup)
		_pickups[coin_id] = pickup



func set_collection_active(active: bool) -> void:
	_collection_active = active
	for pickup_variant in _pickups.values():
		if not is_instance_valid(pickup_variant):
			continue
		var pickup := pickup_variant as CoinPickup
		if pickup != null:
			pickup.set_collection_active(active)


func get_pickup(coin_id: String) -> CoinPickup:
	var pickup_variant: Variant = _pickups.get(coin_id, null)
	if not is_instance_valid(pickup_variant):
		_pickups.erase(coin_id)
		return null
	return pickup_variant as CoinPickup


func get_spawned_coin_count() -> int:
	var count := 0
	for coin_id in _pickups:
		if is_instance_valid(_pickups[coin_id]):
			count += 1
	return count


func _on_pickup_collected(coin_id: String, value: int) -> void:
	coin_collected.emit(coin_id, value)


func _on_pickup_consumed(coin_id: String) -> void:
	coin_touched.emit(coin_id)
