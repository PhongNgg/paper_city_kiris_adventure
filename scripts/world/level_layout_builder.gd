class_name LevelLayoutBuilder
extends RefCounted

const TEX_BRICK: String = "res://assets/textures/environments/props/wall_brick.png"
const TEX_SPIKES: String = "res://assets/textures/environments/props/obstacle_spikes.png"
const TEX_MUD: String = "res://assets/textures/environments/props/obstacle_mud.png"
const TEX_COIN: String = "res://assets/textures/coin_paper.svg"

const SCRIPT_HAZARD: String = "res://scripts/world/hazard_zone.gd"
const SCRIPT_COIN: String = "res://scripts/world/coin_3d.gd"
const SCRIPT_WEAPON_PICKUP: String = "res://scripts/world/weapon_pickup.gd"
const SCRIPT_CROC: String = "res://scripts/enemies/enemy_crocodile.gd"
const SCRIPT_SPIDER: String = "res://scripts/enemies/enemy_spider.gd"
const SCRIPT_CRANE: String = "res://scripts/world/origami_crane_collectible.gd"
const SCRIPT_CRACKED_WALL: String = "res://scripts/world/cracked_wall.gd"
const SCRIPT_POWERUP: String = "res://scripts/world/temp_powerup.gd"
const SCRIPT_DYN_PLATFORM: String = "res://scripts/world/dynamic_platform.gd"
const SCRIPT_SHIELD_ENEMY: String = "res://scripts/enemies/enemy_shield_bearer.gd"
const SCRIPT_WASP_ENEMY: String = "res://scripts/enemies/enemy_paper_wasp.gd"
const SCRIPT_SLIME_ENEMY: String = "res://scripts/enemies/enemy_paper_slime.gd"
const SCRIPT_SNIPER_ENEMY: String = "res://scripts/enemies/enemy_turret_sniper.gd"

const WPN_SWORD: String = "res://resources/weapons/sword.tres"
const WPN_SHURIKEN: String = "res://resources/weapons/shuriken.tres"
const WPN_BOMB: String = "res://resources/weapons/bomb.tres"

const STATIC_REPLACE_NODES: Array[String] = [
	"LowWall",
	"HighWall",
	"SpikesPit",
	"MudPit",
	"PickupSword",
	"PickupShuriken",
	"EnemyCrocodile1",
	"EnemyCrocodile2",
	"EnemyCrocodile",
	"EnemyCrocodile3",
	"EnemySpider1",
	"EnemySpider",
	"EnemySpider2"
]

enum SetPiece {
	WALL_HOP,
	DOUBLE_STAIR,
	SPIKE_LEAP,
	MUD_GAUNTLET,
	PLATFORM_RUN,
	PILLAR_HOP,
	WALL_THEN_SPIKE,
	AMBUSH_CORRIDOR
}


