extends Area3D

@export var value: int = 1
@export var magnet_range: float = 3.2

var _player: Node3D = null

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	rotate_y(2.4 * delta)
	if GameManager.jade_shards >= 2:
		if _player == null:
			_player = get_tree().get_first_node_in_group("player") as Node3D
		if _player and global_position.distance_to(_player.global_position + Vector3(0, 0.7, 0)) <= magnet_range:
			global_position = global_position.move_toward(_player.global_position + Vector3(0, 0.7, 0), 8.5 * delta)

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		GameManager.add_coin(value)
		queue_free()
