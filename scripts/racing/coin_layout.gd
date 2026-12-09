extends Resource
class_name CoinLayout

@export var layout_id: String = "track"
@export var coin_positions: PackedVector3Array = PackedVector3Array()
@export var coin_ids: PackedStringArray = PackedStringArray()
@export_range(1, 1000, 1) var coin_value: int = 1
@export var coin_values: PackedInt32Array = PackedInt32Array()


func get_coin_id(index: int) -> String:
	if index < 0 or index >= coin_positions.size() or index >= coin_ids.size():
		return ""
	return "%s:coin:%s" % [layout_id, coin_ids[index]]


func get_coin_value(index: int) -> int:
	if index >= 0 and index < coin_values.size():
		return maxi(coin_values[index], 1)
	return coin_value
