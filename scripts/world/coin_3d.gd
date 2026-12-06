extends Area3D

@export var value: int = 1

var _player: Node3D = null
var _collected: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if _collected:
		return
	rotate_y(2.4 * delta)
	var magnet_r := GameManager.get_coin_magnet_radius()
	if magnet_r > 0.0:
		if _player == null or not is_instance_valid(_player):
			_player = get_tree().get_first_node_in_group("player") as Node3D
		if _player:
			var has_active_magnet := GameManager.powerup_magnet_timer > 0.0
			var player_moved := absf(_player.global_position.x) >= 0.6 or (_player is CharacterBody3D and absf((_player as CharacterBody3D).velocity.x) > 0.25)
			if not has_active_magnet and not player_moved:
				return
			var target := _player.global_position + Vector3(0.0, 0.7, 0.0)
			var dist := global_position.distance_to(target)
			if dist <= magnet_r:
				var pull_speed := 15.0 if has_active_magnet else 9.0
				global_position = global_position.move_toward(target, pull_speed * delta)


func _on_body_entered(body: Node3D) -> void:
	if _collected or body == null or not body.is_in_group("player"):
		return
	_collected = true
	set_deferred("monitoring", false)
	AudioManager.play_sfx("coin", -6.5)
	GameManager.add_coin(value)
	queue_free()
