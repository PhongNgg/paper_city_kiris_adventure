extends Node

signal coins_changed(total: int)
signal player_hp_changed(current_hp: int, max_hp: int)
signal hearts_changed(hearts: int, max_hearts: int)
signal shield_changed(charges: int, max_charges: int, shield_level: int)
signal weapons_changed(weapons: Array, active_index: int)
signal upgrades_changed()
signal jade_shards_changed(total: int)
signal boss_hp_changed(current_hp: int, max_hp: int, boss_name: String)
signal story_message_requested(speaker: String, text: String, portrait_path: String)
signal level_victory(reward_coins: int, dropped_jade: bool, next_level_path: String)
signal cranes_changed(level_cranes_found: int, total_cranes: int)
signal charms_changed()
signal powerup_changed(active_label: String)
signal boss_rush_updated(stage_index: int, total_stages: int, elapsed_sec: float)

const SAVE_PATH: String = "user://save_data.json"
const MAX_WEAPONS: int = 2
const MAX_CHARMS: int = 1
const MAX_LEVELS: int = 50
const MAX_HEARTS: int = 3
const MAX_UPGRADE_LEVEL: int = 5
const MAX_PET_LEVEL: int = 3
# Đổi thành false sau khi test xong để khóa lại tiến trình màn chơi và trang bị
const DEBUG_UNLOCK_ALL_LEVELS: bool = true
const DEBUG_UNLOCK_ALL_GEAR: bool = true
const SHIELD_UPGRADE_COSTS: Array[int] = [0, 250, 600, 1100, 1700]
const PET_UPGRADE_COSTS: Array[int] = [0, 450, 950]
const WEAPON_UNLOCK_COSTS: Dictionary = {
	"sword": 0,
	"staff": 300,
	"shuriken": 500,
	"bow": 850,
	"bomb": 1200
}
const ALL_WEAPON_PATHS: Array[String] = [
	"res://resources/weapons/sword.tres",
	"res://resources/weapons/staff.tres",
	"res://resources/weapons/shuriken.tres",
	"res://resources/weapons/bow.tres",
	"res://resources/weapons/bomb.tres"
]

const CHARM_CATALOG: Array[Dictionary] = [
	{"id": "iron_shield", "name": "Phù Hiệu Khiên", "cost": 700, "desc": "Giảm 25% thời gian hồi giáp & tự hồi Khiên"}
]

const CHAPTER_NAMES: Array[String] = [
	"Chương 1 · Công viên Ngoại ô",
	"Chương 2 · Phố cổ Bìa cứng",
	"Chương 3 · Cống ngầm & Đầm lầy",
	"Chương 4 · Cầu vượt Đêm Neon",
	"Chương 5 · Tháp Trung tâm"
]

var coins: int = 0:
	set(value):
		coins = max(0, value)
		coins_changed.emit(coins)

var current_level: int = 1
var unlocked_level: int = 1
var has_seen_intro: bool = false
var jade_shards: int = 0:
	set(value):
		jade_shards = clampi(value, 0, 5)
		jade_shards_changed.emit(jade_shards)

var shield_level: int = 1
var shield_charges: int = 1:
	set(value):
		shield_charges = clampi(value, 0, get_max_shield_charges())
		shield_changed.emit(shield_charges, get_max_shield_charges(), shield_level)

var player_hp: int = 100:
	set(value):
		player_hp = clampi(value, 0, get_max_player_hp())
		player_hp_changed.emit(player_hp, get_max_player_hp())

var player_hearts: int = MAX_HEARTS:
	set(value):
		player_hearts = clampi(value, 0, MAX_HEARTS)
		hearts_changed.emit(player_hearts, MAX_HEARTS)

var weapon_levels: Dictionary = {
	"sword": 1,
	"staff": 1,
	"shuriken": 1,
	"bow": 1,
	"bomb": 1
}

var unlocked_weapons: Array[String] = []
var equipped_weapons: Array[String] = []

