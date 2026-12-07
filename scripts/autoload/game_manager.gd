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
signal player_defeated()

const LEVEL_SCENE_PATH: String = "res://scenes/levels/level_01_park.tscn"
const SAVE_PATH: String = "user://save_data.json"
const MAX_WEAPONS: int = 2
const MAX_CHARMS: int = 2
const MAX_LEVELS: int = 50
const MAX_HEARTS: int = 3
const MAX_UPGRADE_LEVEL: int = 5
const MAX_PET_LEVEL: int = 3
const SHIELD_UPGRADE_COSTS: Array[int] = [0, 550, 1300, 2400, 4000]
const PET_UPGRADE_COSTS: Array[int] = [0, 1200, 2600]
const UPGRADE_REQUIRED_CLEAR_LEVEL: Array[int] = [0, 0, 20, 30, 40]
const WEAPON_UNLOCK_COSTS: Dictionary = {
	"sword": 0,
	"staff": 600,
	"shuriken": 1200,
	"bow": 2200,
	"bomb": 3500
}
const ALL_WEAPON_PATHS: Array[String] = [
	"res://resources/weapons/sword.tres",
	"res://resources/weapons/staff.tres",
	"res://resources/weapons/shuriken.tres",
	"res://resources/weapons/bow.tres",
	"res://resources/weapons/bomb.tres"
]

const CHARM_CATALOG: Array[Dictionary] = [
	{
		"id": "wind_foot",
		"name": "Bước Chân Gió",
		"name_en": "Wind Stride",
		"cost": 800,
		"icon": "res://assets/textures/items_charms/charms/charm_wind_foot.png",
		"desc": "+12% tốc độ chạy trên mọi địa hình",
		"desc_en": "+12% run speed on all terrain"
	},
	{
		"id": "spring_pogo",
		"name": "Bật Nảy Dẻo",
		"name_en": "Spring Bounce",
		"cost": 1000,
		"icon": "res://assets/textures/items_charms/charms/charm_spring_pogo.png",
		"desc": "+20% lực bật Pogo & sát thương dậm đầu",
		"desc_en": "+20% pogo bounce & stomp damage"
	},
	{
		"id": "coin_magnet",
		"name": "Hút Xu Nhẹ",
		"name_en": "Coin Magnet",
		"cost": 1300,
		"icon": "res://assets/textures/items_charms/charms/charm_coin_magnet.png",
		"desc": "Tự hút Xu bán kính 3.6m khi Kiri di chuyển",
		"desc_en": "Auto-pull coins within 3.6m while moving"
	},
	{
		"id": "iron_shield",
		"name": "Khiên Cứng",
		"name_en": "Iron Shield",
		"cost": 1600,
		"icon": "res://assets/textures/items_charms/charms/charm_iron_shield.png",
		"desc": "Tự hồi Khiên & giảm 25% thời gian hồi giáp",
		"desc_en": "Auto-regen shield & -25% regen cooldown"
	},
	{
		"id": "hawk_eye",
		"name": "Mắt Diều Hâu",
		"name_en": "Hawk Eye",
		"cost": 2000,
		"icon": "res://assets/textures/items_charms/charms/charm_hawk_eye.png",
		"desc": "+15% sát thương Phi Tiêu, Cung Tên & Bom Giấy",
		"desc_en": "+15% Shuriken, Bow & Paper Bomb damage"
	},
	{
		"id": "paper_revival",
		"name": "Hồi Sinh Giấy",
		"name_en": "Paper Revival",
		"cost": 3200,
		"icon": "res://assets/textures/items_charms/charms/charm_paper_revival.png",
		"desc": "Tự cứu 1 lần/màn khi HP về 0 (hồi 65% HP, không mất Tim)",
		"desc_en": "Revive once per stage at 65% HP without losing a Heart"
	}
]

