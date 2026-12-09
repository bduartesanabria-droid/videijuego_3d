extends CanvasLayer
class_name RaceHUD

@onready var speed_label: Label = $RacePanel/Rows/Speed
@onready var position_label: Label = $RacePanel/Rows/Position
@onready var lap_label: Label = $RacePanel/Rows/Lap
@onready var time_label: Label = $RacePanel/Rows/Time
@onready var lap_time_label: Label = $RacePanel/Rows/LapTime
@onready var coins_label: Label = $RacePanel/Rows/Coins
@onready var countdown_label: Label = $Countdown
@onready var results_panel: PanelContainer = $ResultsPanel
@onready var results_label: Label = $ResultsPanel/Rows/Results
@onready var restart_button: Button = $ResultsPanel/Rows/RestartButton
@onready var select_circuit_button: Button = $ResultsPanel/Rows/SelectCircuitButton
@onready var main_menu_button: Button = $ResultsPanel/Rows/MainMenuButton
@onready var finish_notice: Label = $FinishNotice
@onready var pause_button: Button = $PauseButton
@onready var pause_panel: PanelContainer = $PausePanel
@onready var resume_button: Button = $PausePanel/Rows/ResumeButton
@onready var pause_restart_button: Button = $PausePanel/Rows/PauseRestartButton
@onready var pause_select_circuit_button: Button = $PausePanel/Rows/PauseSelectCircuitButton
@onready var pause_main_menu_button: Button = $PausePanel/Rows/PauseMainMenuButton

var race_manager: Node
var player_vehicle: ArcadeVehicleController


func _ready() -> void:
	race_manager = get_tree().get_first_node_in_group("race_manager")
	player_vehicle = get_tree().get_first_node_in_group("player_vehicle") as ArcadeVehicleController
	if race_manager == null or player_vehicle == null:
		push_error("RaceHUD no encontró RaceManager o el vehículo jugador.")
		return
	race_manager.race_completed.connect(_on_race_completed)
	race_manager.coins_changed.connect(_on_coins_changed)
	restart_button.pressed.connect(_on_restart_pressed)
	select_circuit_button.pressed.connect(_on_select_circuit_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)
	pause_button.pressed.connect(toggle_pause)
	resume_button.pressed.connect(func() -> void: set_race_paused(false))
	pause_restart_button.pressed.connect(_on_restart_pressed)
	pause_select_circuit_button.pressed.connect(_on_select_circuit_pressed)
	pause_main_menu_button.pressed.connect(_on_main_menu_pressed)

	RacingUITheme.style_button(restart_button, true, RacingUITheme.ACCENT_ORANGE)
	RacingUITheme.style_button(select_circuit_button, false)
	RacingUITheme.style_button(main_menu_button, false)
	RacingUITheme.style_button(pause_button, false)
	RacingUITheme.style_button(resume_button, true, RacingUITheme.ACCENT_ORANGE)
	RacingUITheme.style_button(pause_restart_button, false)
	RacingUITheme.style_button(pause_select_circuit_button, false)
	RacingUITheme.style_button(pause_main_menu_button, false)
	for btn in [
		restart_button,
		select_circuit_button,
		main_menu_button,
		pause_button,
		resume_button,
		pause_restart_button,
		pause_select_circuit_button,
		pause_main_menu_button,
	]:
		RacingUITheme.attach_button_motion(btn)


func _unhandled_input(event: InputEvent) -> void:
	if race_manager == null or race_manager.race_finished:
		return
	if event.is_action_pressed("pause_game") and not event.is_echo():
		toggle_pause()
		get_viewport().set_input_as_handled()


func toggle_pause() -> void:
	if race_manager != null and race_manager.race_finished:
		return
	set_race_paused(not pause_panel.visible)


func set_race_paused(paused: bool) -> void:
	pause_panel.visible = paused
	get_tree().paused = paused


func _process(_delta: float) -> void:
	if race_manager == null or player_vehicle == null:
		return

	var player_state: Dictionary = race_manager.get_player_state()
	var completed_laps := int(player_state.get("laps_completed", 0))
	var current_lap := mini(completed_laps + 1, race_manager.laps_to_complete)
	var player_finished := bool(player_state.get("finished", false))

	speed_label.text = "%03d km/h" % roundi(player_vehicle.get_speed_kmh())
	position_label.text = "POSICIÓN  %d / %d" % [
		race_manager.get_player_position(),
		race_manager.participant_states.size(),
	]
	lap_label.text = (
		"VUELTA  %d / %d"
		% [current_lap, race_manager.laps_to_complete]
	)
	time_label.text = "TIEMPO  " + race_manager.format_time(race_manager.race_time)
	lap_time_label.text = "VUELTA  " + race_manager.format_time(
		race_manager.get_player_lap_time()
	)
	coins_label.text = "MONEDAS: %03d" % race_manager.coins_collected_this_race

	countdown_label.text = race_manager.countdown_text
	countdown_label.visible = not countdown_label.text.is_empty() and not pause_panel.visible
	finish_notice.visible = (
		race_manager.race_state == 1
		and player_finished
		and not pause_panel.visible
	)
	pause_button.visible = not race_manager.race_finished
	results_panel.visible = race_manager.race_finished
	if results_panel.visible:
		pause_panel.visible = false
		results_label.text = race_manager.get_results_text()


func _on_race_completed(results_text: String) -> void:
	set_race_paused(false)
	results_label.text = results_text
	results_panel.visible = true


func _on_coins_changed(collected_count: int) -> void:
	coins_label.text = "MONEDAS: %03d" % collected_count


func _on_restart_pressed() -> void:
	set_race_paused(false)
	results_panel.visible = false
	race_manager.restart_race()


func _on_select_circuit_pressed() -> void:
	set_race_paused(false)
	var game_flow := get_node_or_null("/root/GameFlow")
	if game_flow != null:
		game_flow.go_to_main_menu("circuits")


func _on_main_menu_pressed() -> void:
	set_race_paused(false)
	var game_flow := get_node_or_null("/root/GameFlow")
	if game_flow != null:
		game_flow.go_to_main_menu("home")