# --- Mở rộng v1.1: Phù Hiệu Giấy, Pet Hạc Giấy, 3 Hạc Ẩn/Màn, Vật phẩm tạm thời & Boss Rush ---
var unlocked_charms: Array[String] = []
var equipped_charms: Array[String] = []
var pet_crane_level: int = 1 # Hạc Giấy đồng hành dẫn đường & dẫn chuyện mặc định từ đầu game
var level_cranes_best: Dictionary = {} # key: str(level_num) -> int(0..3)
var current_level_cranes: int = 0
var revive_charm_used_this_level: bool = false

# Vật phẩm tạm thời đang kích hoạt trong màn
var powerup_plane_timer: float = 0.0
var powerup_magnet_timer: float = 0.0
var powerup_bubble_active: bool = false

# Chế độ Đấu Trường 5 Boss (Boss Rush)
var boss_rush_mode: bool = false
var boss_rush_stage: int = 0 # 0..4 tương ứng 5 Boss Khủng
var boss_rush_elapsed: float = 0.0
var best_boss_rush_time: float = 0.0

var weapons: Array[WeaponData] = []
var active_weapon_index: int = 0
var checkpoint_position: Vector3 = Vector3.ZERO
var _loading_path: String = ""
var _is_loading: bool = false
var _ammo_regen_timers: Dictionary = {}


func _ready() -> void:
	load_progress()
	if DEBUG_UNLOCK_ALL_LEVELS:
		unlocked_level = MAX_LEVELS
	if DEBUG_UNLOCK_ALL_GEAR:
		_apply_debug_unlock_all_gear()
	shield_charges = get_max_shield_charges()
	player_hp = get_max_player_hp()
	player_hearts = MAX_HEARTS


func _apply_debug_unlock_all_gear() -> void:
	shield_level = MAX_UPGRADE_LEVEL
	unlocked_weapons = ["sword", "staff", "shuriken", "bow", "bomb"]
	for wid in unlocked_weapons:
		weapon_levels[wid] = MAX_UPGRADE_LEVEL
	if equipped_weapons.is_empty():
		equipped_weapons = ["sword", "staff"]
	for c in CHARM_CATALOG:
		var cid: String = str(c["id"])
		if not (cid in unlocked_charms):
			unlocked_charms.append(cid)
	if equipped_charms.is_empty():
		equipped_charms = ["iron_shield"]
	pet_crane_level = 1
	coins = maxi(coins, 9999)


func get_max_player_hp() -> int:
	return 100 + (shield_level - 1) * 25


func reset_player_vitals() -> void:
	shield_charges = get_max_shield_charges()
	player_hp = get_max_player_hp()


func reset_level_run_state() -> void:
	current_level_cranes = 0
	revive_charm_used_this_level = false
	powerup_plane_timer = 0.0
	powerup_magnet_timer = 0.0
	powerup_bubble_active = false
	cranes_changed.emit(current_level_cranes, get_total_cranes_collected())
	_emit_powerup_status()


func get_current_chapter() -> int:
	if boss_rush_mode:
		return clampi(boss_rush_stage + 1, 1, 5)
	return clampi(((current_level - 1) / 10) + 1, 1, 5)


func is_chase_level(level_num: int = -1) -> bool:
	if boss_rush_mode:
		return false
	var lvl := current_level if level_num <= 0 else level_num
	return (lvl % 10 == 5)


func start_level(level_num: int, skip_intro: bool = false) -> void:
	AudioManager.play_stage_bgm()
	boss_rush_mode = false
	boss_rush_stage = 0
	boss_rush_elapsed = 0.0
	current_level = clampi(level_num, 1, MAX_LEVELS)
	if current_level >= 11 and pet_crane_level <= 0:
		pet_crane_level = 1
	player_hearts = MAX_HEARTS
	reset_player_vitals()
	reset_level_run_state()
	if current_level == 1 and not has_seen_intro and not skip_intro:
		load_level_async("res://scenes/ui/story_intro.tscn")
		return
	load_level_async("res://scenes/levels/level_01_park.tscn")


