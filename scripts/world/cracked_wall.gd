class_name CrackedWall
extends StaticBody3D

const CHAPTER_WALL_TINTS: Array[Color] = [
	Color(1.06, 0.98, 0.86, 1.0),
	Color(1.10, 0.82, 0.68, 1.0),
	Color(0.58, 0.88, 0.86, 1.0),
	Color(0.76, 0.84, 1.02, 1.0),
	Color(0.96, 0.84, 0.68, 1.0)
]

const CHAPTER_SHATTER_COLORS: Array[Color] = [
	Color(0.85, 0.68, 0.42, 1.0),
	Color(0.84, 0.48, 0.32, 1.0),
	Color(0.24, 0.72, 0.68, 1.0),
	Color(0.95, 0.54, 0.24, 1.0),
	Color(0.92, 0.76, 0.36, 1.0)
]

@export var bonus_coins: int = 35
@export var chapter_index: int = 0

var _broken: bool = false
var _wall_sprite: AnimatedSprite3D = null


func _ready() -> void:
	add_to_group("cracked_wall")
	var ch_i := clampi(chapter_index, 0, 4)
	_wall_sprite = SpriteHelper25D.create_animated_sprite({
		"break": {"folder": "res://assets/textures/obstacles/cracked_wall/", "prefix": "break", "count": 4, "fps": 10.0, "loop": false}
	}, 0.0082, 0.08, "break")
	_wall_sprite.modulate = CHAPTER_WALL_TINTS[ch_i]
	_wall_sprite.stop()
	_wall_sprite.frame = 0
	add_child(_wall_sprite)


func shatter() -> void:
	if _broken:
		return
	_broken = true
	AudioManager.play_sfx("cracked_break", -3.0)
	var ch_i := clampi(chapter_index, 0, 4)
	GameManager.add_coin(bonus_coins)
	if _wall_sprite:
		_wall_sprite.play("break")
	PaperVFX.spawn_confetti(get_parent() if get_parent() else get_tree().current_scene, global_position + Vector3(0.0, 0.6, 0.0), CHAPTER_SHATTER_COLORS[ch_i], 26)
	await get_tree().create_timer(0.35).timeout
	queue_free()