static func build_level(level_root: Node3D, level_num: int, ch_idx: int) -> void:
	if level_root == null:
		return

	for node_name in STATIC_REPLACE_NODES:
		var old_node := level_root.get_node_or_null(node_name)
		if old_node:
			level_root.remove_child(old_node)
			old_node.free()

	var old_dyn := level_root.get_node_or_null("DynamicLevelContent")
	if old_dyn:
		level_root.remove_child(old_dyn)
		old_dyn.free()

	var root := Node3D.new()
	root.name = "DynamicLevelContent"
	level_root.add_child(root)

	# Chế độ Boss Rush: không dựng hành lang quái, giữ đấu trường Boss sạch sẽ
	if GameManager.boss_rush_mode:
		return

	var rng := RandomNumberGenerator.new()
	rng.seed = int(level_num * 7919 + (ch_idx + 1) * 104729)

	var stage_in_ch := ((level_num - 1) % 10) + 1
	var is_chase := GameManager.is_chase_level(level_num)

	var assets := {
		"brick": load(TEX_BRICK) as Texture2D,
		"spikes": load(TEX_SPIKES) as Texture2D,
		"mud": load(TEX_MUD) as Texture2D,
		"coin": load(TEX_COIN) as Texture2D,
		"hazard_script": load(SCRIPT_HAZARD) as Script,
		"coin_script": load(SCRIPT_COIN) as Script,
		"pickup_script": load(SCRIPT_WEAPON_PICKUP) as Script,
		"croc_script": load(SCRIPT_CROC) as Script,
		"spider_script": load(SCRIPT_SPIDER) as Script,
		"crane_script": load(SCRIPT_CRANE) as Script,
		"cracked_script": load(SCRIPT_CRACKED_WALL) as Script,
		"powerup_script": load(SCRIPT_POWERUP) as Script,
		"dyn_script": load(SCRIPT_DYN_PLATFORM) as Script,
		"shield_script": load(SCRIPT_SHIELD_ENEMY) as Script,
		"wasp_script": load(SCRIPT_WASP_ENEMY) as Script,
		"slime_script": load(SCRIPT_SLIME_ENEMY) as Script,
		"sniper_script": load(SCRIPT_SNIPER_ENEMY) as Script,
		"coin_shape": _make_sphere(0.48)
	}

	# 1. Khu khởi đầu an toàn (x = 1.5 .. 7.5)
	_spawn_coin_line(root, assets, 1.5, 3.4, 3, 1.0)
	if level_num == 1 and not GameManager.is_weapon_unlocked("sword"):
		_spawn_weapon_pickup(root, assets, 4.8, 0.65, WPN_SWORD, Color(0.22, 0.74, 0.97, 1.0))

	# 2. Chia đường chạy thành 15 phân đoạn trước Boss Arena (x = 8.5 .. 214.5, tối thiểu ~2 phút/màn)
	var segments: Array[Dictionary] = [
		{"start": 8.5, "end": 21.0},
		{"start": 22.0, "end": 34.5},
		{"start": 35.5, "end": 48.0},
		{"start": 49.0, "end": 61.5},
		{"start": 62.5, "end": 75.0},
		{"start": 76.0, "end": 88.5},
		{"start": 89.5, "end": 102.0},
		{"start": 103.0, "end": 112.0},
		{"start": 118.0, "end": 130.5},
		{"start": 131.5, "end": 144.0},
		{"start": 145.0, "end": 157.5},
		{"start": 158.5, "end": 171.0},
		{"start": 172.0, "end": 184.5},
		{"start": 185.5, "end": 198.0},
		{"start": 199.0, "end": 214.5}
	]

	var pool := _get_chapter_pool(ch_idx, stage_in_ch)
	var prev_piece: int = -1
	var hazard_xs: Array[float] = []

	for seg_i in range(segments.size()):
		var seg := segments[seg_i]
		var s_x: float = seg["start"]
		var e_x: float = seg["end"]
		var piece := _pick_piece(rng, pool, prev_piece, seg_i, stage_in_ch)
		prev_piece = piece
		_build_segment(root, assets, piece, s_x, e_x, ch_idx, stage_in_ch, rng, hazard_xs)

	# 3. Nội dung mở rộng v1.1: 3 Hạc Giấy ẩn, Tường Bìa Nứt, Vật phẩm tạm thời, Địa hình động & Quái khắc chế
	_populate_v11_expansions(root, assets, level_num, ch_idx, is_chase, rng)

	# Ẩn bụi cỏ tiền cảnh nếu nằm che trước hố chông hoặc vũng bùn
	var fg_layer := level_root.get_node_or_null("LayerPlus1_Foreground")
	if fg_layer:
		for child in fg_layer.get_children():
			if child is Sprite3D and child.name.begins_with("FG_Grass"):
				for hx in hazard_xs:
					if absf(child.position.x - hx) < 2.8:
						child.visible = false
						break

	_spawn_coin_line(root, assets, 113.2, 114.6, 3, 1.05)


