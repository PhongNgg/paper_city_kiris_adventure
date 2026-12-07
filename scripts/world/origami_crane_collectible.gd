class_name OrigamiCraneCollectible
extends Area3D

var _t: float = 0.0
var _collected: bool = false
var _spr: Sprite3D = null


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_to_group("guide_pickup")
	body_entered.connect(_on_body_entered)
	_build_visual()


func _build_visual() -> void:
	var crane_path := "res://assets/textures/ui/hud/hud_crane_found.png"
	var tex := SpriteHelper25D.load_cached_tex(crane_path)
	var px_size := 0.92 / maxf(1.0, float(tex.get_width())) if tex != null else 0.0038
	_spr = SpriteHelper25D.create_static_sprite(crane_path, px_size, 0.0)
	_spr.name = "GoldenCraneSprite"
	add_child(_spr)

	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.65
	col.shape = sph
	add_child(col)


func _process(delta: float) -> void:
	var player := GameManager.get_player()
	if player != null and absf(global_position.x - player.global_position.x) > 18.0:
		return
	_t += delta
	if _spr != null:
		_spr.position.y = sin(_t * 3.2) * 0.22
		_spr.rotate_y(2.2 * delta)


func _on_body_entered(body: Node3D) -> void:
	if _collected or body == null or not body.is_in_group("player"):
		return
	_collected = true
	AudioManager.play_sfx("crane", 0.5)
	GameManager.collect_level_crane()
	PaperVFX.spawn_confetti(get_parent() if get_parent() else get_tree().current_scene, global_position, Color(1.0, 0.88, 0.25, 1.0), 22)
	queue_free()