const CHALLENGE_CATALOG: Array[Dictionary] = [
	{"id": "first_forge", "title": "Người Học Việc Lò Rèn", "title_en": "Forge Apprentice", "desc": "Mua hoặc nâng cấp trang bị lần đầu tại Lò Rèn", "desc_en": "Buy or upgrade gear once at the Forge", "reward": 120, "target": 1, "stat": "forge"},
	{"id": "ch1_clear", "title": "Hộ Vệ Công Viên", "title_en": "Park Guardian", "desc": "Hoàn thành Chương 1", "desc_en": "Complete Chapter 1", "reward": 250, "target": 10, "stat": "level"},
	{"id": "cranes_10", "title": "Người Gấp Hạc Tỉ Mỉ", "title_en": "Crane Folder", "desc": "Thu thập đủ 10 Hạc Giấy Vàng", "desc_en": "Collect 10 Golden Paper Cranes", "reward": 200, "target": 10, "stat": "cranes"},
	{"id": "no_death_3", "title": "Bước Chân Không Vết Xước", "title_en": "Untouched Stride", "desc": "Hoàn thành 3 chặng mà không mất Tim nào", "desc_en": "Clear 3 stages without losing a Heart", "reward": 300, "target": 3, "stat": "no_death"},
	{"id": "ch2_clear", "title": "Người Gác Phố Cổ", "title_en": "Old Town Watcher", "desc": "Hoàn thành Chương 2", "desc_en": "Complete Chapter 2", "reward": 350, "target": 20, "stat": "level"},
	{"id": "arsenal_3", "title": "Kho Vũ Khí Giấy", "title_en": "Paper Arsenal", "desc": "Sở hữu ít nhất 3 loại vũ khí khác nhau", "desc_en": "Own at least 3 different weapons", "reward": 250, "target": 3, "stat": "weapons"},
	{"id": "cranes_30", "title": "Đàn Hạc Của Ông Cụ", "title_en": "Bookbinder's Flock", "desc": "Thu thập đủ 30 Hạc Giấy Vàng", "desc_en": "Collect 30 Golden Paper Cranes", "reward": 400, "target": 30, "stat": "cranes"},
	{"id": "ch3_clear", "title": "Vượt Đầm Lầy Mực", "title_en": "Ink Marsh Runner", "desc": "Hoàn thành Chương 3", "desc_en": "Complete Chapter 3", "reward": 450, "target": 30, "stat": "level"},
	{"id": "ch4_clear", "title": "Ánh Đèn Cầu Vượt", "title_en": "Neon Skyway Hero", "desc": "Hoàn thành Chương 4", "desc_en": "Complete Chapter 4", "reward": 550, "target": 40, "stat": "level"},
	{"id": "ch5_clear", "title": "Ánh Sáng Thành Phố Giấy", "title_en": "Light of Paper City", "desc": "Đánh bại Kiến Trúc Sư Gấp Giấy", "desc_en": "Defeat the Origami Architect", "reward": 800, "target": 50, "stat": "level"}
]

const CHAPTER_NAMES: Array[String] = [
	"Chương 1 · Công viên Ngoại ô",
	"Chương 2 · Phố cổ Bìa cứng",
	"Chương 3 · Cống ngầm & Đầm lầy",
	"Chương 4 · Cầu vượt Đêm Neon",
	"Chương 5 · Tháp Trung tâm"
]

const CHAPTER_NAMES_EN: Array[String] = [
	"Chapter 1 · Suburban Park",
	"Chapter 2 · Cardboard Old Town",
	"Chapter 3 · Sewers & Ink Marsh",
	"Chapter 4 · Neon Night Skyway",
	"Chapter 5 · Central Tower"
]

const WEAPON_NAMES_EN: Dictionary = {
	"sword": "Paper Sword",
	"staff": "Wooden Staff",
	"shuriken": "Paper Shuriken",
	"bow": "Origami Bow",
	"bomb": "Paper Bomb"
}

var coins: int = 0:
	set(value):
		coins = max(0, value)
		coins_changed.emit(get_display_coins())

var run_coins: int = 0
var in_level_run: bool = false
var current_level: int = 1
var unlocked_level: int = 1
var highest_completed_level: int = 0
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

var unlocked_weapons: Array[String] = ["sword"]
var equipped_weapons: Array[String] = ["sword"]

var unlocked_charms: Array[String] = []
var equipped_charms: Array[String] = []
var pet_crane_level: int = 0 # 0 = chưa mở; tự mở Lv.1 từ Màn 11 hoặc mua sớm tại Lò Rèn
var level_cranes_best: Dictionary = {} # key: str(level_num) -> int(0..3)
var level_best_coins: Dictionary = {} # key: str(level_num) -> int (chống cày Xu lại màn cũ)
var claimed_challenges: Array[String] = []
var forge_actions_count: int = 0
var no_death_clears: int = 0
var current_level_cranes: int = 0
var revive_charm_used_this_level: bool = false
var _died_in_current_run: bool = false

# Dữ liệu chuyển cảnh bản đồ 5 chương sau khi qua màn
var pending_map_from_level: int = 1
var pending_map_to_level: int = 1