func start_boss_rush() -> void:
	AudioManager.play_boss_bgm()
	boss_rush_mode = true
	boss_rush_stage = 0
	boss_rush_elapsed = 0.0
	current_level = 10
	player_hearts = MAX_HEARTS
	reset_player_vitals()
	reset_level_run_state()
	load_level_async("res://scenes/levels/level_01_park.tscn")


func unlock_all_levels_for_test() -> void:
	unlocked_level = MAX_LEVELS
	_apply_debug_unlock_all_gear()
	reset_player_vitals()
	upgrades_changed.emit()
	charms_changed.emit()
	save_progress()


# --- Hệ thống Phù Hiệu Giấy (Origami Charms) ---
func is_charm_unlocked(charm_id: String) -> bool:
	return charm_id in unlocked_charms


func is_charm_equipped(charm_id: String) -> bool:
	return charm_id in equipped_charms


func get_charm_info(charm_id: String) -> Dictionary:
	for c in CHARM_CATALOG:
		if str(c["id"]) == charm_id:
			return c
	return {}


func buy_charm(charm_id: String) -> bool:
	if is_charm_unlocked(charm_id):
		return false
	var info := get_charm_info(charm_id)
	if info.is_empty():
		return false
	var cost: int = int(info.get("cost", 500))
	if coins < cost:
		return false
	coins -= cost
	unlocked_charms.append(charm_id)
	if equipped_charms.size() < MAX_CHARMS:
		equipped_charms.append(charm_id)
	charms_changed.emit()
	upgrades_changed.emit()
	save_progress()
	return true


func toggle_equip_charm(charm_id: String) -> void:
	if not is_charm_unlocked(charm_id):
		return
	if is_charm_equipped(charm_id):
		equipped_charms.erase(charm_id)
	else:
		if equipped_charms.size() < MAX_CHARMS:
			equipped_charms.append(charm_id)
		else:
			equipped_charms = [charm_id]
	charms_changed.emit()
	upgrades_changed.emit()
	save_progress()


# --- Hệ thống Thú Cưng Hạc Giấy ---
func get_pet_upgrade_cost() -> int:
	if pet_crane_level >= MAX_PET_LEVEL:
		return -1
	if pet_crane_level <= 0:
		return 350
	return PET_UPGRADE_COSTS[pet_crane_level]


func upgrade_pet_crane() -> bool:
	var cost := get_pet_upgrade_cost()
	if cost < 0 or coins < cost:
		return false
	coins -= cost
	pet_crane_level = clampi(pet_crane_level + 1, 1, MAX_PET_LEVEL)
	upgrades_changed.emit()
	save_progress()
	return true


# --- Hệ thống 3 Hạc Giấy ẩn mỗi màn (đủ 3 Hạc hồi đầy máu ngay tức thì) ---
func collect_level_crane() -> void:
	current_level_cranes = clampi(current_level_cranes + 1, 0, 3)
	add_coin(25)
	var key := str(current_level)
	var prev_best := int(level_cranes_best.get(key, 0))
	if current_level_cranes > prev_best:
		level_cranes_best[key] = current_level_cranes
		save_progress()
	cranes_changed.emit(current_level_cranes, get_total_cranes_collected())
	if current_level_cranes >= 3:
		var max_hp := get_max_player_hp()
		var healed := maxi(0, max_hp - player_hp)
		player_hp = max_hp
		AudioManager.play_sfx("heal", 1.5, 0.02)
		var tree := get_tree()
		if tree != null:
			var pl := tree.get_first_node_in_group("player") as Node3D
			if pl != null and pl.get_parent() != null:
				PaperVFX.spawn_confetti(pl.get_parent(), pl.global_position + Vector3(0.0, 1.0, 0.0), Color(0.32, 1.0, 0.56, 1.0), 28)
				var heal_txt := "+%d HP · ĐẦY MÁU!" % healed if healed > 0 else "ĐẦY MÁU!"
				PaperVFX.spawn_heal_text(pl.get_parent(), pl.global_position + Vector3(0.0, 1.9, 0.0), heal_txt)
		story_message_requested.emit(
			"Hạc Giấy Dẫn Đường",
			"Tuyệt vời! Đủ 3 Hạc Giấy Vàng — Kiri được hồi đầy máu ngay tức thì!",
			"res://assets/textures/companions/origami_crane/fly_0.png"
		)


