class_name Camera25D
extends Camera3D

## Smooth 2.5D side-scrolling diorama camera.
## Uses a narrow telephoto FOV (24 deg) and nearly level side angle (-2.5 deg)
## so gameplay reads like a crisp 2D platformer while preserving 3D shadows & 5-layer parallax.

@export var target_path: NodePath = NodePath("../Player3D")
@export var z_distance: float = 14.5
@export var base_height: float = 2.10
@export var pitch_degrees: float = -2.5
@export var look_ahead_x: float = 1.6
@export var follow_smooth_x: float = 6.5
@export var follow_smooth_y: float = 4.0
@export var vertical_deadzone_top: float = 2.1
@export var min_x: float = 3.5
@export var max_x: float = 51.0

var _target: Node3D
var _current_look_ahead: float = 1.8


func _ready() -> void:
	fov = 24.0
	rotation_degrees = Vector3(pitch_degrees, 0.0, 0.0)
	_target = get_node_or_null(target_path) as Node3D
	if _target == null:
		_target = get_tree().get_first_node_in_group("player") as Node3D
	if _target:
		var start_x := clampf(_target.global_position.x + look_ahead_x, min_x, max_x)
		global_position = Vector3(start_x, base_height, z_distance)


func _physics_process(delta: float) -> void:
	if _target == null or not is_instance_valid(_target):
		_target = get_tree().get_first_node_in_group("player") as Node3D
		if _target == null:
			return

	var facing: int = 1
	if "facing_dir" in _target:
		facing = int(_target.facing_dir)

	var desired_ahead := look_ahead_x * float(facing)
	_current_look_ahead = lerpf(_current_look_ahead, desired_ahead, minf(1.0, 3.5 * delta))

	var target_x := clampf(_target.global_position.x + _current_look_ahead, min_x, max_x)

	# Keep camera height rock-steady on ground & normal jumps; pan up gently only on high jumps
	var target_y := base_height
	if _target.global_position.y > vertical_deadzone_top:
		target_y = base_height + (_target.global_position.y - vertical_deadzone_top) * 0.65

	global_position.x = lerpf(global_position.x, target_x, minf(1.0, follow_smooth_x * delta))
	global_position.y = lerpf(global_position.y, target_y, minf(1.0, follow_smooth_y * delta))
	global_position.z = z_distance
