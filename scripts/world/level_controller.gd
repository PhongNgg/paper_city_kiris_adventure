extends Node3D

@export var sky_colors_top: Array[Color] = [
	Color(0.24, 0.56, 0.86, 1), # Ch.1 Bình minh
	Color(0.18, 0.16, 0.36, 1), # Ch.2 Hoàng hôn
	Color(0.06, 0.14, 0.16, 1), # Ch.3 Cống ngầm
	Color(0.04, 0.07, 0.18, 1), # Ch.4 Đêm neon
	Color(0.08, 0.04, 0.12, 1)  # Ch.5 Bão chớp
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
	Color(1.0, 0.88, 0.72, 1.0), # Ch.1 Công viên ấm áp
	Color(1.0, 0.78, 0.58, 1.0), # Ch.2 Phố cổ hoàng hôn
	Color(0.62, 0.88, 0.86, 1.0), # Ch.3 Cống ngầm ánh lục lam
	Color(0.68, 0.80, 1.0, 1.0), # Ch.4 Cầu vượt đêm neon
	Color(1.0, 0.68, 0.66, 1.0)  # Ch.5 Tháp trung tâm bão chớp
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

const GROUND_UV1_SCALE: Vector3 = Vector3(14.3, 1.0, 1.0)

@export var all_weapons: Array[WeaponData] = []

@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var dir_light: DirectionalLight3D = $DirectionalLight3D
@onready var ground_mesh: MeshInstance3D = $Layer0_GameplayGround/MeshInstance3D
@onready var skyline_layer: Node3D = $LayerNeg4_Skyline
@onready var midground_layer: Node3D = $LayerNeg1_MidgroundTrees
@onready var foreground_layer: Node3D = $LayerPlus1_Foreground
@onready var boss_node: CharacterBody3D = $BossArmoredCrocodile

func _ready() -> void:
	var lvl := GameManager.current_level
	var ch := GameManager.get_current_chapter()
	var ch_idx := clampi(ch - 1, 0, 4)

	# Nạp vũ khí đã trang bị (tự đầy đạn đầu mỗi màn); màn >= 2 luôn đảm bảo đã có Kiếm Giấy
	if all_weapons.is_empty():
		all_weapons = GameManager.load_all_weapons()
	if lvl > 1 and not GameManager.is_weapon_unlocked("sword"):
		var sw := load("res://resources/weapons/sword.tres") as WeaponData
		if sw:
			GameManager.unlock_free_weapon(sw)
	GameManager.load_equipped_weapons_for_level(all_weapons)

	# Đổi màu bầu trời, ánh sáng và phông nền 2.5D theo chương
	_apply_chapter_environment(ch_idx)
	# Dựng bố cục tường, bục nhảy, bẫy, quái và xu riêng cho từng màn (1..50)
	LevelLayoutBuilder.build_level(self, lvl, ch_idx)

	# Cấu hình Boss động theo Màn (1..50) dùng SpriteFrames 2D của từng chương
	if boss_node:
		var boss_frames_paths: Array[String] = [
			"res://resources/boss_ch1_croc_frames.tres",
			"res://resources/boss_ch2_spider_frames.tres",
			"res://resources/boss_ch3_sludge_frames.tres",
			"res://resources/boss_ch4_robot_frames.tres",
			"res://resources/boss_ch5_architect_frames.tres"
		]
		var boss_portraits: Array[String] = [
			"res://assets/textures/bosses_2d/boss_ch1_croc/idle.png",
			"res://assets/textures/bosses_2d/boss_ch2_spider/idle.png",
			"res://assets/textures/bosses_2d/boss_ch3_sludge/idle.png",
			"res://assets/textures/bosses_2d/boss_ch4_robot/idle.png",
			"res://assets/textures/bosses_2d/boss_ch5_architect/idle.png"
		]
		var frames_res := load(boss_frames_paths[ch_idx]) as SpriteFrames
		if boss_node.has_method("set_boss_frames") and frames_res:
			boss_node.set_boss_frames(frames_res, boss_portraits[ch_idx])

		var is_major := (lvl % 10 == 0)
		boss_node.is_major_boss = is_major
		if is_major:
			var major_hps := [650, 1050, 1550, 2150, 2900]
			var major_rewards := [200, 350, 500, 700, 900]
			var major_names := [
				"Cá Sấu Thiết Giáp Khổng Lồ",
				"Nhện Chúa Dệt Bìa",
				"Quái Vật Bùn Giấy",
				"Robot Carton Khổng Lồ",
				"Kiến Trúc Sư Gấp Giấy"
			]
			boss_node.max_hp = major_hps[ch_idx]
			boss_node.hp = boss_node.max_hp
			boss_node.contact_damage = 24 + ch_idx * 4
			boss_node.heavy_damage = 36 + ch_idx * 5
			boss_node.projectile_damage = 18 + ch_idx * 3
			boss_node.coin_reward = major_rewards[ch_idx]
			boss_node.boss_name = major_names[ch_idx]
			var asp := boss_node.get_node_or_null("AnimatedSprite3D") as AnimatedSprite3D
			if asp:
				asp.scale = Vector3(1.18, 1.18, 1.0)
		else:
			boss_node.max_hp = 320 + lvl * 28
			boss_node.hp = boss_node.max_hp
			boss_node.contact_damage = 18 + ch_idx * 3
			boss_node.heavy_damage = 28 + ch_idx * 4
			boss_node.projectile_damage = 15 + ch_idx * 3
			boss_node.coin_reward = 45 + lvl * 5
			boss_node.boss_name = "Cá Sấu Đuôi Gai (Màn %d)" % lvl
		if boss_node.has_method("sync_hp_bar"):
			boss_node.sync_hp_bar()

	var chapter_intros := [
		"Ông Cụ Vá Sách: Thành phố đang bị xé rời! Hãy bật sáng đèn đường và vượt qua Công viên Ngoại ô!",
		"Chủ Tiệm Bánh: Đàn nhện đã khóa hết phố cổ! Leo lên mái ngói và cẩn thận tơ rơi!",
		"Thợ In Giấy: Kho mực in đã vỡ xuống cống ngầm! Tránh đứng lâu trong vũng lầy đen!",
		"Loa Cầu Vượt: Cảnh báo gió đêm! Đội công trình và Robot Carton đang san phẳng cầu vượt!",
		"Kiến Trúc Sư: Ngươi vẫn giữ những nếp gấp lộn xộn đó sao? Lên đỉnh tháp mà chứng minh đi!"
	]
	var boss_intros := [
		"Gầm gừ… Không ai được bước qua cổng công viên này!",
		"Mọi con phố đều phải bị trói chặt theo bản vẽ của Ngài Kiến Trúc Sư!",
		"Chìm xuống mực đen đi… giấy ướt thì không thể nào nhảy nổi nữa đâu!",
		"Phát hiện mảnh giấy lỗi. Kích hoạt chế độ nghiền phẳng toàn bộ cầu vượt!",
		"Đưa 4 mảnh ngọc đây để ta gấp lại thành phố cho phẳng phiu!"
	]
	if boss_node and (lvl % 10 == 0):
		boss_node.intro_line = boss_intros[ch_idx]

	var msg: String = str(chapter_intros[ch_idx]) if (lvl % 10 == 1) else ("Màn %d/50 — Bật sáng đèn đường và hạ Boss để nhận Xu nâng cấp!" % lvl)
	var portrait := WeaponData.get_upgrade_texture_path("kiri_outfit", GameManager.shield_level)
	GameManager.story_message_requested.emit(
		GameManager.CHAPTER_NAMES[ch_idx],
		msg,
		portrait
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

	# Đổi backdrop 1920x1080 theo chương
	var backdrop_tex := load(CHAPTER_BACKDROPS[ch_idx]) as Texture2D
	if skyline_layer and backdrop_tex:
		for child in skyline_layer.get_children():
			if child is Sprite3D:
				child.texture = backdrop_tex

	# Đồng bộ tông màu props và ẩn cây công viên ở các chương trong nhà/đêm cao tầng (Ch.3-5)
	var prop_tint := CHAPTER_PROP_TINTS[ch_idx]
	if midground_layer:
		midground_layer.visible = (ch_idx <= 1)
		for child in midground_layer.get_children():
			if child is Sprite3D:
				child.modulate = prop_tint

	if foreground_layer:
		for child in foreground_layer.get_children():
			if child is Sprite3D:
				if child.name.begins_with("FG_Grass"):
					child.visible = (ch_idx <= 2)
					child.modulate = prop_tint
				else:
					child.modulate = prop_tint.lerp(Color.WHITE, 0.35)

	# Đổi texture mặt đất & tiền cảnh theo từng chương (1920x540, UV1 scale chuẩn tỉ lệ)
	if ground_mesh:
		var ground_tex := load(CHAPTER_GROUND_TEXTURES[ch_idx]) as Texture2D
		var mat := ground_mesh.get_surface_override_material(0) as StandardMaterial3D
		if mat and ground_tex:
			var unique_mat := mat.duplicate() as StandardMaterial3D
			unique_mat.albedo_texture = ground_tex
			unique_mat.albedo_color = Color.WHITE
			unique_mat.uv1_scale = GROUND_UV1_SCALE
			if ch_idx == 3:
				# Chương 4 Cầu vượt: tách nền trong suốt ở gầm giàn thép
				unique_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				unique_mat.alpha_scissor_threshold = 0.5
			else:
				unique_mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
			ground_mesh.set_surface_override_material(0, unique_mat)