func get_level_cranes_best(level_num: int) -> int:
	return int(level_cranes_best.get(str(level_num), 0))


func get_total_cranes_collected() -> int:
	var total := 0
	for k in level_cranes_best.keys():
		total += clampi(int(level_cranes_best[k]), 0, 3)
	return total


# --- Hệ thống Vật phẩm tạm thời trong màn ---
func activate_powerup(kind: String) -> void:
	match kind:
		"paper_plane":
			powerup_plane_timer = 12.0
		"gold_magnet":
			powerup_magnet_timer = 15.0
		"cardboard_bubble":
			powerup_bubble_active = true
	_emit_powerup_status()


func consume_bubble_shield() -> bool:
	if not powerup_bubble_active:
		return false
	powerup_bubble_active = false
	_emit_powerup_status()
	return true


func get_coin_magnet_radius() -> float:
	if powerup_magnet_timer > 0.0:
		return 12.0
	var r := 0.0
	if jade_shards >= 2:
		r = maxf(r, 3.2)
	return r


func _emit_powerup_status() -> void:
	var parts: Array[String] = []
	if powerup_plane_timer > 0.0:
		parts.append("Lướt %.0fs" % ceilf(powerup_plane_timer))
	if powerup_magnet_timer > 0.0:
		parts.append("Nam Châm %.0fs" % ceilf(powerup_magnet_timer))
	if powerup_bubble_active:
		parts.append("Bong Bóng Bìa")
	powerup_changed.emit(" · ".join(parts))


# --- Cộng hưởng 2 vũ khí (Phi Tiêu đánh dấu -> Cận chiến +35% DMG) ---
func mark_enemy_synergy(enemy: Node) -> void:
	if enemy == null:
		return
	enemy.set_meta("synergy_mark_until", Time.get_ticks_msec() + 2500)


func consume_synergy_multiplier(enemy: Node) -> float:
	if enemy == null or not enemy.has_meta("synergy_mark_until"):
		return 1.0
	var until_ms: int = int(enemy.get_meta("synergy_mark_until", 0))
	if Time.get_ticks_msec() <= until_ms:
		enemy.set_meta("synergy_mark_until", 0)
		return 1.35
	return 1.0


func get_max_shield_charges() -> int:
	return shield_level


func get_shield_upgrade_cost() -> int:
	if shield_level >= MAX_UPGRADE_LEVEL:
		return -1
	return SHIELD_UPGRADE_COSTS[shield_level]


func upgrade_shield() -> bool:
	var cost := get_shield_upgrade_cost()
	if cost < 0 or coins < cost:
		return false
	coins -= cost
	shield_level += 1
	shield_charges = get_max_shield_charges()
	player_hp = get_max_player_hp()
	upgrades_changed.emit()
	save_progress()
	return true


func get_weapon_level(weapon_id: String) -> int:
	return int(weapon_levels.get(weapon_id, 1))


func get_weapon_unlock_cost(weapon_id: String) -> int:
	return int(WEAPON_UNLOCK_COSTS.get(weapon_id, 300))


func is_weapon_unlocked(weapon_id: String) -> bool:
	return weapon_id in unlocked_weapons


func is_weapon_equipped(weapon_id: String) -> bool:
	return weapon_id in equipped_weapons


func load_all_weapons() -> Array[WeaponData]:
	var result: Array[WeaponData] = []
	for p in ALL_WEAPON_PATHS:
		var w := load(p) as WeaponData
		if w:
			result.append(w)
	return result


func buy_weapon(weapon_res: WeaponData, unlock_cost: int = -1) -> bool:
	if weapon_res == null:
		return false
	var wid := weapon_res.weapon_id
	if is_weapon_unlocked(wid):
		return false
	var cost := unlock_cost if unlock_cost >= 0 else get_weapon_unlock_cost(wid)
	if coins < cost:
		return false
	coins -= cost
	unlocked_weapons.append(wid)
	if equipped_weapons.size() < MAX_WEAPONS and not is_weapon_equipped(wid):
		equipped_weapons.append(wid)
	upgrades_changed.emit()
	save_progress()
	return true