static func _populate_v11_expansions(
	root: Node3D,
	assets: Dictionary,
	level_num: int,
	ch_idx: int,
	is_chase: bool,
	rng: RandomNumberGenerator
) -> void:
	# A. 3 Hạc Giấy ẩn trải dài toàn màn (nhánh cao đầu màn, sau Tường Bìa Nứt giữa màn, và gần Boss)
	_spawn_crane(root, assets, 34.5, 4.65)
	_spawn_cracked_wall(root, assets, 106.8, 1.5, 1.4)
	_spawn_crane(root, assets, 108.5, 1.35)
	_spawn_cracked_wall(root, assets, 172.5, 1.5, 1.4)
	_spawn_crane(root, assets, 196.5, 4.45)

	# B. 3 Vật phẩm tạm thời trong màn (trải đều quãng đường 215m)
	var p_kinds := ["paper_plane", "gold_magnet", "cardboard_bubble"]
	_spawn_powerup(root, assets, 42.0, 2.35, p_kinds[level_num % 3])
	_spawn_powerup(root, assets, 126.0, 2.45, p_kinds[(level_num + 1) % 3])
	_spawn_powerup(root, assets, 180.0, 2.45, p_kinds[(level_num + 2) % 3])

	# C. Địa hình động: Mái Hiên Lò Xo, Cầu Giấy Mủn, Quạt Gió Đẩy Lên
	_spawn_dynamic_platform(root, assets, DynamicPlatform.Kind.SPRING_AWNING, 24.5, 0.25)
	_spawn_dynamic_platform(root, assets, DynamicPlatform.Kind.CRUMBLE_BRIDGE, 86.0, 2.15)
	_spawn_dynamic_platform(root, assets, DynamicPlatform.Kind.SPRING_AWNING, 138.0, 0.25)
	_spawn_dynamic_platform(root, assets, DynamicPlatform.Kind.CRUMBLE_BRIDGE, 166.0, 2.15)
	if ch_idx >= 1 or is_chase:
		_spawn_dynamic_platform(root, assets, DynamicPlatform.Kind.WIND_FAN, 192.0, 0.25)

	# D. Quái khắc chế v1.1 theo từng Chương (rải đều nửa đầu & nửa sau màn)
	_spawn_wasp(root, assets, 46.0, 3.6)
	_spawn_wasp(root, assets, 142.0, 3.7)
	if ch_idx >= 1 or level_num >= 4:
		_spawn_shield_bearer(root, assets, 72.0)
		_spawn_shield_bearer(root, assets, 160.0)
	if ch_idx >= 2:
		_spawn_slime(root, assets, 96.0)
		_spawn_slime(root, assets, 178.0)
	if ch_idx >= 3:
		_spawn_sniper(root, assets, 150.0, 1.65)
		_spawn_sniper(root, assets, 202.0, 1.65)

	# E. Màn Rượt Đuổi Giữa Chương (Màn 5, 15, 25, 35, 45)
	if is_chase:
		var wave := _spawn_dynamic_platform(root, assets, DynamicPlatform.Kind.CHASE_WAVE, -5.5, 0.0)
		if wave:
			wave.set("chase_speed", 3.6 + float(ch_idx) * 0.25)
		_spawn_dynamic_platform(root, assets, DynamicPlatform.Kind.SPRING_AWNING, 64.0, 0.25)
		_spawn_dynamic_platform(root, assets, DynamicPlatform.Kind.SPRING_AWNING, 118.0, 0.25)
		_spawn_dynamic_platform(root, assets, DynamicPlatform.Kind.SPRING_AWNING, 176.0, 0.25)
		_spawn_coin_line(root, assets, 58.0, 68.0, 8, 2.2)
		_spawn_coin_line(root, assets, 122.0, 132.0, 8, 2.4)
		if rng.randf() >= 0.0:
			_spawn_coin_line(root, assets, 178.0, 188.0, 6, 2.5)


