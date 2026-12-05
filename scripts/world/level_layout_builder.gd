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

const WPN_SWORD: String = "res://resources/weapons/sword.tres"
const WPN_SHURIKEN: String = "res://resources/weapons/shuriken.tres"
const WPN_BOMB: String = "res://resources/weapons/bomb.tres"

# Tên các node tĩnh mặc định trong level_01_park.tscn sẽ được thay bằng bố cục động theo từng màn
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

	# Xóa các vật cản/quái tĩnh mặc định để dựng bố cục riêng cho từng màn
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

	var rng := RandomNumberGenerator.new()
	rng.seed = int(level_num * 7919 + (ch_idx + 1) * 104729)

	var stage_in_ch := ((level_num - 1) % 10) + 1 # 1..10
	var is_major_boss := (stage_in_ch == 10)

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
		"coin_shape": _make_sphere(0.48)
	}

	# 1. Khu khởi đầu an toàn (x = 1.5 .. 7.5): xu mở màn + chỉ giữ PickupSword miễn phí ở đầu Màn 1 nếu chưa mở khóa
	_spawn_coin_line(root, assets, 1.5, 3.4, 3, 1.0)
	if level_num == 1 and not GameManager.is_weapon_unlocked("sword"):
		_spawn_weapon_pickup(root, assets, 4.8, 0.65, WPN_SWORD, Color(0.22, 0.74, 0.97, 1.0))

	# 2. Chia đường chạy thành 5 phân đoạn trước Boss Arena (x = 8.5 .. 74.5)
	# CheckpointLamp cố định ở x = 59 nên chừa khoảng thở an toàn x = 56.5 .. 61.5
	var segments: Array[Dictionary] = [
		{"start": 8.5, "end": 20.5},
		{"start": 21.5, "end": 33.5},
		{"start": 34.5, "end": 46.5},
		{"start": 47.5, "end": 56.0},
		{"start": 62.0, "end": 74.5}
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

	# Ẩn bụi cỏ tiền cảnh nếu nằm che trước hố chông hoặc vũng bùn
	var fg_layer := level_root.get_node_or_null("LayerPlus1_Foreground")
	if fg_layer:
		for child in fg_layer.get_children():
			if child is Sprite3D and child.name.begins_with("FG_Grass"):
				for hx in hazard_xs:
					if absf(child.position.x - hx) < 2.8:
						child.visible = false
						break

	# Hàng xu dẫn vào Checkpoint & Boss Arena (không còn rải vũ khí giữa đường; mua & lắp trong Shop)
	_spawn_coin_line(root, assets, 57.2, 58.6, 3, 1.05)


static func _get_chapter_pool(ch_idx: int, stage_in_ch: int) -> Array[int]:
	var pool: Array[int] = []
	match ch_idx:
		0: # Ch.1 Công viên: nhẹ nhàng, nhảy tường + chông thưa + bục lơ lửng thoáng
			pool = [SetPiece.WALL_HOP, SetPiece.SPIKE_LEAP, SetPiece.PLATFORM_RUN, SetPiece.AMBUSH_CORRIDOR]
			if stage_in_ch >= 3:
				pool.append(SetPiece.MUD_GAUNTLET)
			if stage_in_ch >= 5:
				pool.append(SetPiece.DOUBLE_STAIR)
		1: # Ch.2 Phố cổ: chuỗi bục mái hiên + trụ gạch + tường bậc thang + nhện mái nhà
			pool = [SetPiece.PLATFORM_RUN, SetPiece.PILLAR_HOP, SetPiece.DOUBLE_STAIR, SetPiece.WALL_THEN_SPIKE, SetPiece.AMBUSH_CORRIDOR]
		2: # Ch.3 Cống ngầm: đầm lầy bùn + chông + tường cách chông + bục lơ lửng trên đất sạch
			pool = [SetPiece.MUD_GAUNTLET, SetPiece.SPIKE_LEAP, SetPiece.WALL_THEN_SPIKE, SetPiece.PLATFORM_RUN, SetPiece.AMBUSH_CORRIDOR]
		3: # Ch.4 Cầu vượt Đêm Neon: chuỗi bục cao tầng + trụ gạch + tường cách chông + không chiến
			pool = [SetPiece.PLATFORM_RUN, SetPiece.PILLAR_HOP, SetPiece.WALL_THEN_SPIKE, SetPiece.DOUBLE_STAIR, SetPiece.AMBUSH_CORRIDOR]
		_: # Ch.5 Tháp Trung tâm: tổng hợp tất cả (gạch & chông luôn tách cột, có khoảng cách)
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
			# Bục gạch lơ lửng kiểu Mario — chỉ đặt trên mặt đất sạch, tuyệt đối không chung cột với chông/bùn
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
			# Hết tường gạch rồi mới đến chông, luôn có khoảng cách chạy đà/tiếp đất an toàn (~5m) ở giữa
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
			# Hai trụ gạch đứng vững trên mặt đất (không lơ lửng, không che chông)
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
			# Hai hàng xu trên cao tách khỏi quái
			_spawn_coin_line(root, assets, s_x + 1.2, mid_x + 0.6, 4, 2.20)
			_spawn_coin_line(root, assets, s_x + 1.2, mid_x + 0.6, 4, 2.90)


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
