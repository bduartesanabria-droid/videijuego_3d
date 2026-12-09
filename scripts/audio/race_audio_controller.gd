extends Node
class_name RaceAudioController

@export var player_path: NodePath = NodePath("../AITestTrack/VehicleTestTrack/PlayerCar")
@export var race_manager_path: NodePath = NodePath("../RaceManager")
@export var coin_field_path: NodePath = NodePath("../CoinField")

const AUDIO_PATHS := {
	"music": "res://assets/audio/race_music.wav",
	"engine": "res://assets/audio/engine_loop.wav",
	"brake": "res://assets/audio/brake_squeal.wav",
	"drift": "res://assets/audio/drift_loop.wav",
	"coin": "res://assets/audio/coin_pickup.wav",
	"countdown": "res://assets/audio/countdown_tick.wav",
	"go": "res://assets/audio/race_go.wav",
	"finish": "res://assets/audio/race_finish.wav",
	"victory": "res://assets/audio/race_victory.wav",
}

@onready var music_player: AudioStreamPlayer = $Music
@onready var engine_player: AudioStreamPlayer3D = $Engine
@onready var brake_player: AudioStreamPlayer3D = $Brake
@onready var drift_player: AudioStreamPlayer3D = $Drift
@onready var coin_player: AudioStreamPlayer3D = $Coin
@onready var countdown_player: AudioStreamPlayer = $Countdown
@onready var go_player: AudioStreamPlayer = $Go
@onready var finish_player: AudioStreamPlayer = $Finish
@onready var victory_player: AudioStreamPlayer = $Victory

var player_vehicle: ArcadeVehicleController
var race_manager: RaceManager
var coin_field: CoinField
var engine_start_count: int = 0
var brake_play_count: int = 0
var last_engine_pitch: float = 1.0
var last_engine_volume_db: float = -80.0

var _last_countdown_text: String = ""
var _last_race_state: int = -1


func _ready() -> void:
	player_vehicle = get_node_or_null(player_path) as ArcadeVehicleController
	race_manager = get_node_or_null(race_manager_path) as RaceManager
	coin_field = get_node_or_null(coin_field_path) as CoinField
	if player_vehicle == null or race_manager == null:
		push_error("RaceAudioController necesita el coche jugador y RaceManager.")
		set_process(false)
		return

	_load_player_stream(music_player, AUDIO_PATHS["music"])
	_load_player_stream(engine_player, AUDIO_PATHS["engine"])
	_load_player_stream(brake_player, AUDIO_PATHS["brake"])
	_load_player_stream(drift_player, AUDIO_PATHS["drift"])
	_load_player_stream(coin_player, AUDIO_PATHS["coin"])
	_load_player_stream(countdown_player, AUDIO_PATHS["countdown"])
	_load_player_stream(go_player, AUDIO_PATHS["go"])
	_load_player_stream(finish_player, AUDIO_PATHS["finish"])
	_load_player_stream(victory_player, AUDIO_PATHS["victory"])
	_configure_loop(engine_player)
	_configure_loop(drift_player)
	_configure_loop(music_player)
	_play_if_available(music_player)
	if _play_if_available(engine_player):
		engine_start_count += 1
	race_manager.race_completed.connect(_on_race_completed)
	if coin_field != null:
		coin_field.coin_touched.connect(_on_coin_touched)
	_update_audio_position()


func _process(_delta: float) -> void:
	if player_vehicle == null or race_manager == null:
		return
	_update_audio_position()
	_update_engine_sound()
	_update_brake_sound()
	_update_drift_sound()
	_update_race_cues()


func play_countdown_tick() -> void:
	_play_if_available(countdown_player)


func play_race_go() -> void:
	_play_if_available(go_player)


func play_race_finish() -> void:
	_play_if_available(finish_player)


func play_victory() -> void:
	_play_if_available(victory_player)


func play_coin_pickup_at(world_position: Vector3) -> void:
	coin_player.global_position = world_position
	_play_if_available(coin_player)