static func _get_chapter_pool(ch_idx: int, stage_in_ch: int) -> Array[int]:
	var pool: Array[int] = []
	match ch_idx:
		0:
			pool = [SetPiece.WALL_HOP, SetPiece.SPIKE_LEAP, SetPiece.PLATFORM_RUN, SetPiece.AMBUSH_CORRIDOR]
			if stage_in_ch >= 3:
				pool.append(SetPiece.MUD_GAUNTLET)
			if stage_in_ch >= 5:
				pool.append(SetPiece.DOUBLE_STAIR)
		1:
			pool = [SetPiece.PLATFORM_RUN, SetPiece.PILLAR_HOP, SetPiece.DOUBLE_STAIR, SetPiece.WALL_THEN_SPIKE, SetPiece.AMBUSH_CORRIDOR]
		2:
			pool = [SetPiece.MUD_GAUNTLET, SetPiece.SPIKE_LEAP, SetPiece.WALL_THEN_SPIKE, SetPiece.PLATFORM_RUN, SetPiece.AMBUSH_CORRIDOR]
		3:
			pool = [SetPiece.PLATFORM_RUN, SetPiece.PILLAR_HOP, SetPiece.WALL_THEN_SPIKE, SetPiece.DOUBLE_STAIR, SetPiece.AMBUSH_CORRIDOR]
		_:
			pool = [SetPiece.DOUBLE_STAIR, SetPiece.PLATFORM_RUN, SetPiece.PILLAR_HOP, SetPiece.WALL_THEN_SPIKE, SetPiece.SPIKE_LEAP, SetPiece.MUD_GAUNTLET, SetPiece.AMBUSH_CORRIDOR]
	return pool


static func _pick_piece(rng: RandomNumberGenerator, pool: Array[int], prev_piece: int, seg_i: int, stage_in_ch: int) -> int:
	if seg_i == 0 and stage_in_ch == 1:
		return SetPiece.WALL_HOP
	for _attempt in range(6):
		var candidate: int = pool[rng.randi_range(0, pool.size() - 1)]
		if candidate != prev_piece:
			return candidate
	return pool[0]


static func _build_segment(
	root: Node3D,
	assets: Dictionary,
	piece: int,
	s_x: float,
	e_x: float,
	ch_idx: int,
	stage_in_ch: int,
	rng: RandomNumberGenerator,
	hazard_xs: Array[float]
) -> void:
	var mid_x := (s_x + e_x) * 0.5
	var width := e_x - s_x
	var hard := (stage_in_ch >= 6 or ch_idx >= 3)

	match piece:
		SetPiece.WALL_HOP:
			var wall_x := s_x + width * 0.28
			_spawn_wall(root, assets, wall_x, 1.4, 1.5, 1)
			_spawn_coin_arc(root, assets, wall_x - 2.1, wall_x + 2.1, 6, 1.85, 3.05)
			var croc_x := s_x + width * 0.74
			_spawn_croc(root, assets, croc_x, minf(2.2, width * 0.22))
			_spawn_coin_line(root, assets, croc_x - 1.6, croc_x + 1.6, 4, 2.25)

		SetPiece.DOUBLE_STAIR:
			var w1_x := s_x + width * 0.28
			var w2_x := s_x + width * 0.58
			_spawn_wall(root, assets, w1_x, 1.4, 1.5, 1)
			_spawn_wall(root, assets, w2_x, 2.7, 1.7, 2)
			_spawn_coin_arc(root, assets, w1_x - 1.4, w2_x + 1.8, 7, 2.35, 4.35)
			if hard:
				_spawn_spider(root, assets, e_x - 1.4, 4.4, 2.6, rng.randf_range(0.0, TAU))
			else:
				_spawn_croc(root, assets, e_x - 1.8, 1.5)

		SetPiece.SPIKE_LEAP:
			_spawn_spikes(root, assets, mid_x)
			hazard_xs.append(mid_x)
			_spawn_coin_arc(root, assets, mid_x - 2.3, mid_x + 2.3, 7, 1.65, 3.05)
			if width >= 10.5:
				if rng.randf() < 0.55:
					_spawn_croc(root, assets, s_x + 1.8, 1.4)
				if hard:
					_spawn_spider(root, assets, e_x - 1.6, 4.3, 2.7, rng.randf_range(0.0, TAU))

		SetPiece.MUD_GAUNTLET:
			var mud_x := mid_x - 0.6
			_spawn_mud(root, assets, mud_x)
			hazard_xs.append(mud_x)
			_spawn_coin_arc(root, assets, mud_x - 2.2, mud_x + 2.2, 7, 1.45, 2.85)
			if hard:
				_spawn_croc(root, assets, e_x - 1.6, 1.4)
			else:
				_spawn_spider(root, assets, e_x - 1.8, 4.2, 2.5, rng.randf_range(0.0, TAU))

		SetPiece.PLATFORM_RUN:
			var pf1_x := s_x + width * 0.30
			var pf2_x := s_x + width * 0.68
			_spawn_platform(root, assets, pf1_x, 1.75, 2.8)
			_spawn_coin_line(root, assets, pf1_x - 1.0, pf1_x + 1.0, 3, 2.55)
			if width >= 10.0:
				_spawn_platform(root, assets, pf2_x, 2.65, 2.8)
				_spawn_coin_line(root, assets, pf2_x - 1.0, pf2_x + 1.0, 3, 3.45)
				_spawn_coin_line(root, assets, pf2_x - 1.0, pf2_x + 1.0, 3, 4.10)
			_spawn_croc(root, assets, mid_x, minf(2.4, width * 0.24))
			if hard:
				_spawn_spider(root, assets, pf2_x + 1.7, 4.7, 2.5, rng.randf_range(0.0, TAU))

		SetPiece.WALL_THEN_SPIKE:
			var wall_x := s_x + 2.0
			var spike_x := s_x + 7.8
			_spawn_wall(root, assets, wall_x, 1.4, 1.5, 1)
			_spawn_coin_arc(root, assets, wall_x - 1.5, wall_x + 1.5, 5, 1.85, 2.95)
			if spike_x + 1.6 <= e_x:
				_spawn_spikes(root, assets, spike_x)
				hazard_xs.append(spike_x)
				_spawn_coin_arc(root, assets, spike_x - 1.9, spike_x + 1.9, 6, 1.65, 2.95)
			else:
				_spawn_croc(root, assets, e_x - 2.0, 1.4)

		SetPiece.PILLAR_HOP:
			var p1_x := s_x + width * 0.28
			var p2_x := s_x + width * 0.72
			_spawn_wall(root, assets, p1_x, 1.4, 1.5, 1)
			_spawn_coin_arc(root, assets, p1_x - 1.5, p2_x + 1.5, 7, 2.35, 3.85)
			if width >= 10.0:
				_spawn_wall(root, assets, p2_x, 2.1, 1.6, 2)
			_spawn_croc(root, assets, mid_x, minf(1.8, width * 0.16))
			if hard:
				_spawn_spider(root, assets, p2_x + 1.7, 4.5, 2.6, rng.randf_range(0.0, TAU))

		SetPiece.AMBUSH_CORRIDOR:
			_spawn_croc(root, assets, s_x + width * 0.32, 1.8)
			_spawn_spider(root, assets, s_x + width * 0.72, 4.3, 2.8, rng.randf_range(0.0, TAU))
			_spawn_coin_line(root, assets, s_x + 1.2, mid_x + 0.6, 4, 2.20)
			_spawn_coin_line(root, assets, s_x + 1.2, mid_x + 0.6, 4, 2.90)


