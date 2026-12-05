extends Area3D

@export var value: int = 1

var _player: Node3D = null


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	rotate_y(2.4 * delta)
	var magnet_r := GameManager.get_coin_magnet_radius()
	if magnet_r > 0.0:
		if _player == null or not is_instance_valid(_player):
			_player = get_tree().get_first_node_in_group("player") as Node3D
		if _player:
			var target := _player.global_position + Vector3(0.0, 0.7, 0.0)
			var dist := global_position.distance_to(target)
			if dist <= magnet_r:
				var pull_speed := 15.0 if GameManager.powerup_magnet_timer > 0.0 else 9.0
				global_position = global_position.move_toward(target, pull_speed * delta)


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		AudioManager.play_sfx("coin", -6.5)
		GameManager.add_coin(value)
		queue_free()
