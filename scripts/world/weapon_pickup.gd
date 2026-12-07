extends Area3D

@export var is_shield_armor: bool = false
@export var weapon_data: WeaponData

@onready var sprite: Sprite3D = get_node_or_null("Sprite3D")
var _bob_time: float = 0.0
var _base_y: float = 0.0

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_to_group("guide_pickup")
	body_entered.connect(_on_body_entered)
	if sprite:
		_base_y = sprite.position.y
	_refresh_visual()

func _process(delta: float) -> void:
	var player := GameManager.get_player()
	if player != null and absf(global_position.x - player.global_position.x) > 18.0:
		return
	if sprite:
		_bob_time += delta
		sprite.position.y = _base_y + sin(_bob_time * 3.8) * 0.1

func _refresh_visual() -> void:
	if sprite == null:
		return
	var tex: Texture2D = null
	if is_shield_armor:
		tex = WeaponData.load_equipment_texture("shield", GameManager.shield_level)
	elif weapon_data != null:
		tex = weapon_data.get_equipment_texture(GameManager.get_weapon_level(weapon_data.weapon_id))
	if tex:
		sprite.texture = tex
		sprite.modulate = Color.WHITE
		sprite.pixel_size = 0.0034
		sprite.shaded = true
		sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD

func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	if is_shield_armor:
		GameManager.shield_charges += 1
		queue_free()
	elif weapon_data != null:
		# Tự động nhận miễn phí Kiếm Giấy ở đầu Màn 1 và mở khóa vĩnh viễn
		GameManager.unlock_free_weapon(weapon_data)
		PaperVFX.spawn_confetti(get_parent() if get_parent() else get_tree().current_scene, global_position + Vector3(0, 0.4, 0), weapon_data.accent_color, 16)
		queue_free()
