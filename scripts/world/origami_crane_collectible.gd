class_name OrigamiCraneCollectible
extends Area3D

var _base_y: float = 0.0
var _t: float = 0.0
var _collected: bool = false


func _ready() -> void:
	add_to_group("guide_pickup")
	_base_y = position.y
	body_entered.connect(_on_body_entered)
	_build_visual()


func _build_visual() -> void:
	var spr := SpriteHelper25D.create_static_sprite("res://assets/textures/items_charms/powerups/collectible_golden_crane.png", 0.0044, 0.0)
	spr.name = "GoldenCraneSprite"
	add_child(spr)

	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.65
	col.shape = sph
	add_child(col)


func _process(delta: float) -> void:
	_t += delta
	position.y = _base_y + sin(_t * 3.2) * 0.22
	rotate_y(2.2 * delta)


func _on_body_entered(body: Node3D) -> void:
	if _collected or body == null or not body.is_in_group("player"):
		return
	_collected = true
	AudioManager.play_sfx("crane", 0.5)
	GameManager.collect_level_crane()
	PaperVFX.spawn_confetti(get_parent() if get_parent() else get_tree().current_scene, global_position, Color(1.0, 0.88, 0.25, 1.0), 22)
	queue_free()
