extends Node3D

@export var sky_colors_top: Array[Color] = [
	Color(0.24, 0.56, 0.86, 1),
	Color(0.18, 0.16, 0.36, 1),
	Color(0.06, 0.14, 0.16, 1),
	Color(0.04, 0.07, 0.18, 1),
	Color(0.08, 0.04, 0.12, 1)
]
@export var sky_colors_horizon: Array[Color] = [
	Color(0.95, 0.82, 0.58, 1),
	Color(0.92, 0.45, 0.28, 1),
	Color(0.14, 0.28, 0.26, 1),
	Color(0.12, 0.34, 0.54, 1),
	Color(0.68, 0.22, 0.18, 1)
]

const CHAPTER_BACKDROPS: Array[String] = [
	"res://assets/textures/environments/backdrops/ch1_park_backdrop.png",
	"res://assets/textures/environments/backdrops/ch2_oldtown_backdrop.png",
	"res://assets/textures/environments/backdrops/ch3_sewer_backdrop.png",
	"res://assets/textures/environments/backdrops/ch4_overpass_backdrop.png",
	"res://assets/textures/environments/backdrops/ch5_tower_backdrop.png"
]

const CHAPTER_LIGHT_COLORS: Array[Color] = [
	Color(1.0, 0.88, 0.72, 1.0),
	Color(1.0, 0.78, 0.58, 1.0),
	Color(0.62, 0.88, 0.86, 1.0),
	Color(0.68, 0.80, 1.0, 1.0),
	Color(1.0, 0.68, 0.66, 1.0)
]

const CHAPTER_LIGHT_ENERGIES: Array[float] = [1.45, 1.35, 1.05, 1.15, 1.25]

const CHAPTER_AMBIENT_COLORS: Array[Color] = [
	Color(0.84, 0.76, 0.74, 1.0),
	Color(0.76, 0.62, 0.66, 1.0),
	Color(0.32, 0.52, 0.50, 1.0),
	Color(0.36, 0.48, 0.72, 1.0),
	Color(0.56, 0.38, 0.46, 1.0)
]

const CHAPTER_PROP_TINTS: Array[Color] = [
	Color(1.0, 1.0, 1.0, 1.0),
	Color(1.0, 0.86, 0.74, 1.0),
	Color(0.58, 0.80, 0.76, 1.0),
	Color(0.65, 0.76, 0.98, 1.0),
	Color(0.82, 0.66, 0.74, 1.0)
]

const CHAPTER_GROUND_TEXTURES: Array[String] = [
	"res://assets/textures/environments/grounds/ground_ch1_park.png",
	"res://assets/textures/environments/grounds/ground_ch2_oldtown.png",
	"res://assets/textures/environments/grounds/ground_ch3_sewer.png",
	"res://assets/textures/environments/grounds/ground_ch4_overpass.png",
	"res://assets/textures/environments/grounds/ground_ch5_tower.png"
]

const CHAPTER_ARENA_WALL_TEXTURES: Array[String] = [
	"res://assets/textures/obstacles/themed/ch1/wall.png",
	"res://assets/textures/obstacles/themed/ch2/wall.png",
	"res://assets/textures/obstacles/themed/ch3/wall.png",
	"res://assets/textures/obstacles/themed/ch4/wall.png",
	"res://assets/textures/obstacles/themed/ch5/wall.png"
]

const CHAPTER_LAMP_LIGHT_COLORS: Array[Color] = [
	Color(1.0, 0.82, 0.48, 1.0),
	Color(1.0, 0.78, 0.44, 1.0),
	Color(0.32, 0.96, 0.90, 1.0),
	Color(0.38, 0.95, 1.0, 1.0),
	Color(1.0, 0.86, 0.44, 1.0)
]

const BOSS_FRAMES_PATHS: Array[String] = [
	"res://resources/boss_ch1_croc_frames.tres",
	"res://resources/boss_ch2_spider_frames.tres",
	"res://resources/boss_ch3_sludge_frames.tres",
	"res://resources/boss_ch4_robot_frames.tres",
	"res://resources/boss_ch5_architect_frames.tres"
]

const BOSS_PORTRAITS: Array[String] = [
	"res://assets/textures/bosses_2d/boss_ch1_croc/idle.png",
	"res://assets/textures/bosses_2d/boss_ch2_spider/idle.png",
	"res://assets/textures/bosses_2d/boss_ch3_sludge/idle.png",
	"res://assets/textures/bosses_2d/boss_ch4_robot/idle.png",
	"res://assets/textures/bosses_2d/boss_ch5_architect/idle.png"
]