func unlock_free_weapon(weapon_res: WeaponData) -> void:
	if weapon_res == null:
		return
	var wid := weapon_res.weapon_id
	if not is_weapon_unlocked(wid):
		unlocked_weapons.append(wid)
	if not is_weapon_equipped(wid):
		if equipped_weapons.size() < MAX_WEAPONS:
			equipped_weapons.append(wid)
		else:
			equipped_weapons[0] = wid
	load_equipped_weapons_for_level(load_all_weapons())
	upgrades_changed.emit()
	save_progress()


func toggle_equip_weapon(weapon_id: String) -> void:
	if not is_weapon_unlocked(weapon_id):
		return
	if is_weapon_equipped(weapon_id):
		if equipped_weapons.size() <= 1:
			return
		equipped_weapons.erase(weapon_id)
	else:
		if equipped_weapons.size() < MAX_WEAPONS:
			equipped_weapons.append(weapon_id)
		else:
			equipped_weapons[0] = equipped_weapons[1]
			equipped_weapons[1] = weapon_id
	load_equipped_weapons_for_level(load_all_weapons())
	upgrades_changed.emit()
	save_progress()


func load_equipped_weapons_for_level(catalog: Array[WeaponData]) -> void:
	weapons.clear()
	var by_id: Dictionary = {}
	for w in catalog:
		if w != null:
			by_id[w.weapon_id] = w
	for wid in equipped_weapons:
		if not by_id.has(wid):
			continue
		var copy := (by_id[wid] as WeaponData).duplicate() as WeaponData
		var lvl := get_weapon_level(wid)
		if copy.max_ammo > 0:
			copy.current_ammo = copy.get_max_ammo(lvl)
		weapons.append(copy)
		if weapons.size() >= MAX_WEAPONS:
			break
	active_weapon_index = 0
	weapons_changed.emit(weapons, active_weapon_index)


func upgrade_weapon(weapon_res: WeaponData) -> bool:
	if weapon_res == null:
		return false
	var cur_lvl := get_weapon_level(weapon_res.weapon_id)
	var cost := weapon_res.get_upgrade_cost(cur_lvl)
	if cost < 0 or coins < cost:
		return false
	coins -= cost
	weapon_levels[weapon_res.weapon_id] = cur_lvl + 1
	for w in weapons:
		if w.weapon_id == weapon_res.weapon_id and w.max_ammo > 0:
			w.current_ammo = w.get_max_ammo(cur_lvl + 1)
	weapons_changed.emit(weapons, active_weapon_index)
	upgrades_changed.emit()
	save_progress()
	return true


func get_stomp_damage() -> int:
	return 18 + jade_shards * 4


func get_active_weapon() -> WeaponData:
	if weapons.is_empty():
		return null
	active_weapon_index = clampi(active_weapon_index, 0, weapons.size() - 1)
	return weapons[active_weapon_index]


func add_coin(amount: int = 1) -> void:
	coins += amount


func pickup_weapon(new_weapon: WeaponData) -> WeaponData:
	if new_weapon == null:
		return null
	var copy := new_weapon.duplicate() as WeaponData
	var lvl := get_weapon_level(copy.weapon_id)
	if copy.max_ammo > 0:
		copy.current_ammo = copy.get_max_ammo(lvl)

	if weapons.size() < MAX_WEAPONS:
		weapons.append(copy)
		active_weapon_index = weapons.size() - 1
		weapons_changed.emit(weapons, active_weapon_index)
		return null
	else:
		var dropped: WeaponData = weapons[active_weapon_index]
		weapons[active_weapon_index] = copy
		weapons_changed.emit(weapons, active_weapon_index)
		return dropped