static func _spawn_crane(root: Node3D, assets: Dictionary, x: float, y: float) -> void:
	var crane := Area3D.new()
	crane.set_script(assets["crane_script"])
	crane.position = Vector3(x, y, 0.0)
	root.add_child(crane)


static func _spawn_cracked_wall(root: Node3D, assets: Dictionary, x: float, height: float, width: float) -> void:
	var wall := StaticBody3D.new()
	wall.set_script(assets["cracked_script"])
	wall.position = Vector3(x, height * 0.5, 0.0)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, height, 1.1)
	col.shape = shape
	wall.add_child(col)

	var sp := Sprite3D.new()
	sp.texture = assets["brick"]
	sp.region_enabled = true
	sp.region_rect = Rect2(20, 145, 344, 206)
	sp.pixel_size = width / 340.0
	sp.shaded = true
	sp.modulate = Color(1.25, 0.92, 0.52, 1.0)
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	wall.add_child(sp)

	root.add_child(wall)


static func _spawn_powerup(root: Node3D, assets: Dictionary, x: float, y: float, kind: String) -> void:
	var pu := Area3D.new()
	pu.set_script(assets["powerup_script"])
	pu.set("powerup_kind", kind)
	pu.position = Vector3(x, y, 0.0)
	root.add_child(pu)


static func _spawn_dynamic_platform(root: Node3D, assets: Dictionary, kind: int, x: float, y: float) -> Node3D:
	var node := Node3D.new()
	node.set_script(assets["dyn_script"])
	node.set("kind", kind)
	node.position = Vector3(x, y, 0.0)
	root.add_child(node)
	return node