# Vật phẩm tạm thời đang kích hoạt trong màn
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
var current_player: CharacterBody3D = null
var _weapon_catalog_cache: Array[WeaponData] = []
var _cached_level_scene: PackedScene = null
var _preloading_level: bool = false
var _loading_path: String = ""
var _is_loading: bool = false
var _loading_progress: Array = []
var _loading_display_pct: float = 0.0
var _pending_switch_packed: PackedScene = null
var _loading_layer: CanvasLayer = null
var _loading_bar: ProgressBar = null
var _loading_lbl: Label = null
var _loading_title_lbl: Label = null
var _ammo_regen_timers: Dictionary = {}


func _ready() -> void:
	load_progress()
	_ensure_starter_sword()
	load_equipped_weapons_for_level(load_all_weapons())
	shield_charges = get_max_shield_charges()
	player_hp = get_max_player_hp()
	player_hearts = MAX_HEARTS


func _exit_tree() -> void:
	current_player = null
	_cached_level_scene = null
	_pending_switch_packed = null
	_weapon_catalog_cache.clear()
	PaperTopHudStyle.clear_cache()
	SpriteHelper25D.clear_cache()
	KiriSprite25D.clear_cache()
	PaperVFX.clear_cache()
	HealthBar3D.clear_cache()
	EnemyProjectile.clear_cache()


func get_player() -> CharacterBody3D:
	if current_player != null and is_instance_valid(current_player) and current_player.is_inside_tree():
		return current_player
	var tree := get_tree()
	if tree != null:
		current_player = tree.get_first_node_in_group("player") as CharacterBody3D
		return current_player
	return null


func _ensure_starter_sword() -> void:
	if not ("sword" in unlocked_weapons):
		unlocked_weapons.insert(0, "sword")
	if equipped_weapons.is_empty():
		equipped_weapons.append("sword")


func has_save_data() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func has_beaten_game() -> bool:
	return highest_completed_level >= MAX_LEVELS or jade_shards >= 5


func get_display_coins() -> int:
	return coins + run_coins if in_level_run else coins


func get_max_player_hp() -> int:
	return 100 + (shield_level - 1) * 25


func reset_player_vitals() -> void:
	shield_charges = get_max_shield_charges()
	player_hp = get_max_player_hp()


func reset_level_run_state() -> void:
	current_level_cranes = 0
	revive_charm_used_this_level = false
	powerup_magnet_timer = 0.0
	powerup_bubble_active = false
	cranes_changed.emit(current_level_cranes, get_total_cranes_collected())
	_emit_powerup_status()


func begin_level_run() -> void:
	in_level_run = true
	run_coins = 0
	_died_in_current_run = false
	coins_changed.emit(get_display_coins())


func discard_run_coins(exit_run: bool = false) -> void:
	run_coins = 0
	if exit_run:
		in_level_run = false
	coins_changed.emit(get_display_coins())


func record_player_heart_loss() -> void:
	_died_in_current_run = true


func get_chapter_for_level(lvl: int) -> int:
	return clampi(((lvl - 1) / 10) + 1, 1, 5)


func get_current_chapter() -> int:
	if boss_rush_mode:
		return clampi(boss_rush_stage + 1, 1, 5)
	return get_chapter_for_level(current_level)


func is_chase_level(level_num: int = -1) -> bool:
	if boss_rush_mode:
		return false
	var lvl := current_level if level_num <= 0 else level_num
	return (lvl % 10 == 5)


func start_new_game() -> void:
	boss_rush_mode = false
	boss_rush_stage = 0
	boss_rush_elapsed = 0.0
	in_level_run = false
	run_coins = 0
	coins = 0
	current_level = 1
	unlocked_level = 1
	highest_completed_level = 0
	has_seen_intro = false
	jade_shards = 0
	shield_level = 1
	weapon_levels = {
		"sword": 1,
		"staff": 1,
		"shuriken": 1,
		"bow": 1,
		"bomb": 1
	}
	unlocked_weapons = ["sword"]
	equipped_weapons = ["sword"]
	unlocked_charms = []
	equipped_charms = []
	pet_crane_level = 0
	level_cranes_best.clear()
	level_best_coins.clear()
	claimed_challenges.clear()
	forge_actions_count = 0
	no_death_clears = 0
	best_boss_rush_time = 0.0
	pending_map_from_level = 1
	pending_map_to_level = 1
	player_hearts = MAX_HEARTS
	reset_player_vitals()
	reset_level_run_state()
	load_equipped_weapons_for_level(load_all_weapons())
	upgrades_changed.emit()
	charms_changed.emit()
	save_progress()


func start_level(level_num: int, skip_intro: bool = false) -> void:
	AudioManager.play_stage_bgm()
	boss_rush_mode = false
	boss_rush_stage = 0
	boss_rush_elapsed = 0.0
	current_level = clampi(level_num, 1, unlocked_level)
	if current_level >= 11 and pet_crane_level <= 0:
		pet_crane_level = 1
	player_hearts = MAX_HEARTS
	reset_player_vitals()
	reset_level_run_state()
	begin_level_run()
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
	begin_level_run()
	load_level_async("res://scenes/levels/level_01_park.tscn")