func select_weapon_slot(slot_index: int) -> void:
	if slot_index >= 0 and slot_index < weapons.size():
		active_weapon_index = slot_index
		weapons_changed.emit(weapons, active_weapon_index)


func swap_weapon() -> void:
	if weapons.size() <= 1:
		return
	active_weapon_index = (active_weapon_index + 1) % weapons.size()
	weapons_changed.emit(weapons, active_weapon_index)


func consume_active_ammo(amount: int = 1) -> bool:
	var w: WeaponData = get_active_weapon()
	if w == null:
		return false
	if w.max_ammo <= 0:
		return true
	if w.current_ammo < amount:
		return false
	w.current_ammo -= amount
	weapons_changed.emit(weapons, active_weapon_index)
	return true


func on_boss_defeated(reward_coins: int, is_major_boss: bool, next_level_path: String) -> void:
	if boss_rush_mode:
		boss_rush_stage += 1
		if boss_rush_stage < 5:
			# Hồi 50% máu giữa các Boss trong Boss Rush và gọi Boss tiếp theo
			player_hp = mini(get_max_player_hp(), player_hp + int(get_max_player_hp() * 0.5))
			shield_charges = mini(get_max_shield_charges(), shield_charges + 1)
			add_coin(100)
			boss_rush_updated.emit(boss_rush_stage, 5, boss_rush_elapsed)
			return
		# Thắng toàn bộ 5 Boss Rush!
		boss_rush_mode = false
		if best_boss_rush_time <= 0.0 or boss_rush_elapsed < best_boss_rush_time:
			best_boss_rush_time = boss_rush_elapsed
		add_coin(500)
		save_progress()
		level_victory.emit(500, false, next_level_path)
		return

	add_coin(reward_coins)
	var dropped_jade := false
	if is_major_boss and jade_shards < 5:
		var chapter := get_current_chapter()
		if jade_shards < chapter:
			jade_shards = chapter
			dropped_jade = true
	if current_level >= unlocked_level and unlocked_level < MAX_LEVELS:
		unlocked_level = current_level + 1
	if unlocked_level >= 11 and pet_crane_level <= 0:
		pet_crane_level = 1
	save_progress()
	level_victory.emit(reward_coins, dropped_jade, next_level_path)


func save_progress() -> void:
	var data := {
		"coins": coins,
		"unlocked_level": unlocked_level,
		"has_seen_intro": has_seen_intro,
		"jade_shards": jade_shards,
		"shield_level": shield_level,
		"weapon_levels": weapon_levels,
		"unlocked_weapons": unlocked_weapons,
		"equipped_weapons": equipped_weapons,
		"unlocked_charms": unlocked_charms,
		"equipped_charms": equipped_charms,
		"pet_crane_level": pet_crane_level,
		"level_cranes_best": level_cranes_best,
		"best_boss_rush_time": best_boss_rush_time
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))


