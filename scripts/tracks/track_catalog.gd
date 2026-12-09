extends RefCounted
class_name TrackCatalog

const TRACK_RESOURCE_PATHS := [
	"res://resources/tracks/catalog/green_valley.tres",
	"res://resources/tracks/catalog/neon_city.tres",
	"res://resources/tracks/catalog/mountain_rush.tres",
]


static func get_all_tracks() -> Array[TrackDefinition]:
	var tracks: Array[TrackDefinition] = []
	for path in TRACK_RESOURCE_PATHS:
		if ResourceLoader.exists(path):
			var track := ResourceLoader.load(path) as TrackDefinition
			if track != null:
				tracks.append(track)
	tracks.sort_custom(
		func(first: TrackDefinition, second: TrackDefinition) -> bool:
			return first.sort_order < second.sort_order
	)
	return tracks


static func get_track_by_id(track_id: String) -> TrackDefinition:
	for track in get_all_tracks():
		if track.id == track_id:
			return track
	return null


static func get_default_playable_track() -> TrackDefinition:
	for track in get_all_tracks():
		if track.is_available and not track.scene_path.is_empty():
			return track
	return null


static func get_available_count() -> int:
	var count := 0
	for track in get_all_tracks():
		if track.is_available:
			count += 1
	return count