func go_to_paper_forge() -> void:
	discard_run_coins(true)
	boss_rush_mode = false
	AudioManager.play_stage_bgm()
	load_level_async("res://scenes/ui/paper_forge_hub.tscn")


func go_to_world_map_transition() -> void:
	AudioManager.play_stage_bgm()
	load_level_async("res://scenes/ui/world_map_transition.tscn")


func restart_current_level() -> void:
	if get_tree():
		get_tree().paused = false
	discard_run_coins(false)
	if boss_rush_mode:
		start_boss_rush()
		return
	checkpoint_position = Vector3.ZERO
	player_hearts = MAX_HEARTS
	reset_player_vitals()
	reset_level_run_state()
	begin_level_run()
	if get_tree():
		get_tree().call_deferred("reload_current_scene")


# --- Hệ thống Phù Hiệu Giấy (Origami Charms · tối đa 2 ô) ---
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
	forge_actions_count += 1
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
			equipped_charms = [equipped_charms[1], charm_id]
	charms_changed.emit()
	upgrades_changed.emit()
	save_progress()


# --- Hệ thống Thú Cưng Hạc Giấy (0 = chưa mở; 1..3) ---
func get_pet_upgrade_cost() -> int:
	if pet_crane_level >= MAX_PET_LEVEL:
		return -1
	if pet_crane_level <= 0:
		return 700
	return PET_UPGRADE_COSTS[pet_crane_level]


func upgrade_pet_crane() -> bool:
	var cost := get_pet_upgrade_cost()
	if cost < 0 or coins < cost:
		return false
	coins -= cost
	pet_crane_level = clampi(pet_crane_level + 1, 1, MAX_PET_LEVEL)
	forge_actions_count += 1
	upgrades_changed.emit()
	save_progress()
	return true


# --- Hệ thống Thử Thách Ông Cụ Vá Sách ---
func is_challenge_claimed(ch_id: String) -> bool:
	return ch_id in claimed_challenges


func get_challenge_progress(ch_id: String) -> Dictionary:
	var info: Dictionary = {}
	for entry in CHALLENGE_CATALOG:
		if str(entry["id"]) == ch_id:
			info = entry
			break
	if info.is_empty():
		return {"current": 0, "target": 1, "completed": false, "claimed": false}
	var target: int = int(info["target"])
	var current: int = 0
	match str(info["stat"]):
		"forge":
			current = forge_actions_count
		"level":
			current = highest_completed_level
		"cranes":
			current = get_total_cranes_collected()
		"no_death":
			current = no_death_clears
		"weapons":
			current = unlocked_weapons.size()
	return {
		"current": mini(current, target),
		"target": target,
		"completed": current >= target,
		"claimed": is_challenge_claimed(ch_id)
	}


func get_claimable_challenge_count() -> int:
	var n := 0
	for entry in CHALLENGE_CATALOG:
		var cid := str(entry["id"])
		var p := get_challenge_progress(cid)
		if bool(p["completed"]) and not bool(p["claimed"]):
			n += 1
	return n


func claim_challenge(ch_id: String) -> int:
	if is_challenge_claimed(ch_id):
		return 0
	var p := get_challenge_progress(ch_id)
	if not bool(p["completed"]):
		return 0
	var reward: int = 0
	for entry in CHALLENGE_CATALOG:
		if str(entry["id"]) == ch_id:
			reward = int(entry["reward"])
			break
	if reward <= 0:
		return 0
	claimed_challenges.append(ch_id)
	coins += reward
	save_progress()
	return reward


func get_chapter_name(ch_num: int) -> String:
	var idx := clampi(ch_num - 1, 0, CHAPTER_NAMES.size() - 1)
	return CHAPTER_NAMES[idx] if Loc.is_vi() else CHAPTER_NAMES_EN[idx]


func get_weapon_display_name(w: WeaponData) -> String:
	if w == null:
		return ""
	if Loc.is_vi():
		return w.weapon_name
	return str(WEAPON_NAMES_EN.get(w.weapon_id, w.weapon_name))


func get_charm_display_name(info: Dictionary) -> String:
	return str(info.get("name", "")) if Loc.is_vi() else str(info.get("name_en", info.get("name", "")))


func get_charm_display_desc(info: Dictionary) -> String:
	return str(info.get("desc", "")) if Loc.is_vi() else str(info.get("desc_en", info.get("desc", "")))


