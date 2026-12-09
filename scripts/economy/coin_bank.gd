extends Node
class_name PersistentCoinBank

signal balance_changed(new_balance: int)

const DEFAULT_SAVE_PATH := "user://racing_3d_wallet.cfg"

var save_path: String = DEFAULT_SAVE_PATH
var balance: int = 0

var _collected_coin_ids: Dictionary = {}
var _claimed_reward_ids: Dictionary = {}


func _ready() -> void:
	reload()


func set_save_path(path: String) -> void:
	if path.is_empty():
		push_error("CoinBank necesita una ruta de guardado válida.")
		return
	save_path = path
	reload()


func reload() -> void:
	balance = 0
	_collected_coin_ids.clear()
	_claimed_reward_ids.clear()

	var config := ConfigFile.new()
	if config.load(save_path) != OK:
		balance_changed.emit(balance)
		return

	balance = maxi(0, int(config.get_value("wallet", "balance", 0)))
	for coin_id in config.get_value("ledger", "collected_coin_ids", PackedStringArray()):
		_collected_coin_ids[String(coin_id)] = true
	for reward_id in config.get_value("ledger", "claimed_reward_ids", PackedStringArray()):
		_claimed_reward_ids[String(reward_id)] = true
	balance_changed.emit(balance)


func get_balance() -> int:
	return balance


func has_collected_coin(coin_id: String) -> bool:
	return _collected_coin_ids.has(coin_id)


func has_claimed_reward(reward_id: String) -> bool:
	return _claimed_reward_ids.has(reward_id)


func try_collect_coin(coin_id: String, value: int = 1) -> bool:
	if coin_id.is_empty() or value <= 0 or has_collected_coin(coin_id):
		return false

	_collected_coin_ids[coin_id] = true
	balance += value
	if _save() != OK:
		_collected_coin_ids.erase(coin_id)
		balance -= value
		return false

	balance_changed.emit(balance)
	return true


func try_claim_reward(reward_id: String, value: int) -> bool:
	if reward_id.is_empty() or value <= 0 or has_claimed_reward(reward_id):
		return false

	_claimed_reward_ids[reward_id] = true
	balance += value
	if _save() != OK:
		_claimed_reward_ids.erase(reward_id)
		balance -= value
		return false

	balance_changed.emit(balance)
	return true


func _save() -> Error:
	var config := ConfigFile.new()
	config.set_value("wallet", "balance", balance)
	config.set_value("ledger", "collected_coin_ids", _sorted_ids(_collected_coin_ids))
	config.set_value("ledger", "claimed_reward_ids", _sorted_ids(_claimed_reward_ids))
	var save_error := config.save(save_path)
	if save_error != OK:
		push_error("No se pudo guardar el monedero en %s (error %d)." % [save_path, save_error])
	return save_error


func _sorted_ids(ids: Dictionary) -> PackedStringArray:
	var keys := PackedStringArray()
	for key in ids:
		keys.append(String(key))
	keys.sort()
	return keys
