extends Node
class_name PersistentPlayerProfile

signal profile_changed

const DEFAULT_SAVE_PATH := "user://racing_3d_profile.cfg"

var save_path: String = DEFAULT_SAVE_PATH
var races_completed: int = 0
var wins: int = 0
var best_race_time: float = -1.0
var best_lap_time: float = -1.0
var best_race_track_id: String = ""
var selected_track_id: String = "green_valley"
var selected_vehicle_id: String = "apex_gt"


func _ready() -> void:
	reload()


func set_save_path(path: String) -> void:
	if path.is_empty():
		push_error("PlayerProfile necesita una ruta de guardado válida.")
		return
	save_path = path
	reload()


func reload() -> void:
	races_completed = 0
	wins = 0
	best_race_time = -1.0
	best_lap_time = -1.0
	best_race_track_id = ""
	selected_track_id = "green_valley"
	selected_vehicle_id = "apex_gt"

	var config := ConfigFile.new()
	if config.load(save_path) != OK:
		profile_changed.emit()
		return

	races_completed = maxi(0, int(config.get_value("stats", "races_completed", 0)))
	wins = maxi(0, int(config.get_value("stats", "wins", 0)))
	best_race_time = float(config.get_value("stats", "best_race_time", -1.0))
	best_lap_time = float(config.get_value("stats", "best_lap_time", -1.0))
	best_race_track_id = String(config.get_value("stats", "best_race_track_id", ""))
	selected_track_id = String(config.get_value("selection", "track_id", "green_valley"))
	selected_vehicle_id = String(config.get_value("selection", "vehicle_id", "apex_gt"))
	profile_changed.emit()


func set_selected_track(track_id: String) -> void:
	if track_id.is_empty() or selected_track_id == track_id:
		return
	selected_track_id = track_id
	_save()
	profile_changed.emit()


func set_selected_vehicle(vehicle_id: String) -> void:
	if vehicle_id.is_empty() or selected_vehicle_id == vehicle_id:
		return
	selected_vehicle_id = vehicle_id
	_save()
	profile_changed.emit()


func record_race_result(
	track_id: String,
	position: int,
	race_time_sec: float,
	lap_time_sec: float
) -> void:
	races_completed += 1
	if position == 1:
		wins += 1
	if race_time_sec > 0.0 and (best_race_time < 0.0 or race_time_sec < best_race_time):
		best_race_time = race_time_sec
		best_race_track_id = track_id
	if lap_time_sec > 0.0 and (best_lap_time < 0.0 or lap_time_sec < best_lap_time):
		best_lap_time = lap_time_sec
	_save()
	profile_changed.emit()


func has_race_records() -> bool:
	return races_completed > 0


static func format_optional_time(time_value: float) -> String:
	if time_value < 0.0:
		return "Sin registro"
	var minutes := int(floor(time_value / 60.0))
	var seconds := fmod(time_value, 60.0)
	return "%02d:%05.2f" % [minutes, seconds]


func _save() -> Error:
	var config := ConfigFile.new()
	config.set_value("stats", "races_completed", races_completed)
	config.set_value("stats", "wins", wins)
	config.set_value("stats", "best_race_time", best_race_time)
	config.set_value("stats", "best_lap_time", best_lap_time)
	config.set_value("stats", "best_race_track_id", best_race_track_id)
	config.set_value("selection", "track_id", selected_track_id)
	config.set_value("selection", "vehicle_id", selected_vehicle_id)
	var save_error := config.save(save_path)
	if save_error != OK:
		push_warning("No se pudo guardar el perfil en %s (error %d)." % [save_path, save_error])
	return save_error
