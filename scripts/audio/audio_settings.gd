extends Node
class_name AudioSettingsService

signal settings_changed(music_volume: float, sfx_volume: float, muted: bool)
signal master_volume_changed(master_volume: float)

const SAVE_PATH := "user://racing_3d_audio.cfg"
const MASTER_BUS := "Master"
const MUSIC_BUS := "Music"
const SFX_BUS := "SFX"

var save_path: String = SAVE_PATH
var master_volume: float = 1.0
var music_volume: float = 0.72
var sfx_volume: float = 0.82
var muted: bool = false


func _ready() -> void:
	_ensure_audio_buses()
	_load_settings()
	_apply_settings()


func set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0.0, 1.0)
	_apply_settings()
	_save_settings()
	master_volume_changed.emit(master_volume)
	settings_changed.emit(music_volume, sfx_volume, muted)


func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	_apply_settings()
	_save_settings()
	settings_changed.emit(music_volume, sfx_volume, muted)


func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	_apply_settings()
	_save_settings()
	settings_changed.emit(music_volume, sfx_volume, muted)


func set_save_path(path: String) -> void:
	if path.is_empty():
		push_error("AudioSettings necesita una ruta de guardado válida.")
		return
	save_path = path
	master_volume = 1.0
	music_volume = 0.72
	sfx_volume = 0.82
	muted = false
	_load_settings()
	_apply_settings()
	master_volume_changed.emit(master_volume)
	settings_changed.emit(music_volume, sfx_volume, muted)


func set_muted(value: bool) -> void:
	muted = value
	_apply_settings()
	_save_settings()
	settings_changed.emit(music_volume, sfx_volume, muted)


func toggle_mute() -> bool:
	set_muted(not muted)
	return muted


func get_bus_index(bus_name: String) -> int:
	return AudioServer.get_bus_index(bus_name)


func _ensure_audio_buses() -> void:
	_ensure_bus(MASTER_BUS)
	_ensure_bus(MUSIC_BUS)
	_ensure_bus(SFX_BUS)


func _ensure_bus(bus_name: String) -> void:
	var bus_index := AudioServer.get_bus_index(bus_name)
	if bus_index < 0:
		AudioServer.add_bus()
		bus_index = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus_index, bus_name)
	if bus_name != MASTER_BUS:
		AudioServer.set_bus_send(bus_index, MASTER_BUS)


func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(save_path) != OK:
		return
	master_volume = clampf(float(config.get_value("audio", "master_volume", master_volume)), 0.0, 1.0)
	music_volume = clampf(float(config.get_value("audio", "music_volume", music_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(config.get_value("audio", "sfx_volume", sfx_volume)), 0.0, 1.0)
	muted = bool(config.get_value("audio", "muted", muted))


func _apply_settings() -> void:
	var music_bus := AudioServer.get_bus_index(MUSIC_BUS)
	var sfx_bus := AudioServer.get_bus_index(SFX_BUS)
	var master_bus := AudioServer.get_bus_index(MASTER_BUS)
	if music_bus >= 0:
		AudioServer.set_bus_volume_db(music_bus, _volume_to_db(music_volume))
	if sfx_bus >= 0:
		AudioServer.set_bus_volume_db(sfx_bus, _volume_to_db(sfx_volume))
	if master_bus >= 0:
		AudioServer.set_bus_volume_db(master_bus, _volume_to_db(master_volume))
		AudioServer.set_bus_mute(master_bus, muted)


func _volume_to_db(value: float) -> float:
	if value <= 0.001:
		return -80.0
	return linear_to_db(value)


func _save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "master_volume", master_volume)
	config.set_value("audio", "music_volume", music_volume)
	config.set_value("audio", "sfx_volume", sfx_volume)
	config.set_value("audio", "muted", muted)
	var save_error := config.save(save_path)
	if save_error != OK:
		push_warning("No se pudieron guardar los ajustes de audio (error %d)." % save_error)
