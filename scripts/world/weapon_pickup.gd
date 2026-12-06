extends Area3D

@export var is_shield_armor: bool = false
@export var weapon_data: WeaponData

@onready var sprite: Sprite3D = get_node_or_null("Sprite3D")
var _bob_time: float = 0.0
var _base_y: float = 0.0

func _ready() -> void:
	add_to_group("guide_pickup")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	if sprite:
		_base_y = sprite.position.y
	_refresh_visual()

func _process(delta: float) -> void:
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
		PaperVFX.spawn_confetti(get_tree().current_scene, global_position + Vector3(0, 0.4, 0), weapon_data.accent_color, 16)
		queue_free()

func _on_body_exited(_body: Node3D) -> void:
	pass

func collect_by(player: Node3D) -> void:
	if weapon_data == null:
		return
	var dropped := GameManager.pickup_weapon(weapon_data)
	if dropped != null:
		weapon_data = dropped
		_refresh_visual()
	else:
		player.unregister_nearby_pickup(self)
		queue_free()

func get_prompt_label() -> String:
	if weapon_data == null:
		return "Nhặt"
	if GameManager.weapons.size() >= GameManager.MAX_WEAPONS:
		return "Đổi: " + weapon_data.weapon_name
	return "Nhặt: " + weapon_data.weapon_name