static func _spawn_shield_bearer(root: Node3D, assets: Dictionary, x: float) -> void:
	var e := CharacterBody3D.new()
	e.set_script(assets["shield_script"])
	e.position = Vector3(x, 0.6, 0.0)
	root.add_child(e)


static func _spawn_wasp(root: Node3D, assets: Dictionary, x: float, y: float) -> void:
	var e := CharacterBody3D.new()
	e.set_script(assets["wasp_script"])
	e.position = Vector3(x, y, 0.0)
	root.add_child(e)


static func _spawn_slime(root: Node3D, assets: Dictionary, x: float) -> void:
	var e := CharacterBody3D.new()
	e.set_script(assets["slime_script"])
	e.position = Vector3(x, 0.5, 0.0)
	root.add_child(e)


static func _spawn_sniper(root: Node3D, assets: Dictionary, x: float, y: float) -> void:
	var e := CharacterBody3D.new()
	e.set_script(assets["sniper_script"])
	e.position = Vector3(x, y, 0.0)
	root.add_child(e)


static func _spawn_wall(root: Node3D, assets: Dictionary, x: float, height: float, width: float, tiers: int) -> void:
	var body := StaticBody3D.new()
	body.position = Vector3(x, height * 0.5, 0.0)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, height, 1.1)
	col.shape = shape
	body.add_child(col)

	var tex: Texture2D = assets["brick"]
	var tier_h := height / float(tiers)
	for i in range(tiers):
		var sp := Sprite3D.new()
		sp.texture = tex
		sp.region_enabled = true
		sp.region_rect = Rect2(20, 145, 344, 206)
		sp.pixel_size = width / 340.0
		sp.shaded = true
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.flip_h = (i % 2 == 1)
		var sprite_h := 206.0 * sp.pixel_size
		sp.scale.y = maxf(1.0, (tier_h / maxf(sprite_h, 0.1)) * 1.06)
		var local_y := -height * 0.5 + tier_h * (float(i) + 0.5) - 0.03
		sp.position = Vector3(0.0, local_y, -0.06 - float(i) * 0.01)
		body.add_child(sp)

	root.add_child(body)


static func _spawn_platform(root: Node3D, assets: Dictionary, x: float, y: float, width: float) -> void:
	var body := StaticBody3D.new()
	body.position = Vector3(x, y, 0.0)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, 0.55, 1.1)
	col.shape = shape
	body.add_child(col)

	var tex: Texture2D = assets["brick"]
	var tiles := maxi(1, int(round(width / 1.4)))
	var tile_w := width / float(tiles)
	for i in range(tiles):
		var sp := Sprite3D.new()
		sp.texture = tex
		sp.region_enabled = true
		sp.region_rect = Rect2(20, 145, 344, 206)
		sp.pixel_size = tile_w / 338.0
		sp.scale.y = 0.65
		sp.shaded = true
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.flip_h = (i % 2 == 1)
		var lx := -width * 0.5 + tile_w * (float(i) + 0.5)
		sp.position = Vector3(lx, 0.0, -0.06)
		body.add_child(sp)

	root.add_child(body)


static func _spawn_spikes(root: Node3D, assets: Dictionary, x: float) -> void:
	var area := Area3D.new()
	area.set_script(assets["hazard_script"])
	area.set("zone_type", 0)
	area.position = Vector3(x, 0.25, 0.0)

	var sp := Sprite3D.new()
	sp.texture = assets["spikes"]
	sp.region_enabled = true
	sp.region_rect = Rect2(10, 190, 364, 152)
	sp.pixel_size = 0.0072
	sp.shaded = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.position = Vector3(0.0, 0.24, 0.08)
	area.add_child(sp)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.9, 0.72, 1.0)
	col.shape = shape
	col.position = Vector3(0.0, 0.14, 0.0)
	area.add_child(col)

	root.add_child(area)


