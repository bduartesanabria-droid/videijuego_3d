extends RefCounted
class_name VehicleCatalog

const VEHICLE_RESOURCE_PATHS := [
	"res://resources/vehicles/catalog/apex_gt.tres",
]


static func get_all_vehicles() -> Array[VehicleDefinition]:
	var vehicles: Array[VehicleDefinition] = []
	for path in VEHICLE_RESOURCE_PATHS:
		if ResourceLoader.exists(path):
			var vehicle := ResourceLoader.load(path) as VehicleDefinition
			if vehicle != null:
				vehicles.append(vehicle)
	vehicles.sort_custom(
		func(first: VehicleDefinition, second: VehicleDefinition) -> bool:
			return first.sort_order < second.sort_order
	)
	return vehicles


static func get_vehicle_by_id(vehicle_id: String) -> VehicleDefinition:
	for vehicle in get_all_vehicles():
		if vehicle.id == vehicle_id:
			return vehicle
	return null


static func get_default_vehicle() -> VehicleDefinition:
	for vehicle in get_all_vehicles():
		if vehicle.unlocked_by_default:
			return vehicle
	return null
