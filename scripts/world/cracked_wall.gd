class_name CrackedWall
extends StaticBody3D

@export var bonus_coins: int = 35

var _broken: bool = false
var _wall_sprite: AnimatedSprite3D = null


func _ready() -> void:
	add_to_group("cracked_wall")
	_wall_sprite = SpriteHelper25D.create_animated_sprite({
		"break": {"folder": "res://assets/textures/obstacles/cracked_wall/", "prefix": "break", "count": 4, "fps": 10.0, "loop": false}
	}, 0.0085, 1.0, "break")
	_wall_sprite.stop()
	_wall_sprite.frame = 0
	add_child(_wall_sprite)


func shatter() -> void:
	if _broken:
		return
	_broken = true
	GameManager.add_coin(bonus_coins)
	if _wall_sprite:
		_wall_sprite.play("break")
	PaperVFX.spawn_confetti(get_tree().current_scene, global_position + Vector3(0.0, 0.6, 0.0), Color(0.85, 0.68, 0.42, 1.0), 26)
	await get_tree().create_timer(0.35).timeout
	queue_free()