func get_challenge_display_title(entry: Dictionary) -> String:
	return str(entry.get("title", "")) if Loc.is_vi() else str(entry.get("title_en", entry.get("title", "")))


func get_challenge_display_desc(entry: Dictionary) -> String:
	return str(entry.get("desc", "")) if Loc.is_vi() else str(entry.get("desc_en", entry.get("desc", "")))


# --- Hệ thống 3 Hạc Giấy ẩn mỗi màn (đủ 3 Hạc hồi đầy máu ngay tức thì) ---
func collect_level_crane() -> void:
	current_level_cranes = clampi(current_level_cranes + 1, 0, 3)
	add_coin(25)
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
				var full_txt := Loc.pick("ĐẦY MÁU!", "FULL HP!")
				var heal_txt := "+%d HP · %s" % [healed, full_txt] if healed > 0 else full_txt
				PaperVFX.spawn_heal_text(pl.get_parent(), pl.global_position + Vector3(0.0, 1.9, 0.0), heal_txt)
		story_message_requested.emit(
			Loc.pick("Hạc Giấy Dẫn Đường", "Guiding Paper Crane"),
			Loc.pick("Tuyệt vời! Đủ 3 Hạc Giấy Vàng — Kiri được hồi đầy máu ngay tức thì!", "Awesome! 3 Golden Cranes found — Kiri is restored to full HP!"),
			"res://assets/textures/companions/origami_crane/fly_0.png"
		)


func get_total_cranes_collected() -> int:
	var total := 0
	for k in level_cranes_best.keys():
		total += clampi(int(level_cranes_best[k]), 0, 3)
	return total


# --- Hệ thống Vật phẩm tạm thời trong màn ---
func activate_powerup(kind: String) -> void:
	match kind:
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
	if is_charm_equipped("coin_magnet"):
		r = maxf(r, 3.6)
	if jade_shards >= 2:
		r = maxf(r, 3.2)
	return r


func _emit_powerup_status() -> void:
	var parts: Array[String] = []
	if powerup_magnet_timer > 0.0:
		parts.append(Loc.pick("Nam Châm %.0fs", "Magnet %.0fs") % ceilf(powerup_magnet_timer))
	if powerup_bubble_active:
		parts.append(Loc.pick("Bong Bóng Bìa", "Paper Bubble"))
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


func get_shield_refund_amount() -> int:
	var total := 0
	for i in range(1, shield_level):
		if i < SHIELD_UPGRADE_COSTS.size():
			total += SHIELD_UPGRADE_COSTS[i]
	return total


func refund_shield_upgrades() -> int:
	var refund := get_shield_refund_amount()
	if refund <= 0:
		return 0
	shield_level = 1
	shield_charges = get_max_shield_charges()
	player_hp = get_max_player_hp()
	coins += refund
	upgrades_changed.emit()
	save_progress()
	return refund


func get_upgrade_required_level(current_lvl: int) -> int:
	if current_lvl < 1 or current_lvl >= UPGRADE_REQUIRED_CLEAR_LEVEL.size():
		return 0
	return UPGRADE_REQUIRED_CLEAR_LEVEL[current_lvl]


func can_upgrade_tier(current_lvl: int) -> bool:
	return highest_completed_level >= get_upgrade_required_level(current_lvl)


func is_endgame_level(lvl: int = -1) -> bool:
	var lv := current_level if lvl < 0 else lvl
	return lv > 40


func get_enemy_hp_mult(lvl: int = -1) -> float:
	var lv := current_level if lvl < 0 else lvl
	if lv <= 10:
		return 1.0
	if lv <= 20:
		return 1.15
	if lv <= 30:
		return 1.35
	if lv <= 40:
		return 1.60
	return 2.15 + float(lv - 40) * 0.08


func get_enemy_dmg_mult(lvl: int = -1) -> float:
	var lv := current_level if lvl < 0 else lvl
	if lv <= 10:
		return 1.0
	if lv <= 20:
		return 1.15
	if lv <= 30:
		return 1.35
	if lv <= 40:
		return 1.65
	return 2.25 + float(lv - 40) * 0.10


func get_shield_upgrade_cost() -> int:
	if shield_level >= MAX_UPGRADE_LEVEL:
		return -1
	return SHIELD_UPGRADE_COSTS[shield_level]