func _load_player_stream(player: Node, resource_path: String) -> void:
	if not ResourceLoader.exists(resource_path):
		push_warning("Audio opcional no disponible: %s" % resource_path)
		return
	var loaded_stream := ResourceLoader.load(resource_path) as AudioStream
	if loaded_stream == null:
		push_warning("No se pudo cargar audio opcional: %s" % resource_path)
		return
	if player is AudioStreamPlayer:
		(player as AudioStreamPlayer).stream = loaded_stream
	elif player is AudioStreamPlayer3D:
		(player as AudioStreamPlayer3D).stream = loaded_stream


func _get_wav_stream(player: Node) -> AudioStreamWAV:
	if player is AudioStreamPlayer:
		return (player as AudioStreamPlayer).stream as AudioStreamWAV
	if player is AudioStreamPlayer3D:
		return (player as AudioStreamPlayer3D).stream as AudioStreamWAV
	return null


func _player_has_stream(player: Node) -> bool:
	if player is AudioStreamPlayer:
		return (player as AudioStreamPlayer).stream != null
	if player is AudioStreamPlayer3D:
		return (player as AudioStreamPlayer3D).stream != null
	return false


func _play_if_available(player: Node) -> bool:
	if not _player_has_stream(player):
		return false
	player.call("play")
	return true


func _configure_loop(player: Node) -> void:
	var wav := _get_wav_stream(player)
	if wav == null:
		return
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	var bytes_per_sample := 2 if wav.format == AudioStreamWAV.FORMAT_16_BITS else 1
	var channels := 2 if wav.stereo else 1
	wav.loop_end = int(wav.data.size() / (bytes_per_sample * channels))


func _update_audio_position() -> void:
	var position := player_vehicle.global_position
	engine_player.global_position = position
	brake_player.global_position = position
	drift_player.global_position = position
	coin_player.global_position = position


func _update_engine_sound() -> void:
	var speed_ratio := clampf(
		absf(player_vehicle.forward_speed) / maxf(player_vehicle.max_forward_speed, 1.0),
		0.0,
		1.0
	)
	var acceleration := player_vehicle.throttle_amount
	last_engine_pitch = clampf(0.7 + speed_ratio * 1.1 + acceleration * 0.24, 0.65, 1.9)
	last_engine_volume_db = lerpf(-25.0, -9.0, speed_ratio) + acceleration * 2.0
	engine_player.pitch_scale = last_engine_pitch
	engine_player.volume_db = last_engine_volume_db
	if not engine_player.playing and _play_if_available(engine_player):
		engine_start_count += 1


func _update_brake_sound() -> void:
	if player_vehicle.brake_amount <= 0.15 or absf(player_vehicle.forward_speed) < 3.0:
		return
	if not brake_player.playing:
		if _play_if_available(brake_player):
			brake_play_count += 1


func _update_drift_sound() -> void:
	var should_play := (
		player_vehicle.is_handbraking
		and absf(player_vehicle.forward_speed) > 4.0
	)
	if should_play:
		var speed_ratio := clampf(
			absf(player_vehicle.forward_speed) / player_vehicle.max_forward_speed,
			0.0,
			1.0
		)
		drift_player.volume_db = lerpf(-25.0, -12.0, speed_ratio)
		if not drift_player.playing:
			_play_if_available(drift_player)
	elif drift_player.playing:
		drift_player.stop()


func _update_race_cues() -> void:
	var countdown_text := race_manager.countdown_text
	if (
		race_manager.race_state == RaceManager.RaceState.COUNTDOWN
		and countdown_text != _last_countdown_text
		and countdown_text.is_valid_int()
	):
		play_countdown_tick()
	elif (
		race_manager.race_state == RaceManager.RaceState.RACING
		and _last_race_state != RaceManager.RaceState.RACING
	):
		play_race_go()
	_last_countdown_text = countdown_text
	_last_race_state = race_manager.race_state


func _on_coin_touched(_coin_id: String) -> void:
	play_coin_pickup_at(player_vehicle.global_position)


func _on_race_completed(_results_text: String) -> void:
	if race_manager.get_player_position() == 1:
		play_victory()
	else:
		play_race_finish()