const BOSS_INTROS: Array[String] = [
	"Gầm gừ… Không ai được bước qua cổng công viên này!",
	"Mọi con phố đều phải bị trói chặt theo bản vẽ của Ngài Kiến Trúc Sư!",
	"Chìm xuống mực đen đi… giấy ướt thì không thể nào nhảy nổi nữa đâu!",
	"Phát hiện mảnh giấy lỗi. Kích hoạt chế độ nghiền phẳng toàn bộ cầu vượt!",
	"Đưa 4 mảnh ngọc đây để ta gấp lại thành phố cho phẳng phiu!"
]

const GROUND_UV1_SCALE: Vector3 = Vector3(31.0, 1.0, 1.0)
const PET_CRANE_SCRIPT = preload("res://scripts/player/pet_origami_crane.gd")
const BOSS_SCRIPT = preload("res://scripts/enemies/boss_armored_crocodile.gd")

@export var all_weapons: Array[WeaponData] = []

@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var dir_light: DirectionalLight3D = $DirectionalLight3D
@onready var ground_mesh: MeshInstance3D = $Layer0_GameplayGround/MeshInstance3D
@onready var skyline_layer: Node3D = $LayerNeg4_Skyline
@onready var midground_layer: Node3D = $LayerNeg1_MidgroundTrees
@onready var foreground_layer: Node3D = $LayerPlus1_Foreground
@onready var boss_arena_wall: StaticBody3D = $BossArenaWallRight
@onready var checkpoint_lamp: Area3D = $CheckpointLamp
@onready var boss_node: CharacterBody3D = $BossArmoredCrocodile


func _ready() -> void:
	var lvl := GameManager.current_level
	var ch := GameManager.get_current_chapter()
	var ch_idx := clampi(ch - 1, 0, 4)

	if all_weapons.is_empty():
		all_weapons = GameManager.load_all_weapons()
	if lvl > 1 and not GameManager.is_weapon_unlocked("sword"):
		var sw := load("res://resources/weapons/sword.tres") as WeaponData
		if sw:
			GameManager.unlock_free_weapon(sw)
	GameManager.load_equipped_weapons_for_level(all_weapons)

	_apply_chapter_environment(ch_idx)
	AudioManager.set_chapter_mood(ch_idx)
	LevelLayoutBuilder.build_level(self, lvl, ch_idx)
	_prewarm_combat_assets()
	var pet_crane: Node3D = null
	if GameManager.pet_crane_level >= 1:
		pet_crane = _spawn_pet_crane()
	if not GameManager.boss_rush_mode:
		AudioManager.play_stage_bgm()

	if boss_node:
		_configure_boss(boss_node, lvl, ch_idx, GameManager.boss_rush_mode or (lvl % 10 == 0))

	if GameManager.boss_rush_mode:
		AudioManager.play_boss_bgm()
		GameManager.boss_rush_updated.connect(_on_boss_rush_next_stage)
		var player := GameManager.get_player() as Node3D
		if player:
			player.global_position = Vector3(217.5, 1.0, 0.0)
			player.reset_physics_interpolation()
		if boss_node:
			boss_node.global_position = Vector3(228.5, 1.0, 0.0)
			boss_node.reset_physics_interpolation()
			boss_node.activate_boss()
		GameManager.story_message_requested.emit(
			Loc.pick("Đấu Trường 5 Boss (1/5)", "5-Boss Arena (1/5)"),
			Loc.pick("Hạ liên tiếp 5 Boss Khủng để lập kỷ lục thời gian và nhận 500 Xu!", "Defeat all 5 Chapter Bosses in a row for a record time and 500 Coins!"),
			BOSS_PORTRAITS[0]
		)
		return

	# Chỉ hiện tiêu đề chương 1 lần ở đầu mỗi chương (Màn 1, 11, 21, 31, 41)
	if (lvl - 1) % 10 == 0:
		GameManager.story_message_requested.emit(
			GameManager.get_chapter_name(ch_idx + 1),
			"",
			"res://assets/textures/npcs/bookbinder/talk_quest_0.png"
		)


func _prewarm_combat_assets() -> void:
	# Pre-cache projectile textures of equipped weapons so first charged/ranged attack has zero disk I/O hitch
	for w in GameManager.weapons:
		if w != null:
			var w_lvl := GameManager.get_weapon_level(w.weapon_id)
			w.get_projectile_texture(w_lvl)
	EnemyProjectile.prewarm()
	PaperVFX.prewarm(self, Vector3(3.5, 2.0, 0.0))


