extends Area3D

@export var value: int = 1

var _sprite: Node3D = null
var _collected: bool = false


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for child in get_children():
		if child is Sprite3D:
			_sprite = child as Node3D
			break
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if _collected:
		return
	var player := GameManager.get_player()
	if player != null:
		var dx_cam := absf(global_position.x - player.global_position.x)
		if dx_cam > 16.5:
			return
		var magnet_r := GameManager.get_coin_magnet_radius()
		if magnet_r > 0.0 and dx_cam <= magnet_r + 0.5:
			var has_active_magnet := GameManager.powerup_magnet_timer > 0.0
			var player_moved := absf(player.global_position.x) >= 0.6 or absf(player.velocity.x) > 0.25
			if has_active_magnet or player_moved:
				var target := player.global_position + Vector3(0.0, 0.7, 0.0)
				if global_position.distance_squared_to(target) <= magnet_r * magnet_r:
					var pull_speed := 15.0 if has_active_magnet else 9.0
					global_position = global_position.move_toward(target, pull_speed * delta)
	if _sprite != null:
		_sprite.rotate_y(2.4 * delta)


func _on_body_entered(body: Node3D) -> void:
	if _collected or body == null or not body.is_in_group("player"):
		return
	_collected = true
	set_deferred("monitoring", false)
	AudioManager.play_sfx("coin", -6.5)
	GameManager.add_coin(value)
	queue_free()