static func _spawn_mud(root: Node3D, assets: Dictionary, x: float) -> void:
	var area := Area3D.new()
	area.set_script(assets["hazard_script"])
	area.set("zone_type", 1)
	area.position = Vector3(x, 0.05, 0.0)

	var sp := Sprite3D.new()
	sp.texture = assets["mud"]
	sp.region_enabled = true
	sp.region_rect = Rect2(14, 198, 356, 154)
	sp.pixel_size = 0.0078
	sp.shaded = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.scale = Vector3(1.0, 0.58, 1.0)
	sp.position = Vector3(0.0, 0.16, 0.24)
	area.add_child(sp)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.4, 0.6, 1.2)
	col.shape = shape
	area.add_child(col)

	root.add_child(area)


static func _spawn_croc(root: Node3D, assets: Dictionary, x: float, patrol_range: float) -> void:
	var croc := CharacterBody3D.new()
	croc.set_script(assets["croc_script"])
	croc.set("patrol_range", patrol_range)
	croc.position = Vector3(x, 0.6, 0.0)

	var asp := AnimatedSprite3D.new()
	asp.name = "AnimatedSprite3D"
	asp.position = Vector3(0.0, 0.67, 0.0)
	asp.pixel_size = 0.0058
	asp.shaded = true
	asp.double_sided = true
	asp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	croc.add_child(asp)

	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	col.position = Vector3(0.0, 0.42, 0.0)
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.4, 0.85, 0.8)
	col.shape = shape
	croc.add_child(col)

	root.add_child(croc)


static func _spawn_spider(root: Node3D, assets: Dictionary, x: float, y: float, drop_dist: float, phase: float) -> void:
	var spider := CharacterBody3D.new()
	spider.set_script(assets["spider_script"])
	spider.set("drop_distance", drop_dist)
	spider.set("phase_offset", phase)
	spider.position = Vector3(x, y, 0.0)

	var asp := AnimatedSprite3D.new()
	asp.name = "AnimatedSprite3D"
	asp.pixel_size = 0.0054
	asp.shaded = true
	asp.double_sided = true
	asp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	spider.add_child(asp)

	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.0, 1.0, 0.8)
	col.shape = shape
	spider.add_child(col)

	root.add_child(spider)


static func _spawn_weapon_pickup(root: Node3D, assets: Dictionary, x: float, y: float, weapon_path: String, tint: Color) -> void:
	var wpn := load(weapon_path) as Resource
	if wpn == null:
		return
	var area := Area3D.new()
	area.set_script(assets["pickup_script"])
	area.set("weapon_data", wpn)
	area.position = Vector3(x, y, 0.0)

	var sp := Sprite3D.new()
	sp.name = "Sprite3D"
	sp.pixel_size = 0.008
	sp.modulate = tint
	sp.texture = assets["coin"]
	area.add_child(sp)

	var col := CollisionShape3D.new()
	col.shape = _make_sphere(0.75)
	area.add_child(col)

	root.add_child(area)


static func _spawn_coin_line(root: Node3D, assets: Dictionary, start_x: float, end_x: float, count: int, y_pos: float) -> void:
	for i in range(count):
		var t := 0.0 if count <= 1 else float(i) / float(count - 1)
		_create_coin(root, assets, Vector3(lerpf(start_x, end_x, t), y_pos, 0.0))


static func _spawn_coin_arc(root: Node3D, assets: Dictionary, start_x: float, end_x: float, count: int, base_y: float, peak_y: float) -> void:
	for i in range(count):
		var t := 0.0 if count <= 1 else float(i) / float(count - 1)
		var arc := 4.0 * t * (1.0 - t)
		var y := lerpf(base_y, peak_y, arc)
		_create_coin(root, assets, Vector3(lerpf(start_x, end_x, t), y, 0.0))


static func _create_coin(root: Node3D, assets: Dictionary, pos: Vector3) -> void:
	var coin := Area3D.new()
	coin.set_script(assets["coin_script"])
	coin.position = pos

	var sp := Sprite3D.new()
	sp.pixel_size = 0.0056
	sp.shaded = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.texture = assets["coin"]
	coin.add_child(sp)

	var col := CollisionShape3D.new()
	col.shape = assets["coin_shape"]
	coin.add_child(col)

	root.add_child(coin)


static func _make_sphere(r: float) -> SphereShape3D:
	var s := SphereShape3D.new()
	s.radius = r
	return s