func upgrade_shield() -> bool:
	var cost := get_shield_upgrade_cost()
	if cost < 0 or coins < cost or not can_upgrade_tier(shield_level):
		return false
	coins -= cost
	shield_level += 1
	shield_charges = get_max_shield_charges()
	player_hp = get_max_player_hp()
	forge_actions_count += 1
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
	if not _weapon_catalog_cache.is_empty():
		return _weapon_catalog_cache
	for p in ALL_WEAPON_PATHS:
		var w := load(p) as WeaponData
		if w:
			_weapon_catalog_cache.append(w)
	return _weapon_catalog_cache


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
	forge_actions_count += 1
	load_equipped_weapons_for_level(load_all_weapons())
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


func equip_weapon_to_slot(weapon_id: String, slot_index: int) -> void:
	if not is_weapon_unlocked(weapon_id) or (slot_index != 0 and slot_index != 1):
		return
	_ensure_starter_sword()
	if slot_index < equipped_weapons.size() and equipped_weapons[slot_index] == weapon_id:
		return
	if equipped_weapons.size() == 1:
		if slot_index == 0:
			equipped_weapons[0] = weapon_id
		elif equipped_weapons[0] != weapon_id:
			equipped_weapons.append(weapon_id)
	else:
		var other := 1 - slot_index
		if equipped_weapons[other] == weapon_id:
			var prev := equipped_weapons[slot_index]
			equipped_weapons[slot_index] = weapon_id
			equipped_weapons[other] = prev
		else:
			equipped_weapons[slot_index] = weapon_id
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


func get_weapon_refund_amount(weapon_res: WeaponData) -> int:
	if weapon_res == null:
		return 0
	var lvl := get_weapon_level(weapon_res.weapon_id)
	var total := 0
	for i in range(1, lvl):
		var c := weapon_res.get_upgrade_cost(i)
		if c > 0:
			total += c
	return total


func refund_weapon_upgrades(weapon_res: WeaponData) -> int:
	var refund := get_weapon_refund_amount(weapon_res)
	if refund <= 0 or weapon_res == null:
		return 0
	var wid := weapon_res.weapon_id
	weapon_levels[wid] = 1
	for w in weapons:
		if w.weapon_id == wid and w.max_ammo > 0:
			w.current_ammo = w.get_max_ammo(1)
	coins += refund
	weapons_changed.emit(weapons, active_weapon_index)
	upgrades_changed.emit()
	save_progress()
	return refund


func upgrade_weapon(weapon_res: WeaponData) -> bool:
	if weapon_res == null:
		return false
	var cur_lvl := get_weapon_level(weapon_res.weapon_id)
	var cost := weapon_res.get_upgrade_cost(cur_lvl)
	if cost < 0 or coins < cost or not can_upgrade_tier(cur_lvl):
		return false
	coins -= cost
	weapon_levels[weapon_res.weapon_id] = cur_lvl + 1
	for w in weapons:
		if w.weapon_id == weapon_res.weapon_id and w.max_ammo > 0:
			w.current_ammo = w.get_max_ammo(cur_lvl + 1)
	forge_actions_count += 1
	weapons_changed.emit(weapons, active_weapon_index)
	upgrades_changed.emit()
	save_progress()
	return true


func get_stomp_damage() -> int:
	var base := 18 + jade_shards * 4
	if is_charm_equipped("spring_pogo"):
		base = int(round(float(base) * 1.20))
	return base


func get_active_weapon() -> WeaponData:
	if weapons.is_empty():
		return null
	active_weapon_index = clampi(active_weapon_index, 0, weapons.size() - 1)
	return weapons[active_weapon_index]


func add_coin(amount: int = 1) -> void:
	if amount <= 0:
		return
	if in_level_run:
		run_coins += amount
		coins_changed.emit(get_display_coins())
	else:
		coins += amount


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
			player_hp = mini(get_max_player_hp(), player_hp + int(get_max_player_hp() * 0.5))
			shield_charges = mini(get_max_shield_charges(), shield_charges + 1)
			add_coin(100)
			boss_rush_updated.emit(boss_rush_stage, 5, boss_rush_elapsed)
			return
		boss_rush_mode = false
		if best_boss_rush_time <= 0.0 or boss_rush_elapsed < best_boss_rush_time:
			best_boss_rush_time = boss_rush_elapsed
		var rush_committed := run_coins + 500
		coins += rush_committed
		run_coins = 0
		in_level_run = false
		coins_changed.emit(get_display_coins())
		save_progress()
		level_victory.emit(rush_committed, false, "boss_rush")
		return

	# Chỉ lưu Xu khi vượt màn thành công + giữ kỷ lục cao nhất của màn để tránh cày lặp lại Màn 50
	var gross := run_coins + maxi(0, reward_coins)
	if pet_crane_level >= 3:
		gross = int(round(float(gross) * 1.10))
	var key := str(current_level)
	var prev_best := int(level_best_coins.get(key, 0))
	var net_gain := maxi(0, gross - prev_best)
	if gross > prev_best:
		level_best_coins[key] = gross

	coins += net_gain
	run_coins = 0
	in_level_run = false
	coins_changed.emit(get_display_coins())

	var prev_cranes := int(level_cranes_best.get(key, 0))
	if current_level_cranes > prev_cranes:
		level_cranes_best[key] = current_level_cranes
	cranes_changed.emit(current_level_cranes, get_total_cranes_collected())

	var dropped_jade := false
	if is_major_boss and jade_shards < 5:
		var chapter := get_current_chapter()
		if jade_shards < chapter:
			jade_shards = chapter
			dropped_jade = true

	if not _died_in_current_run and current_level > highest_completed_level:
		no_death_clears += 1

	highest_completed_level = maxi(highest_completed_level, current_level)
	unlocked_level = clampi(highest_completed_level + 1, 1, MAX_LEVELS)
	if unlocked_level >= 11 and pet_crane_level <= 0:
		pet_crane_level = 1

	pending_map_from_level = current_level
	pending_map_to_level = unlocked_level
	save_progress()
	level_victory.emit(net_gain, dropped_jade, next_level_path)