func _spawn_pet_crane() -> Node3D:
	var pet := Node3D.new()
	pet.name = "PetOrigamiCrane"
	pet.set_script(PET_CRANE_SCRIPT)
	add_child(pet)
	return pet


func _configure_boss(target_boss: CharacterBody3D, lvl: int, ch_idx: int, is_major: bool) -> void:
	var frames_res := load(BOSS_FRAMES_PATHS[ch_idx]) as SpriteFrames
	if target_boss.has_method("set_boss_frames") and frames_res:
		target_boss.set_boss_frames(frames_res, BOSS_PORTRAITS[ch_idx])

	target_boss.is_major_boss = is_major
	if "boss_chapter_index" in target_boss:
		target_boss.set("boss_chapter_index", ch_idx)
	if is_major:
		var major_hps := [680, 1180, 1850, 2750, 4600]
		var major_rewards := [200, 350, 500, 700, 900]
		var major_contact := [24, 30, 38, 48, 68]
		var major_heavy := [38, 48, 60, 76, 105]
		var major_proj := [18, 24, 30, 38, 56]
		var major_speed := [10.2, 10.8, 11.5, 12.4, 13.8]
		var major_names := [
			"Cá Sấu Thiết Giáp Khổng Lồ",
			"Nhện Chúa Dệt Bìa",
			"Quái Vật Bùn Giấy",
			"Robot Carton Khổng Lồ",
			"Kiến Trúc Sư Gấp Giấy"
		]
		var major_names_en := [
			"Armored Paper Crocodile",
			"Cardboard Broodmother",
			"Ink-Sludge Behemoth",
			"Mega Carton Automaton",
			"The Origami Architect"
		]
		target_boss.max_hp = major_hps[ch_idx]
		target_boss.hp = target_boss.max_hp
		target_boss.contact_damage = major_contact[ch_idx]
		target_boss.heavy_damage = major_heavy[ch_idx]
		target_boss.projectile_damage = major_proj[ch_idx]
		target_boss.charge_speed = major_speed[ch_idx]
		target_boss.coin_reward = major_rewards[ch_idx]
		target_boss.boss_name = major_names[ch_idx] if Loc.is_vi() else major_names_en[ch_idx]
		target_boss.intro_line = BOSS_INTROS[ch_idx]
		var asp := target_boss.get_node_or_null("AnimatedSprite3D") as AnimatedSprite3D
		if asp:
			asp.scale = Vector3(1.18, 1.18, 1.0)
	else:
		var is_endgame := lvl > 40
		var end_hp_mult := (1.55 + float(lvl - 40) * 0.04) if is_endgame else 1.0
		var dmg_mult := GameManager.get_enemy_dmg_mult(lvl)
		target_boss.max_hp = int(round(float(420 + lvl * 42) * end_hp_mult))
		target_boss.hp = target_boss.max_hp
		target_boss.contact_damage = int(round(float(18 + ch_idx * 2) * dmg_mult))
		target_boss.heavy_damage = int(round(float(28 + ch_idx * 3) * dmg_mult))
		target_boss.projectile_damage = int(round(float(15 + ch_idx * 2) * dmg_mult))
		target_boss.charge_speed = (12.6 + float(lvl - 40) * 0.12) if is_endgame else (10.2 + float(ch_idx) * 0.45)
		target_boss.coin_reward = 45 + lvl * 5
		target_boss.boss_name = Loc.pick("Cá Sấu Đuôi Gai", "Spiked-Tail Crocodile")

	if target_boss.has_method("sync_hp_bar"):
		target_boss.sync_hp_bar()