func load_progress() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	coins = int(parsed.get("coins", 0))
	unlocked_level = MAX_LEVELS if DEBUG_UNLOCK_ALL_LEVELS else clampi(int(parsed.get("unlocked_level", 1)), 1, MAX_LEVELS)
	has_seen_intro = bool(parsed.get("has_seen_intro", false))
	jade_shards = clampi(int(parsed.get("jade_shards", 0)), 0, 5)
	shield_level = clampi(int(parsed.get("shield_level", 1)), 1, MAX_UPGRADE_LEVEL)
	pet_crane_level = maxi(1, clampi(int(parsed.get("pet_crane_level", 1)), 1, MAX_PET_LEVEL))
	best_boss_rush_time = maxf(0.0, float(parsed.get("best_boss_rush_time", 0.0)))

	var saved_wpn = parsed.get("weapon_levels", {})
	if typeof(saved_wpn) == TYPE_DICTIONARY:
		for k in saved_wpn.keys():
			weapon_levels[k] = clampi(int(saved_wpn[k]), 1, MAX_UPGRADE_LEVEL)

	unlocked_weapons.clear()
	var saved_unlocked = parsed.get("unlocked_weapons", [])
	if typeof(saved_unlocked) == TYPE_ARRAY:
		for id_val in saved_unlocked:
			var s := str(id_val)
			if not s.is_empty() and not (s in unlocked_weapons):
				unlocked_weapons.append(s)

	equipped_weapons.clear()
	var saved_equipped = parsed.get("equipped_weapons", [])
	if typeof(saved_equipped) == TYPE_ARRAY:
		for id_val in saved_equipped:
			var s := str(id_val)
			if s in unlocked_weapons and not (s in equipped_weapons) and equipped_weapons.size() < MAX_WEAPONS:
				equipped_weapons.append(s)
	if equipped_weapons.is_empty() and not unlocked_weapons.is_empty():
		equipped_weapons.append(unlocked_weapons[0])

	unlocked_charms.clear()
	var saved_charms = parsed.get("unlocked_charms", [])
	if typeof(saved_charms) == TYPE_ARRAY:
		for cid in saved_charms:
			var s := str(cid)
			if not get_charm_info(s).is_empty() and not (s in unlocked_charms):
				unlocked_charms.append(s)

	equipped_charms.clear()
	var saved_eq_charms = parsed.get("equipped_charms", [])
	if typeof(saved_eq_charms) == TYPE_ARRAY:
		for cid in saved_eq_charms:
			var s := str(cid)
			if s in unlocked_charms and not (s in equipped_charms) and equipped_charms.size() < MAX_CHARMS:
				equipped_charms.append(s)

	level_cranes_best.clear()
	var saved_cranes = parsed.get("level_cranes_best", {})
	if typeof(saved_cranes) == TYPE_DICTIONARY:
		for k in saved_cranes.keys():
			level_cranes_best[str(k)] = clampi(int(saved_cranes[k]), 0, 3)


func load_level_async(scene_path: String) -> void:
	if _is_loading or scene_path.is_empty():
		return
	checkpoint_position = Vector3.ZERO
	_loading_path = scene_path
	_is_loading = true
	ResourceLoader.load_threaded_request(_loading_path)


func _process(delta: float) -> void:
	# Đếm thời gian Power-ups tạm thời
	var p_changed := false
	if powerup_plane_timer > 0.0:
		var prev_i := int(ceilf(powerup_plane_timer))
		powerup_plane_timer = maxf(0.0, powerup_plane_timer - delta)
		if int(ceilf(powerup_plane_timer)) != prev_i:
			p_changed = true
	if powerup_magnet_timer > 0.0:
		var prev_m := int(ceilf(powerup_magnet_timer))
		powerup_magnet_timer = maxf(0.0, powerup_magnet_timer - delta)
		if int(ceilf(powerup_magnet_timer)) != prev_m:
			p_changed = true
	if p_changed:
		_emit_powerup_status()

	if boss_rush_mode:
		boss_rush_elapsed += delta

	# Tự động hồi đạn theo thời gian cho các vũ khí tầm xa đang trang bị (Phi Tiêu, Cung, Bom)
	var ammo_changed := false
	for w in weapons:
		if w == null or w.max_ammo <= 0 or w.ammo_regen_time <= 0.0:
			continue
		var cap := w.get_max_ammo(get_weapon_level(w.weapon_id))
		if w.current_ammo < cap:
			var t: float = float(_ammo_regen_timers.get(w.weapon_id, 0.0)) + delta
			if t >= w.ammo_regen_time:
				t -= w.ammo_regen_time
				w.current_ammo = mini(cap, w.current_ammo + 1)
				ammo_changed = true
			_ammo_regen_timers[w.weapon_id] = t
		else:
			_ammo_regen_timers[w.weapon_id] = 0.0
	if ammo_changed:
		weapons_changed.emit(weapons, active_weapon_index)

	if not _is_loading:
		return
	var status := ResourceLoader.load_threaded_get_status(_loading_path)
	if status == ResourceLoader.THREAD_LOAD_LOADED:
		var packed := ResourceLoader.load_threaded_get(_loading_path) as PackedScene
		_is_loading = false
		if packed:
			get_tree().change_scene_to_packed(packed)