func save_progress() -> void:
	var data := {
		"coins": coins,
		"unlocked_level": unlocked_level,
		"highest_completed_level": highest_completed_level,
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
		"level_best_coins": level_best_coins,
		"claimed_challenges": claimed_challenges,
		"forge_actions_count": forge_actions_count,
		"no_death_clears": no_death_clears,
		"best_boss_rush_time": best_boss_rush_time,
		"audio_muted": AudioManager.is_muted,
		"master_volume": AudioManager.master_volume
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
	unlocked_level = clampi(int(parsed.get("unlocked_level", 1)), 1, MAX_LEVELS)
	highest_completed_level = clampi(int(parsed.get("highest_completed_level", maxi(0, unlocked_level - 1))), 0, MAX_LEVELS)
	current_level = unlocked_level
	has_seen_intro = bool(parsed.get("has_seen_intro", false))
	jade_shards = clampi(int(parsed.get("jade_shards", 0)), 0, 5)
	shield_level = clampi(int(parsed.get("shield_level", 1)), 1, MAX_UPGRADE_LEVEL)
	pet_crane_level = clampi(int(parsed.get("pet_crane_level", 0)), 0, MAX_PET_LEVEL)
	if unlocked_level >= 11 and pet_crane_level <= 0:
		pet_crane_level = 1
	best_boss_rush_time = maxf(0.0, float(parsed.get("best_boss_rush_time", 0.0)))
	forge_actions_count = maxi(0, int(parsed.get("forge_actions_count", 0)))
	no_death_clears = maxi(0, int(parsed.get("no_death_clears", 0)))
	if parsed.has("master_volume"):
		AudioManager.set_master_volume(float(parsed.get("master_volume", 1.0)))
	if parsed.has("audio_muted"):
		AudioManager.set_sound_muted(bool(parsed.get("audio_muted", false)))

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
	_ensure_starter_sword()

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

	level_best_coins.clear()
	var saved_best_coins = parsed.get("level_best_coins", {})
	if typeof(saved_best_coins) == TYPE_DICTIONARY:
		for k in saved_best_coins.keys():
			level_best_coins[str(k)] = maxi(0, int(saved_best_coins[k]))

	claimed_challenges.clear()
	var saved_claims = parsed.get("claimed_challenges", [])
	if typeof(saved_claims) == TYPE_ARRAY:
		for cid in saved_claims:
			var s := str(cid)
			if not s.is_empty() and not (s in claimed_challenges):
				claimed_challenges.append(s)


func preload_gameplay_scene() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _cached_level_scene != null or _preloading_level:
		return
	if _is_loading and _loading_path == LEVEL_SCENE_PATH:
		return
	_preloading_level = true
	ResourceLoader.load_threaded_request(LEVEL_SCENE_PATH, "", false)


func _ensure_loading_overlay() -> void:
	if _loading_layer != null:
		return
	_loading_layer = CanvasLayer.new()
	_loading_layer.name = "LoadingOverlay"
	_loading_layer.layer = 120
	_loading_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	_loading_layer.visible = false
	add_child(_loading_layer)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.08, 0.04, 0.02, 0.86)
	_loading_layer.add_child(bg)

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -240.0
	card.offset_top = -84.0
	card.offset_right = 240.0
	card.offset_bottom = 84.0
	PaperTopHudStyle.style_popup_frame(card, "pause", 28.0, 22.0)
	_loading_layer.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 12)
	card.add_child(vbox)

	_loading_title_lbl = Label.new()
	_loading_title_lbl.text = "ĐANG TẢI MÀN CHƠI..."
	_loading_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	PaperTopHudStyle.style_label(_loading_title_lbl, 22, PaperTopHudStyle.INK, Color(1, 1, 1, 0), 0)
	vbox.add_child(_loading_title_lbl)

	var bar_built := PaperTopHudStyle.build_hp_bar(360.0, 38.0, false, 16)
	var bar_panel := bar_built["panel"] as PanelContainer
	bar_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_loading_bar = bar_built["bar"] as ProgressBar
	_loading_bar.min_value = 0.0
	_loading_bar.max_value = 100.0
	_loading_bar.value = 0.0
	_loading_lbl = bar_built["label"] as Label
	_loading_lbl.text = "0%"
	vbox.add_child(bar_panel)


