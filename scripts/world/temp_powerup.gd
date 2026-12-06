class_name TempPowerup
extends Area3D

@export var powerup_kind: String = "paper_plane" # "paper_plane", "gold_magnet", "cardboard_bubble"

var _base_y: float = 0.0
var _t: float = 0.0
var _picked: bool = false


func _ready() -> void:
	add_to_group("guide_pickup")
	_base_y = position.y
	body_entered.connect(_on_body_entered)
	_build_visual()


func _build_visual() -> void:
	var tex_path := "res://assets/textures/items_charms/powerups/powerup_paper_airplane.png"
	var color := Color(0.35, 0.88, 1.0, 1.0)
	var label_txt := "LƯỚT"
	match powerup_kind:
		"gold_magnet":
			tex_path = "res://assets/textures/items_charms/powerups/powerup_golden_magnet.png"
			color = Color(1.0, 0.82, 0.22, 1.0)
			label_txt = "HÚT XU"
		"cardboard_bubble":
			tex_path = "res://assets/textures/items_charms/powerups/powerup_shield_bubble.png"
			color = Color(0.45, 1.0, 0.68, 1.0)
			label_txt = "BONG BÓNG"

	var spr := SpriteHelper25D.create_static_sprite(tex_path, 0.0042, 0.0)
	spr.name = "PowerupSprite"
	add_child(spr)

	var lbl := Label3D.new()
	lbl.text = label_txt
	lbl.font_size = 24
	lbl.pixel_size = 0.0055
	lbl.position = Vector3(0.0, 0.65, 0.1)
	lbl.shaded = false
	lbl.modulate = color
	lbl.outline_size = 6
	add_child(lbl)

	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.62
	col.shape = sph
	add_child(col)


func _process(delta: float) -> void:
	_t += delta
	position.y = _base_y + sin(_t * 3.8) * 0.18
	rotate_y(1.8 * delta)


func _on_body_entered(body: Node3D) -> void:
	if _picked or body == null or not body.is_in_group("player"):
		return
	_picked = true
	AudioManager.play_sfx("powerup", 0.5)
	GameManager.activate_powerup(powerup_kind)
	PaperVFX.spawn_confetti(get_parent() if get_parent() else get_tree().current_scene, global_position, Color(0.45, 0.92, 1.0, 1.0), 18)
	queue_free()
