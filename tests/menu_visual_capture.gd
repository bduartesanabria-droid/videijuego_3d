extends Node

const DEFAULT_WALLET_PATH := "user://racing_3d_wallet.cfg"
const DEFAULT_AUDIO_PATH := "user://racing_3d_audio.cfg"
const DEFAULT_PROFILE_PATH := "user://racing_3d_profile.cfg"

var _wallet_path: String
var _audio_path: String
var _profile_path: String


func _ready() -> void:
	var stamp := "%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	_wallet_path = "user://menu_capture_wallet_%s.cfg" % stamp
	_audio_path = "user://menu_capture_audio_%s.cfg" % stamp
	_profile_path = "user://menu_capture_profile_%s.cfg" % stamp
	CoinBank.set_save_path(_wallet_path)
	AudioSettings.set_save_path(_audio_path)
	PlayerProfile.set_save_path(_profile_path)
	call_deferred("_detach_and_capture")


func _detach_and_capture() -> void:
	reparent(get_tree().root)
	_run_captures()


func _run_captures() -> void:
	await GameFlow.go_to_main_menu("home", true)
	await _wait_frames(8)
	var menu := get_tree().current_scene as MainMenu
	await _capture("01_main_menu_home")

	menu.show_section(MainMenu.SECTION_CIRCUITS, true)
	menu.get_circuit_selector_view().select_track("green_valley")
	await _wait_frames(5)
	await _capture("02_circuits_green_valley")

	menu.get_circuit_selector_view().select_track("neon_city")
	await _wait_frames(5)
	await _capture("03_circuits_neon_city")

	menu.get_circuit_selector_view().select_track("mountain_rush")
	await _wait_frames(5)
	await _capture("04_circuits_mountain_rush")

	menu.show_section(MainMenu.SECTION_GARAGE, true)
	await _wait_frames(6)
	await _capture("05_garage")

	menu.show_section(MainMenu.SECTION_PROFILE, true)
	await _wait_frames(4)
	await _capture("06_profile")

	menu.show_section(MainMenu.SECTION_OPTIONS, true)
	await _wait_frames(4)
	await _capture("07_options")

	await GameFlow.launch_track("green_valley", true)
	await _wait_frames(8)
	var gv := get_tree().current_scene as Node3D
	var hud := gv.get_node("RaceHUD") as RaceHUD
	hud.toggle_pause()
	await _wait_frames(4)
	await _capture("08_race_pause_hud")
	hud.set_race_paused(false)

	GameFlow.stop_menu_music()
	CoinBank.set_save_path(DEFAULT_WALLET_PATH)
	AudioSettings.set_save_path(DEFAULT_AUDIO_PATH)
	PlayerProfile.set_save_path(DEFAULT_PROFILE_PATH)
	for temp_path in [_wallet_path, _audio_path, _profile_path]:
		var abs_path := ProjectSettings.globalize_path(temp_path)
		if FileAccess.file_exists(abs_path):
			DirAccess.remove_absolute(abs_path)

	print("MENU_VISUAL_CAPTURE: capturas completadas.")
	queue_free()
	get_tree().quit(0)


func _capture(capture_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := "user://menu_capture_%s.png" % capture_name
	image.save_png(path)
	print("CAPTURE: ", ProjectSettings.globalize_path(path))


func _wait_frames(count: int) -> void:
	for _i in range(count):
		await get_tree().process_frame