func _show_loading_overlay(scene_path: String, initial_pct: float = 0.0) -> void:
	_ensure_loading_overlay()
	_loading_display_pct = clampf(initial_pct, 0.0, 100.0)
	if _loading_title_lbl:
		if scene_path.contains("paper_forge"):
			_loading_title_lbl.text = Loc.pick("ĐANG VÀO LÒ RÈN...", "ENTERING FORGE...")
		else:
			_loading_title_lbl.text = Loc.pick("ĐANG TẢI...", "LOADING...")
	_update_loading_bar_visual(_loading_display_pct)
	if _loading_layer:
		_loading_layer.visible = true


func _update_loading_bar_visual(pct: float) -> void:
	var clamped := clampf(pct, 0.0, 100.0)
	if _loading_bar:
		_loading_bar.value = clamped
	if _loading_lbl:
		_loading_lbl.text = "%d%%" % int(round(clamped))


func _hide_loading_overlay() -> void:
	if _loading_layer:
		_loading_layer.visible = false


func load_level_async(scene_path: String) -> void:
	if _is_loading or scene_path.is_empty():
		return
	if get_tree():
		get_tree().paused = false
	checkpoint_position = Vector3.ZERO
	_loading_path = scene_path
	_is_loading = true
	_loading_progress = []
	_pending_switch_packed = null

	if scene_path == LEVEL_SCENE_PATH and _cached_level_scene != null:
		_show_loading_overlay(scene_path, 92.0)
		_pending_switch_packed = _cached_level_scene
		return

	_show_loading_overlay(scene_path, 12.0 if (_preloading_level and scene_path == LEVEL_SCENE_PATH) else 5.0)
	if _preloading_level and scene_path == LEVEL_SCENE_PATH:
		_preloading_level = false
	else:
		ResourceLoader.load_threaded_request(_loading_path, "", false)


func _process(delta: float) -> void:
	var p_changed := false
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

	# Tải ngầm scene gameplay khi người chơi đang ở Menu Chính / Lò Rèn
	if _preloading_level and not _is_loading:
		var pre_status := ResourceLoader.load_threaded_get_status(LEVEL_SCENE_PATH)
		if pre_status == ResourceLoader.THREAD_LOAD_LOADED:
			_cached_level_scene = ResourceLoader.load_threaded_get(LEVEL_SCENE_PATH) as PackedScene
			_preloading_level = false
		elif pre_status == ResourceLoader.THREAD_LOAD_FAILED or pre_status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_preloading_level = false

	if not _is_loading:
		return

	if _pending_switch_packed != null:
		var to_switch := _pending_switch_packed
		_pending_switch_packed = null
		_is_loading = false
		_update_loading_bar_visual(100.0)
		get_tree().change_scene_to_packed(to_switch)
		call_deferred("_hide_loading_overlay")
		return

	var status := ResourceLoader.load_threaded_get_status(_loading_path, _loading_progress)
	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		var raw_pct := float(_loading_progress[0]) * 100.0 if not _loading_progress.is_empty() else 0.0
		_loading_display_pct = maxf(_loading_display_pct, minf(95.0, maxf(raw_pct, _loading_display_pct + delta * 18.0)))
		_update_loading_bar_visual(_loading_display_pct)
	elif status == ResourceLoader.THREAD_LOAD_LOADED:
		var packed := ResourceLoader.load_threaded_get(_loading_path) as PackedScene
		if _loading_path == LEVEL_SCENE_PATH and packed != null:
			_cached_level_scene = packed
		_update_loading_bar_visual(100.0)
		if packed != null:
			_pending_switch_packed = packed
		else:
			_is_loading = false
			_hide_loading_overlay()
	elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		_is_loading = false
		_hide_loading_overlay()