func _on_boss_rush_next_stage(stage_idx: int, total_stages: int, _elapsed: float) -> void:
	var ch_idx := clampi(stage_idx, 0, 4)
	_apply_chapter_environment(ch_idx)
	get_tree().create_timer(1.1).timeout.connect(func():
		if not is_inside_tree() or not GameManager.boss_rush_mode:
			return
		var new_boss := CharacterBody3D.new()
		new_boss.set_script(BOSS_SCRIPT)
		new_boss.position = Vector3(228.5, 1.0, 0.0)

		var asp := AnimatedSprite3D.new()
		asp.name = "AnimatedSprite3D"
		asp.position = Vector3(0.0, 1.32, 0.0)
		asp.pixel_size = 0.0085
		asp.shaded = true
		asp.double_sided = true
		asp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		new_boss.add_child(asp)

		var col := CollisionShape3D.new()
		col.name = "CollisionShape3D"
		col.position = Vector3(0.0, 1.05, 0.0)
		var shape := BoxShape3D.new()
		shape.size = Vector3(2.4, 2.1, 1.1)
		col.shape = shape
		new_boss.add_child(col)

		add_child(new_boss)
		_configure_boss(new_boss, (ch_idx + 1) * 10, ch_idx, true)
		new_boss.activate_boss()
		GameManager.story_message_requested.emit(
			"Đấu Trường 5 Boss (%d/%d)" % [stage_idx + 1, total_stages],
			new_boss.boss_name + " xuất hiện! (Đã hồi 50% Máu + 1 lớp Giáp)",
			BOSS_PORTRAITS[ch_idx]
		)
	)


func _apply_chapter_environment(ch_idx: int) -> void:
	if world_env and world_env.environment:
		world_env.environment.ambient_light_color = CHAPTER_AMBIENT_COLORS[ch_idx]
		if world_env.environment.sky:
			var mat := world_env.environment.sky.sky_material as ProceduralSkyMaterial
			if mat:
				mat.sky_top_color = sky_colors_top[ch_idx]
				mat.sky_horizon_color = sky_colors_horizon[ch_idx]

	if dir_light:
		dir_light.light_color = CHAPTER_LIGHT_COLORS[ch_idx]
		dir_light.light_energy = CHAPTER_LIGHT_ENERGIES[ch_idx]

	var backdrop_tex := SpriteHelper25D.load_cached_tex(CHAPTER_BACKDROPS[ch_idx])
	if skyline_layer and backdrop_tex:
		for child in skyline_layer.get_children():
			if child is Sprite3D:
				child.texture = backdrop_tex

	var prop_tint := CHAPTER_PROP_TINTS[ch_idx]
	if midground_layer:
		# Cây công viên trung cảnh chỉ hiển thị ở Chương 1 để không che phố cổ / hầm cống / cầu vượt / tháp
		midground_layer.visible = (ch_idx == 0)
		for child in midground_layer.get_children():
			if child is Sprite3D:
				child.modulate = prop_tint

	var lamp_light_col := CHAPTER_LAMP_LIGHT_COLORS[ch_idx]
	if foreground_layer:
		for child in foreground_layer.get_children():
			if child is Sprite3D:
				if child.name.begins_with("FG_Grass"):
					child.visible = (ch_idx == 0)
					child.modulate = prop_tint
				else:
					child.modulate = prop_tint.lerp(Color.WHITE, 0.35)
					var omni := child.get_node_or_null("OmniLight3D") as OmniLight3D
					if omni:
						omni.light_color = lamp_light_col

	if checkpoint_lamp:
		var cp_omni := checkpoint_lamp.get_node_or_null("OmniLight3D") as OmniLight3D
		if cp_omni:
			cp_omni.light_color = lamp_light_col
		var cp_sp := checkpoint_lamp.get_node_or_null("Sprite3D") as Sprite3D
		if cp_sp:
			cp_sp.modulate = prop_tint.lerp(Color.WHITE, 0.35)

	if boss_arena_wall:
		var arena_tex := SpriteHelper25D.load_cached_tex(CHAPTER_ARENA_WALL_TEXTURES[ch_idx])
		if arena_tex:
			for child in boss_arena_wall.get_children():
				if child is Sprite3D:
					child.texture = arena_tex
					child.region_enabled = false
					child.pixel_size = 1.95 / 364.0
					child.scale = Vector3(1.0, 0.72, 1.0)
					if ch_idx == 0:
						child.flip_h = false

	if ground_mesh:
		var ground_tex := SpriteHelper25D.load_cached_tex(CHAPTER_GROUND_TEXTURES[ch_idx])
		var mat := ground_mesh.get_surface_override_material(0) as StandardMaterial3D
		if mat and ground_tex:
			var unique_mat := mat if ground_mesh.has_meta("mat_duped") else (mat.duplicate() as StandardMaterial3D)
			ground_mesh.set_meta("mat_duped", true)
			unique_mat.albedo_texture = ground_tex
			unique_mat.albedo_color = Color.WHITE
			unique_mat.uv1_scale = GROUND_UV1_SCALE
			if ch_idx == 3:
				unique_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				unique_mat.alpha_scissor_threshold = 0.5
			else:
				unique_mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
			ground_mesh.set_surface_override_material(0, unique_mat)
