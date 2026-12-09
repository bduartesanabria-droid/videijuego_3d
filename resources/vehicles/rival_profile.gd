extends Resource
class_name RivalProfile

@export var rival_name: String = "Rival"
@export var max_speed: float = 25.0
@export var cruise_speed: float = 18.0
@export var corner_speed: float = 10.0
@export_range(0.0, 1.0, 0.01) var corner_slowdown: float = 0.8
@export_range(0.05, 1.0, 0.01) var acceleration_gain: float = 0.25
@export_range(0.05, 1.0, 0.01) var braking_gain: float = 0.35
@export_range(0.2, 4.0, 0.1) var steering_gain: float = 1.7
@export_range(2.0, 12.0, 0.5) var waypoint_radius: float = 4.5
@export_range(-8.0, 8.0, 0.25) var lane_offset: float = 0.0
@export_range(4.0, 18.0, 0.5) var route_recovery_distance: float = 8.0
@export_range(4.0, 18.0, 0.5) var route_recovery_speed: float = 9.0
@export_range(3.0, 18.0, 0.5) var obstacle_lookahead: float = 10.0
@export_range(0.0, 1.0, 0.05) var obstacle_steering: float = 0.85
@export_range(0.0, 20.0, 0.5) var obstacle_speed: float = 6.0
@export_range(0.5, 6.0, 0.1) var stuck_timeout: float = 2.2
@export_range(0.3, 2.0, 0.1) var recovery_reverse_duration: float = 0.9
@export_range(1, 5, 1) var max_recovery_attempts: int = 2
@export var paint_color: Color = Color(0.2, 0.55, 0.9, 1)
