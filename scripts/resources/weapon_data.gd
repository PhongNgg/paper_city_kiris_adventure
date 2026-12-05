class_name WeaponData
extends Resource

enum WeaponKind {
	MELEE_SWORD,
	MELEE_STAFF,
	RANGED_SHURIKEN,
	RANGED_BOW,
	THROW_BOMB
}

@export var weapon_id: String = "sword"
@export var weapon_name: String = "Kiếm Giấy"
@export var kind: WeaponKind = WeaponKind.MELEE_SWORD
@export var cooldown: float = 0.28
@export var range_or_speed: float = 1.6
@export var max_range: float = 1.5
@export var knockback_speed: float = 3.5
@export var aoe_radius: float = 0.0
@export var max_ammo: int = 0
@export var current_ammo: int = 0
@export var ammo_regen_time: float = 0.0
@export var damage_per_level: Array[int] = [2, 3, 4, 5, 6]
@export var ammo_per_level: Array[int] = [0, 0, 0, 0, 0]
@export var upgrade_costs: Array[int] = [250, 450, 700, 1000]
@export var accent_color: Color = Color(0.22, 0.74, 0.97, 1.0)
@export var hand_offset: Vector2 = Vector2.ZERO
@export var hand_rotation_deg: float = 0.0
@export var hand_scale: float = 0.65

func get_damage(lvl: int) -> int:
	var idx := clampi(lvl - 1, 0, damage_per_level.size() - 1)
	return damage_per_level[idx]

func get_max_ammo(lvl: int) -> int:
	if max_ammo <= 0:
		return 0
	var idx := clampi(lvl - 1, 0, ammo_per_level.size() - 1)
	return ammo_per_level[idx]

func get_upgrade_cost(current_lvl: int) -> int:
	if current_lvl >= 5 or current_lvl - 1 >= upgrade_costs.size():
		return -1
	return upgrade_costs[current_lvl - 1]

static func get_tier_suffix(lvl: int) -> String:
	return "lv%d" % clampi(lvl, 1, 5)

static func get_upgrade_texture_path(item_id: String, lvl: int) -> String:
	var clamped := clampi(lvl, 1, 5)
	return "res://assets/textures/upgrades/%s/%s_lv%d.png" % [item_id, item_id, clamped]

static func load_equipment_texture(item_id: String, lvl: int) -> Texture2D:
	var upgrade_path := get_upgrade_texture_path(item_id, lvl)
	if ResourceLoader.exists(upgrade_path):
		return load(upgrade_path) as Texture2D
	var fallback_tier := "lv5" if lvl >= 5 else ("lv3" if lvl >= 3 else "lv1")
	var fallback_path := "res://assets/textures/equipment/%s_%s.png" % [item_id, fallback_tier]
	if ResourceLoader.exists(fallback_path):
		return load(fallback_path) as Texture2D
	return null

func get_equipment_texture(lvl: int) -> Texture2D:
	return load_equipment_texture(weapon_id, lvl)

func get_projectile_texture(lvl: int) -> Texture2D:
	var clamped := clampi(lvl, 1, 5)
	var proj_key := weapon_id
	match kind:
		WeaponKind.RANGED_BOW:
			proj_key = "arrow"
		WeaponKind.MELEE_SWORD:
			proj_key = "sword_wave"
		WeaponKind.RANGED_SHURIKEN:
			proj_key = "shuriken"
		WeaponKind.THROW_BOMB:
			proj_key = "bomb"
	var proj_path := "res://assets/textures/projectiles/%s/%s_lv%d.png" % [proj_key, proj_key, clamped]
	if ResourceLoader.exists(proj_path):
		return load(proj_path) as Texture2D
	return get_equipment_texture(clamped)
