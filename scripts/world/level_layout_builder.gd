class_name LevelLayoutBuilder
extends RefCounted

const THEMED_BASE: String = "res://assets/textures/obstacles/themed"
const TEX_COIN: String = "res://assets/textures/coin_paper.svg"

const SCRIPT_HAZARD: String = "res://scripts/world/hazard_zone.gd"
const SCRIPT_COIN: String = "res://scripts/world/coin_3d.gd"
const SCRIPT_CROC: String = "res://scripts/enemies/enemy_crocodile.gd"
const SCRIPT_SPIDER: String = "res://scripts/enemies/enemy_spider.gd"
const SCRIPT_CRANE: String = "res://scripts/world/origami_crane_collectible.gd"
const SCRIPT_CRACKED_WALL: String = "res://scripts/world/cracked_wall.gd"
const SCRIPT_POWERUP: String = "res://scripts/world/temp_powerup.gd"
const SCRIPT_DYN_PLATFORM: String = "res://scripts/world/dynamic_platform.gd"
const SCRIPT_ONE_WAY_PLATFORM: String = "res://scripts/world/one_way_platform.gd"
const SCRIPT_SHIELD_ENEMY: String = "res://scripts/enemies/enemy_shield_bearer.gd"
const SCRIPT_WASP_ENEMY: String = "res://scripts/enemies/enemy_paper_wasp.gd"
const SCRIPT_SLIME_ENEMY: String = "res://scripts/enemies/enemy_paper_slime.gd"
const SCRIPT_SNIPER_ENEMY: String = "res://scripts/enemies/enemy_turret_sniper.gd"

enum SetPiece {
	WALL_HOP,
	DOUBLE_STAIR,
	SPIKE_LEAP,
	MUD_GAUNTLET,
	PLATFORM_RUN,
	PILLAR_HOP,
	WALL_THEN_SPIKE,
	AMBUSH_CORRIDOR,
	# Nhịp địa hình đặc trưng theo từng Chương / Backdrop (tham khảo Paper Mario, Rayman, Hollow Knight, Celeste)
	PARK_BOUNCE_ARC,
	ROOFTOP_AWNING_HOP,
	SLUDGE_CATWALK,
	OVERPASS_TURBINE_RUN,
	TOWER_SPIRE_GAUNTLET
}


static func _load_themed_tex(ch_idx: int, name_key: String) -> Texture2D:
	var ch := clampi(ch_idx + 1, 1, 5)
	var path := "%s/ch%d/%s.png" % [THEMED_BASE, ch, name_key]
	return SpriteHelper25D.load_cached_tex(path)


static func build_level(level_root: Node3D, level_num: int, ch_idx: int) -> void:
	if level_root == null:
		return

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

	# Seed độc nhất theo từng màn giúp toàn bộ 50 màn có phân đoạn, biến thể & vị trí chướng ngại vật không lặp lại
	var rng := RandomNumberGenerator.new()
	rng.seed = int(level_num * 2654435761 + (ch_idx + 1) * 2246822519 + level_num * level_num * 97531)

	var stage_in_ch := ((level_num - 1) % 10) + 1
	var is_chase := GameManager.is_chase_level(level_num)

	var assets := {
		"ch_idx": ch_idx,
		"wall": _load_themed_tex(ch_idx, "wall"),
		"platform": _load_themed_tex(ch_idx, "platform"),
		"support": _load_themed_tex(ch_idx, "support"),
		"support_cable": _load_themed_tex(ch_idx, "support_cable"),
		"spikes": _load_themed_tex(ch_idx, "spikes"),
		"mud": _load_themed_tex(ch_idx, "slow"),
		"coin": SpriteHelper25D.load_cached_tex(TEX_COIN),
		"hazard_script": load(SCRIPT_HAZARD) as Script,
		"coin_script": load(SCRIPT_COIN) as Script,
		"croc_script": load(SCRIPT_CROC) as Script,
		"spider_script": load(SCRIPT_SPIDER) as Script,
		"crane_script": load(SCRIPT_CRANE) as Script,
		"cracked_script": load(SCRIPT_CRACKED_WALL) as Script,
		"powerup_script": load(SCRIPT_POWERUP) as Script,
		"dyn_script": load(SCRIPT_DYN_PLATFORM) as Script,
		"one_way_script": load(SCRIPT_ONE_WAY_PLATFORM) as Script,
		"shield_script": load(SCRIPT_SHIELD_ENEMY) as Script,
		"wasp_script": load(SCRIPT_WASP_ENEMY) as Script,
		"slime_script": load(SCRIPT_SLIME_ENEMY) as Script,
		"sniper_script": load(SCRIPT_SNIPER_ENEMY) as Script,
		"coin_shape": _make_sphere(0.48),
		"spikes_shape": _make_box(Vector3(1.9, 0.72, 1.0)),
		"mud_shape": _make_box(Vector3(2.4, 0.6, 1.2)),
		"croc_shape": _make_box(Vector3(1.4, 0.85, 0.8)),
		"spider_shape": _make_box(Vector3(1.0, 1.0, 0.8)),
		"obstacle_rects": []
	}

	# 1. Khu khởi đầu an toàn (x = 1.5 .. 7.5)
	_spawn_coin_line(root, assets, 1.5, 3.4, 3, 1.0)

	# 2. Sinh các phân đoạn độ rộng ngẫu nhiên trước và sau Checkpoint (x = 8.5..111.5 & 118.5..214.5)
	var segments: Array[Dictionary] = []
	segments.append_array(_build_random_segments(rng, 8.5, 111.5))
	segments.append_array(_build_random_segments(rng, 118.5, 214.5))

	var pool := _get_chapter_pool(ch_idx, stage_in_ch)
	var deck: Array[int] = []
	var recent_pieces: Array[int] = []
	var hazard_xs: Array[float] = []
	var platform_xs: Array[float] = []
	var occupied_xs: Array[float] = []

	for seg_i in range(segments.size()):
		var seg := segments[seg_i]
		var s_x: float = seg["start"]
		var e_x: float = seg["end"]
		var piece := _pick_piece_non_repeating(rng, pool, deck, recent_pieces, seg_i, level_num, ch_idx)
		recent_pieces.append(piece)
		var max_hist := maxi(1, mini(3, pool.size() - 1))
		if recent_pieces.size() > max_hist:
			recent_pieces.pop_front()
		_build_segment(root, assets, piece, s_x, e_x, ch_idx, stage_in_ch, rng, hazard_xs, platform_xs, occupied_xs)

	# 3. Nội dung mở rộng v1.1: Hạc Giấy ẩn, Tường Bìa Nứt, Vật phẩm tạm thời, Địa hình động & Quái (ngẫu nhiên từng màn)
	_populate_v11_expansions(root, assets, level_num, ch_idx, is_chase, rng, hazard_xs, platform_xs, occupied_xs)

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

	# 4. Đảm bảo không có xu hay vật phẩm nào bị chồng lấn (overlap) vào tường, bục, chông, bùn hay địa hình động
	_resolve_pickup_overlaps(root, assets)


static func _build_random_segments(rng: RandomNumberGenerator, start_x: float, end_x: float) -> Array[Dictionary]:
	var segs: Array[Dictionary] = []
	var cur_x := start_x
	while cur_x + 10.5 <= end_x:
		var remaining := end_x - cur_x
		var w := remaining if remaining <= 15.0 else rng.randf_range(10.8, 14.2)
		if remaining - w < 9.8 and remaining > 15.0:
			w = remaining * 0.5 - 0.5
		segs.append({"start": cur_x, "end": cur_x + w})
		cur_x += w + rng.randf_range(0.85, 1.45)
	return segs


static func _find_clear_x(preferred_x: float, blocked_xs: Array[float], min_gap: float, min_x: float, max_x: float) -> float:
	var offsets := [0.0, -1.6, 1.6, -3.2, 3.2, -4.8, 4.8, -6.4, 6.4]
	for off in offsets:
		var cand := clampf(preferred_x + off, min_x, max_x)
		var ok := true
		for bx in blocked_xs:
			if absf(cand - bx) < min_gap:
				ok = false
				break
		if ok:
			return cand
	return clampf(preferred_x, min_x, max_x)


static func _is_clear_of(cand_x: float, list_xs: Array[float], min_gap: float) -> bool:
	for bx in list_xs:
		if absf(cand_x - bx) < min_gap:
			return false
	return true


static func _populate_v11_expansions(
	root: Node3D,
	assets: Dictionary,
	level_num: int,
	ch_idx: int,
	is_chase: bool,
	rng: RandomNumberGenerator,
	hazard_xs: Array[float],
	platform_xs: Array[float],
	occupied_xs: Array[float]
) -> void:
	var all_blocked: Array[float] = []
	all_blocked.append_array(hazard_xs)
	all_blocked.append_array(platform_xs)
	all_blocked.append_array(occupied_xs)

	# A. 3 Hạc Giấy ẩn & 2 Tường Bìa Nứt tại vị trí ngẫu nhiên theo từng màn (không trùng lặp giữa các màn)
	var crane1_x := rng.randf_range(24.0, 52.0)
	_spawn_crane(root, assets, crane1_x, rng.randf_range(4.15, 4.75))

	var cw1_x := _find_clear_x(rng.randf_range(86.0, 107.5), all_blocked, 2.7, 82.0, 109.5)
	_spawn_cracked_wall(root, assets, cw1_x, 1.5, 1.4, ch_idx)
	all_blocked.append(cw1_x)
	_spawn_crane(root, assets, cw1_x + 1.75, rng.randf_range(1.25, 1.65))

	var cw2_x := _find_clear_x(rng.randf_range(154.0, 182.0), all_blocked, 2.7, 150.0, 186.0)
	_spawn_cracked_wall(root, assets, cw2_x, 1.5, 1.4, ch_idx)
	all_blocked.append(cw2_x)
	var crane3_x := rng.randf_range(188.0, 206.0)
	_spawn_crane(root, assets, crane3_x, rng.randf_range(4.15, 4.70))

	# B. 2 Vật phẩm tạm thời hữu ích (Nam Châm Vàng & Bong Bóng Bìa) trải đều ngẫu nhiên từng màn
	var p_kinds: Array[String] = ["gold_magnet", "cardboard_bubble"]
	if rng.randf() < 0.5:
		p_kinds.reverse()
	var pu1_x := _find_clear_x(rng.randf_range(44.0, 82.0), all_blocked, 2.0, 36.0, 92.0)
	var pu2_x := _find_clear_x(rng.randf_range(134.0, 178.0), all_blocked, 2.0, 124.0, 190.0)
	_spawn_powerup(root, assets, pu1_x, rng.randf_range(2.25, 2.75), p_kinds[0])
	_spawn_powerup(root, assets, pu2_x, rng.randf_range(2.25, 2.75), p_kinds[1])

	# C. Địa hình động bổ sung tại các khoảng trống ngẫu nhiên an toàn
	var spring_x := _find_clear_x(rng.randf_range(18.0, 46.0), all_blocked, 2.6, 15.0, 52.0)
	_spawn_dynamic_platform(root, assets, DynamicPlatform.Kind.SPRING_AWNING, spring_x, 0.0, ch_idx)
	all_blocked.append(spring_x)

	var crumble_x := _find_clear_x(rng.randf_range(68.0, 102.0), all_blocked, 3.0, 64.0, 106.0)
	_spawn_dynamic_platform(root, assets, DynamicPlatform.Kind.CRUMBLE_BRIDGE, crumble_x, rng.randf_range(2.0, 2.45), ch_idx)
	all_blocked.append(crumble_x)

	var spring2_x := _find_clear_x(rng.randf_range(124.0, 156.0), all_blocked, 2.6, 121.0, 160.0)
	_spawn_dynamic_platform(root, assets, DynamicPlatform.Kind.SPRING_AWNING, spring2_x, 0.0, ch_idx)
	all_blocked.append(spring2_x)

	if ch_idx >= 1 or is_chase:
		var wind_x := _find_clear_x(rng.randf_range(174.0, 204.0), all_blocked, 2.8, 170.0, 206.0)
		_spawn_dynamic_platform(root, assets, DynamicPlatform.Kind.WIND_FAN, wind_x, 0.0, ch_idx)
		all_blocked.append(wind_x)

	# D. Quái khắc chế theo Chương với tọa độ ngẫu nhiên mỗi màn
	_spawn_wasp(root, assets, rng.randf_range(38.0, 66.0), rng.randf_range(3.35, 3.95))
	_spawn_wasp(root, assets, rng.randf_range(130.0, 162.0), rng.randf_range(3.45, 4.05))
	if ch_idx >= 1 or level_num >= 4:
		_spawn_shield_bearer(root, assets, _find_clear_x(rng.randf_range(64.0, 92.0), hazard_xs, 2.6, 58.0, 98.0))
		_spawn_shield_bearer(root, assets, _find_clear_x(rng.randf_range(148.0, 178.0), hazard_xs, 2.6, 142.0, 184.0))
	if ch_idx >= 2:
		_spawn_slime(root, assets, _find_clear_x(rng.randf_range(84.0, 108.0), hazard_xs, 2.4, 78.0, 110.0))
		_spawn_slime(root, assets, _find_clear_x(rng.randf_range(166.0, 192.0), hazard_xs, 2.4, 160.0, 198.0))
	if ch_idx >= 3:
		_spawn_sniper(root, assets, rng.randf_range(138.0, 166.0), rng.randf_range(1.55, 2.15))
		_spawn_sniper(root, assets, rng.randf_range(188.0, 208.0), rng.randf_range(1.55, 2.15))

	# E. Màn Rượt Đuổi Giữa Chương (Màn 5, 15, 25, 35, 45)
	if is_chase:
		var wave := _spawn_dynamic_platform(root, assets, DynamicPlatform.Kind.CHASE_WAVE, -5.5, 0.0, ch_idx)
		if wave:
			wave.set("chase_speed", 3.6 + float(ch_idx) * 0.25)
		for cx_base: float in [rng.randf_range(54.0, 68.0), rng.randf_range(119.0, 132.0), rng.randf_range(168.0, 184.0)]:
			var sx := _find_clear_x(cx_base, all_blocked, 2.4, cx_base - 4.0, cx_base + 4.0)
			_spawn_dynamic_platform(root, assets, DynamicPlatform.Kind.SPRING_AWNING, sx, 0.0, ch_idx)
			all_blocked.append(sx)
		_spawn_coin_line(root, assets, 58.0, 68.0, 8, 2.2)
		_spawn_coin_line(root, assets, 122.0, 132.0, 8, 2.4)
		_spawn_coin_line(root, assets, 178.0, 188.0, 6, 2.5)


static func _get_chapter_pool(ch_idx: int, stage_in_ch: int) -> Array[int]:
	var pool: Array[int] = []
	match ch_idx:
		0:
			pool = [
				SetPiece.WALL_HOP,
				SetPiece.PARK_BOUNCE_ARC,
				SetPiece.SPIKE_LEAP,
				SetPiece.PLATFORM_RUN,
				SetPiece.AMBUSH_CORRIDOR,
				SetPiece.PILLAR_HOP
			]
			if stage_in_ch >= 2:
				pool.append(SetPiece.MUD_GAUNTLET)
			if stage_in_ch >= 4:
				pool.append(SetPiece.DOUBLE_STAIR)
			if stage_in_ch >= 6:
				pool.append(SetPiece.WALL_THEN_SPIKE)
		1:
			pool = [
				SetPiece.ROOFTOP_AWNING_HOP,
				SetPiece.PLATFORM_RUN,
				SetPiece.PILLAR_HOP,
				SetPiece.DOUBLE_STAIR,
				SetPiece.WALL_THEN_SPIKE,
				SetPiece.SPIKE_LEAP,
				SetPiece.MUD_GAUNTLET,
				SetPiece.AMBUSH_CORRIDOR
			]
		2:
			pool = [
				SetPiece.SLUDGE_CATWALK,
				SetPiece.MUD_GAUNTLET,
				SetPiece.SPIKE_LEAP,
				SetPiece.WALL_THEN_SPIKE,
				SetPiece.PLATFORM_RUN,
				SetPiece.PILLAR_HOP,
				SetPiece.DOUBLE_STAIR,
				SetPiece.AMBUSH_CORRIDOR
			]
		3:
			pool = [
				SetPiece.OVERPASS_TURBINE_RUN,
				SetPiece.PLATFORM_RUN,
				SetPiece.PILLAR_HOP,
				SetPiece.WALL_THEN_SPIKE,
				SetPiece.DOUBLE_STAIR,
				SetPiece.SPIKE_LEAP,
				SetPiece.MUD_GAUNTLET,
				SetPiece.AMBUSH_CORRIDOR
			]
		_:
			pool = [
				SetPiece.TOWER_SPIRE_GAUNTLET,
				SetPiece.DOUBLE_STAIR,
				SetPiece.PLATFORM_RUN,
				SetPiece.PILLAR_HOP,
				SetPiece.WALL_THEN_SPIKE,
				SetPiece.SPIKE_LEAP,
				SetPiece.MUD_GAUNTLET,
				SetPiece.OVERPASS_TURBINE_RUN,
				SetPiece.AMBUSH_CORRIDOR
			]
	return pool


static func _refill_deck(rng: RandomNumberGenerator, pool: Array[int], deck: Array[int]) -> void:
	deck.clear()
	for p in pool:
		deck.append(p)
	# Fisher-Yates shuffle
	for i in range(deck.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := deck[i]
		deck[i] = deck[j]
		deck[j] = tmp


static func _pick_piece_non_repeating(
	rng: RandomNumberGenerator,
	pool: Array[int],
	deck: Array[int],
	recent_pieces: Array[int],
	seg_i: int,
	level_num: int,
	ch_idx: int
) -> int:
	if seg_i == 0:
		# Xoay vòng tổ hợp mở màn theo số màn chơi để các màn liên tiếp không mở đầu giống nhau
		var start_idx := (level_num - 1 + ch_idx * 2) % pool.size()
		return pool[start_idx]

	if deck.is_empty():
		_refill_deck(rng, pool, deck)

	# Ưu tiên rút lá bài chưa xuất hiện trong 3 phân đoạn gần nhất
	for i in range(deck.size()):
		var cand: int = deck[i]
		if not (cand in recent_pieces):
			deck.remove_at(i)
			return cand

	# Nếu các lá còn lại đều trùng lịch sử gần, nạp lại bộ bài mới và chọn lá khác hẳn đoạn trước
	_refill_deck(rng, pool, deck)
	for i in range(deck.size()):
		var cand: int = deck[i]
		if not (cand in recent_pieces):
			deck.remove_at(i)
			return cand
	return deck.pop_back()


static func _build_segment(
	root: Node3D,
	assets: Dictionary,
	piece: int,
	s_x: float,
	e_x: float,
	ch_idx: int,
	stage_in_ch: int,
	rng: RandomNumberGenerator,
	hazard_xs: Array[float],
	platform_xs: Array[float],
	occupied_xs: Array[float]
) -> void:
	var mid_x := (s_x + e_x) * 0.5
	var width := e_x - s_x
	var hard := (stage_in_ch >= 6 or ch_idx >= 3)
	var mirror := rng.randf() < 0.5

	match piece:
		SetPiece.WALL_HOP:
			var wall_x := (s_x + width * rng.randf_range(0.24, 0.36)) if not mirror else (s_x + width * rng.randf_range(0.62, 0.74))
			var wall_h := rng.randf_range(1.25, 1.65)
			var wall_w := rng.randf_range(1.38, 1.72)
			_spawn_wall(root, assets, wall_x, wall_h, wall_w, 1)
			occupied_xs.append(wall_x)
			_spawn_coin_arc(root, assets, wall_x - 2.0, wall_x + 2.0, 6, wall_h + 0.55, wall_h + 1.65)
			var croc_x := (s_x + width * 0.74) if not mirror else (s_x + width * 0.28)
			_spawn_croc(root, assets, croc_x, minf(2.2, width * 0.20))
			_spawn_coin_line(root, assets, croc_x - 1.5, croc_x + 1.5, 4, 2.25)

		SetPiece.DOUBLE_STAIR:
			var w1_x := s_x + width * rng.randf_range(0.24, 0.33)
			var w2_x := s_x + width * rng.randf_range(0.54, 0.64)
			var h1 := rng.randf_range(1.25, 1.55)
			var h2 := rng.randf_range(2.25, 2.75)
			if mirror:
				_spawn_wall(root, assets, w1_x, h2, 1.65, 2)
				_spawn_wall(root, assets, w2_x, h1, 1.5, 1)
			else:
				_spawn_wall(root, assets, w1_x, h1, 1.5, 1)
				_spawn_wall(root, assets, w2_x, h2, 1.65, 2)
			occupied_xs.append(w1_x)
			occupied_xs.append(w2_x)
			_spawn_coin_arc(root, assets, w1_x - 1.3, w2_x + 1.7, 7, 2.35, 4.35)
			if hard:
				_spawn_spider(root, assets, e_x - 1.5, 4.4, 2.6, rng.randf_range(0.0, TAU))
			else:
				_spawn_croc(root, assets, e_x - 1.8, 1.45)

		SetPiece.SPIKE_LEAP:
			var spk_x := clampf(mid_x + rng.randf_range(-1.4, 1.4), s_x + 2.4, e_x - 2.4)
			if _is_clear_of(spk_x, platform_xs, 2.7):
				_spawn_spikes(root, assets, spk_x)
				hazard_xs.append(spk_x)
				occupied_xs.append(spk_x)
				_spawn_coin_arc(root, assets, spk_x - 2.2, spk_x + 2.2, 7, 1.65, 3.05)
			else:
				_spawn_wall(root, assets, spk_x, 1.45, 1.5, 1)
				occupied_xs.append(spk_x)
			if width >= 10.5:
				if rng.randf() < 0.55:
					_spawn_croc(root, assets, s_x + 1.7, 1.3)
				if hard:
					_spawn_spider(root, assets, e_x - 1.5, 4.3, 2.7, rng.randf_range(0.0, TAU))

		SetPiece.MUD_GAUNTLET:
			var mud_x := clampf(mid_x + rng.randf_range(-1.3, 1.1), s_x + 2.6, e_x - 2.6)
			if _is_clear_of(mud_x, platform_xs, 2.7):
				_spawn_mud(root, assets, mud_x)
				hazard_xs.append(mud_x)
				occupied_xs.append(mud_x)
				_spawn_coin_arc(root, assets, mud_x - 2.1, mud_x + 2.1, 7, 1.45, 2.85)
			else:
				_spawn_wall(root, assets, mud_x, 1.35, 1.5, 1)
				occupied_xs.append(mud_x)
			if hard:
				_spawn_croc(root, assets, e_x - 1.6, 1.35)
			else:
				_spawn_spider(root, assets, e_x - 1.7, 4.2, 2.5, rng.randf_range(0.0, TAU))

		SetPiece.PLATFORM_RUN:
			var pf1_x := s_x + width * rng.randf_range(0.27, 0.34)
			var pf2_x := s_x + width * rng.randf_range(0.64, 0.72)
			var y1 := rng.randf_range(1.65, 2.05)
			var y2 := rng.randf_range(2.45, 2.90)
			if mirror:
				var tmp_y := y1
				y1 = y2
				y2 = tmp_y
			var w1 := rng.randf_range(2.55, 3.15)
			var w2 := rng.randf_range(2.55, 3.15)
			if _is_clear_of(pf1_x, hazard_xs, 2.7):
				_spawn_platform(root, assets, pf1_x, y1, w1)
				platform_xs.append(pf1_x)
				occupied_xs.append(pf1_x)
				_spawn_coin_line(root, assets, pf1_x - 0.9, pf1_x + 0.9, 3, y1 + 0.85)
			if width >= 10.2 and _is_clear_of(pf2_x, hazard_xs, 2.7):
				_spawn_platform(root, assets, pf2_x, y2, w2)
				platform_xs.append(pf2_x)
				occupied_xs.append(pf2_x)
				_spawn_coin_line(root, assets, pf2_x - 0.9, pf2_x + 0.9, 3, y2 + 0.85)
			_spawn_croc(root, assets, mid_x, minf(2.3, width * 0.22))
			if hard:
				_spawn_spider(root, assets, pf2_x + 1.5, 4.7, 2.5, rng.randf_range(0.0, TAU))

		SetPiece.WALL_THEN_SPIKE:
			var wall_x := (s_x + rng.randf_range(1.9, 2.8)) if not mirror else (e_x - rng.randf_range(1.9, 2.8))
			var spike_x := (s_x + rng.randf_range(7.0, 8.4)) if not mirror else (s_x + rng.randf_range(2.4, 3.6))
			_spawn_wall(root, assets, wall_x, rng.randf_range(1.3, 1.65), 1.5, 1)
			occupied_xs.append(wall_x)
			_spawn_coin_arc(root, assets, wall_x - 1.5, wall_x + 1.5, 5, 1.85, 2.95)
			if spike_x >= s_x + 1.8 and spike_x + 1.6 <= e_x and absf(spike_x - wall_x) >= 3.2 and _is_clear_of(spike_x, platform_xs, 2.7):
				_spawn_spikes(root, assets, spike_x)
				hazard_xs.append(spike_x)
				occupied_xs.append(spike_x)
				_spawn_coin_arc(root, assets, spike_x - 1.9, spike_x + 1.9, 6, 1.65, 2.95)
			else:
				_spawn_croc(root, assets, mid_x, 1.4)

		SetPiece.PILLAR_HOP:
			var p1_x := s_x + width * rng.randf_range(0.24, 0.33)
			var p2_x := s_x + width * rng.randf_range(0.66, 0.76)
			var h1 := rng.randf_range(1.3, 1.65)
			var h2 := rng.randf_range(1.95, 2.45)
			_spawn_wall(root, assets, p1_x, h2 if mirror else h1, 1.5, 2 if mirror else 1)
			occupied_xs.append(p1_x)
			_spawn_coin_arc(root, assets, p1_x - 1.4, p2_x + 1.4, 7, 2.35, 3.85)
			if width >= 10.0:
				_spawn_wall(root, assets, p2_x, h1 if mirror else h2, 1.55, 1 if mirror else 2)
				occupied_xs.append(p2_x)
			_spawn_croc(root, assets, mid_x, minf(1.8, width * 0.16))
			if hard:
				_spawn_spider(root, assets, p2_x + 1.5, 4.5, 2.6, rng.randf_range(0.0, TAU))

		SetPiece.AMBUSH_CORRIDOR:
			var c_x := s_x + width * rng.randf_range(0.26, 0.38)
			var sp_x := s_x + width * rng.randf_range(0.64, 0.78)
			_spawn_croc(root, assets, c_x, rng.randf_range(1.5, 2.2))
			_spawn_spider(root, assets, sp_x, rng.randf_range(4.1, 4.6), 2.7, rng.randf_range(0.0, TAU))
			_spawn_coin_line(root, assets, s_x + 1.3, mid_x + 0.8, 4, 2.15)
			_spawn_coin_line(root, assets, s_x + 1.3, mid_x + 0.8, 4, 2.85)

		SetPiece.PARK_BOUNCE_ARC:
			var spring_x := (s_x + rng.randf_range(1.9, 2.8)) if not mirror else (s_x + width * 0.30)
			var pf_x := s_x + width * rng.randf_range(0.56, 0.68)
			var pf_y := rng.randf_range(2.45, 2.90)
			_spawn_dynamic_platform(root, assets, DynamicPlatform.Kind.SPRING_AWNING, spring_x, 0.0, ch_idx)
			occupied_xs.append(spring_x)
			if _is_clear_of(pf_x, hazard_xs, 2.7):
				_spawn_platform(root, assets, pf_x, pf_y, rng.randf_range(2.7, 3.2))
				platform_xs.append(pf_x)
				occupied_xs.append(pf_x)
			_spawn_coin_arc(root, assets, spring_x + 0.4, pf_x + 0.6, 6, pf_y + 0.72, pf_y + 1.55)
			_spawn_croc(root, assets, e_x - 1.9, 1.4)

		SetPiece.ROOFTOP_AWNING_HOP:
			var awning_x := s_x + rng.randf_range(1.8, 2.5)
			var balc_x := s_x + width * rng.randf_range(0.45, 0.54)
			var parapet_x := e_x - rng.randf_range(1.9, 2.5)
			var balc_y := rng.randf_range(2.35, 2.80)
			_spawn_dynamic_platform(root, assets, DynamicPlatform.Kind.SPRING_AWNING, awning_x, 0.0, ch_idx)
			occupied_xs.append(awning_x)
			if _is_clear_of(balc_x, hazard_xs, 2.7):
				_spawn_platform(root, assets, balc_x, balc_y, rng.randf_range(2.7, 3.15))
				platform_xs.append(balc_x)
				occupied_xs.append(balc_x)
			_spawn_wall(root, assets, parapet_x, rng.randf_range(1.4, 1.75), 1.5, 1)
			occupied_xs.append(parapet_x)
			_spawn_coin_arc(root, assets, awning_x + 0.4, balc_x + 1.1, 6, balc_y + 0.72, balc_y + 1.55)
			_spawn_spider(root, assets, mid_x + 0.8, 4.6, 2.3, rng.randf_range(0.0, TAU))

		SetPiece.SLUDGE_CATWALK:
			var sludge_x := (s_x + rng.randf_range(2.2, 2.8)) if not mirror else (e_x - rng.randf_range(2.3, 2.9))
			var catwalk_x := (s_x + width * rng.randf_range(0.64, 0.72)) if not mirror else (s_x + width * rng.randf_range(0.28, 0.36))
			if _is_clear_of(sludge_x, platform_xs, 2.7):
				_spawn_mud(root, assets, sludge_x)
				hazard_xs.append(sludge_x)
				occupied_xs.append(sludge_x)
				_spawn_coin_arc(root, assets, sludge_x - 1.7, sludge_x + 1.7, 5, 1.45, 2.7)
			if absf(catwalk_x - sludge_x) >= 3.2 and _is_clear_of(catwalk_x, hazard_xs, 2.7):
				var cw_y := rng.randf_range(1.85, 2.30)
				_spawn_platform(root, assets, catwalk_x, cw_y, rng.randf_range(2.6, 3.1))
				platform_xs.append(catwalk_x)
				occupied_xs.append(catwalk_x)
				_spawn_coin_line(root, assets, catwalk_x - 0.95, catwalk_x + 0.95, 3, cw_y + 0.85)
			if width >= 11.8:
				var br_x := (e_x - 1.6) if not mirror else (s_x + 1.7)
				if _is_clear_of(br_x, hazard_xs, 2.8):
					_spawn_dynamic_platform(root, assets, DynamicPlatform.Kind.CRUMBLE_BRIDGE, br_x, rng.randf_range(2.35, 2.70), ch_idx)
			_spawn_croc(root, assets, catwalk_x, 1.35)

		SetPiece.OVERPASS_TURBINE_RUN:
			var fan_x := s_x + rng.randf_range(1.9, 2.6)
			var girder_x := s_x + width * rng.randf_range(0.50, 0.60)
			var barrier_x := e_x - rng.randf_range(1.8, 2.4)
			var girder_y := rng.randf_range(2.55, 2.98)
			_spawn_dynamic_platform(root, assets, DynamicPlatform.Kind.WIND_FAN, fan_x, 0.0, ch_idx)
			occupied_xs.append(fan_x)
			if _is_clear_of(girder_x, hazard_xs, 2.7):
				_spawn_platform(root, assets, girder_x, girder_y, rng.randf_range(2.8, 3.25))
				platform_xs.append(girder_x)
				occupied_xs.append(girder_x)
				_spawn_coin_line(root, assets, girder_x - 1.0, girder_x + 1.0, 4, girder_y + 0.85)
			_spawn_wall(root, assets, barrier_x, rng.randf_range(1.35, 1.70), 1.6, 1)
			occupied_xs.append(barrier_x)
			if hard:
				_spawn_spider(root, assets, girder_x + 1.6, 4.9, 2.5, rng.randf_range(0.0, TAU))
			else:
				_spawn_croc(root, assets, mid_x, 1.45)

		SetPiece.TOWER_SPIRE_GAUNTLET:
			var pillar_x := (s_x + rng.randf_range(1.8, 2.5)) if not mirror else (e_x - rng.randf_range(1.9, 2.5))
			var spear_x := s_x + width * rng.randf_range(0.48, 0.58)
			_spawn_wall(root, assets, pillar_x, rng.randf_range(1.45, 1.85), 1.55, 1)
			occupied_xs.append(pillar_x)
			_spawn_coin_arc(root, assets, pillar_x - 1.2, pillar_x + 1.5, 5, 2.1, 3.3)
			if absf(spear_x - pillar_x) >= 2.8 and spear_x + 2.2 <= e_x and _is_clear_of(spear_x, platform_xs, 2.7):
				_spawn_spikes(root, assets, spear_x)
				hazard_xs.append(spear_x)
				occupied_xs.append(spear_x)
				_spawn_coin_arc(root, assets, spear_x - 1.7, spear_x + 1.7, 6, 1.75, 3.15)
				var cb_x := (e_x - 1.5) if not mirror else (s_x + 1.8)
				if absf(cb_x - spear_x) >= 2.8:
					_spawn_dynamic_platform(root, assets, DynamicPlatform.Kind.CRUMBLE_BRIDGE, cb_x, rng.randf_range(2.25, 2.65), ch_idx)
			else:
				_spawn_croc(root, assets, mid_x, 1.4)


static func _register_obstacle_rect(assets: Dictionary, cx: float, cy: float, w: float, h: float) -> void:
	var rects: Array = assets["obstacle_rects"]
	rects.append(Rect2(cx - w * 0.5, cy - h * 0.5, w, h))


static func _resolve_pickup_overlaps(root: Node3D, assets: Dictionary) -> void:
	var rects: Array = assets["obstacle_rects"]
	if rects.is_empty():
		return
	var crane_script: Script = assets["crane_script"]
	for child in root.get_children():
		if not (child is Area3D):
			continue
		var is_coin: bool = ("value" in child)
		var is_powerup: bool = ("powerup_kind" in child)
		var is_crane: bool = (child.get_script() == crane_script)
		if not (is_coin or is_powerup or is_crane):
			continue
		var margin := 0.48 if is_coin else 0.56
		var pos: Vector3 = child.position
		for _iter in range(6):
			var shifted := false
			for r_var in rects:
				var r: Rect2 = r_var
				var expanded := r.grow(margin)
				if expanded.has_point(Vector2(pos.x, pos.y)):
					pos.y = maxf(pos.y, r.end.y + margin + 0.14)
					shifted = true
			if not shifted:
				break
		child.position = pos


static func _spawn_crane(root: Node3D, assets: Dictionary, x: float, y: float) -> void:
	var crane := Area3D.new()
	crane.set_script(assets["crane_script"])
	crane.position = Vector3(x, y, 0.0)
	root.add_child(crane)


static func _spawn_cracked_wall(root: Node3D, assets: Dictionary, x: float, height: float, width: float, ch_idx: int) -> void:
	var wall := StaticBody3D.new()
	wall.set_script(assets["cracked_script"])
	wall.set("chapter_index", ch_idx)
	wall.position = Vector3(x, height * 0.5, 0.0)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, height, 1.1)
	col.shape = shape
	wall.add_child(col)

	root.add_child(wall)
	_register_obstacle_rect(assets, x, height * 0.5, width, height)


static func _spawn_powerup(root: Node3D, assets: Dictionary, x: float, y: float, kind: String) -> void:
	var pu := Area3D.new()
	pu.set_script(assets["powerup_script"])
	pu.set("powerup_kind", kind)
	pu.position = Vector3(x, y, 0.0)
	root.add_child(pu)


static func _spawn_dynamic_platform(root: Node3D, assets: Dictionary, kind: int, x: float, y: float, ch_idx: int) -> Node3D:
	var node := Node3D.new()
	node.set_script(assets["dyn_script"])
	node.set("kind", kind)
	node.set("chapter_index", ch_idx)
	node.position = Vector3(x, y, 0.0)
	root.add_child(node)
	match kind:
		DynamicPlatform.Kind.SPRING_AWNING:
			_register_obstacle_rect(assets, x, y + 0.42, 1.95, 0.85)
		DynamicPlatform.Kind.CRUMBLE_BRIDGE:
			_register_obstacle_rect(assets, x, y, 2.5, 0.46)
		DynamicPlatform.Kind.WIND_FAN:
			_register_obstacle_rect(assets, x, y + 0.55, 1.75, 1.1)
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

	var tex: Texture2D = assets["wall"]
	var ch_idx: int = int(assets.get("ch_idx", 0))
	var tex_w := float(tex.get_width()) if tex else 384.0
	var tex_h := float(tex.get_height()) if tex else 384.0
	var content_w := maxf(tex_w - 20.0, 1.0)
	var content_h := maxf(tex_h - 20.0, 1.0)
	var tier_h := height / float(tiers)

	for i in range(tiers):
		var sp := Sprite3D.new()
		sp.texture = tex
		sp.pixel_size = (width * 1.04) / content_w
		sp.shaded = true
		sp.double_sided = true
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sp.visibility_range_end = 30.0
		sp.flip_h = (i % 2 == 1) and (ch_idx != 0)
		var sprite_h := content_h * sp.pixel_size
		sp.scale.y = maxf(0.72, (tier_h / maxf(sprite_h, 0.1)) * 1.08)
		var local_y := -height * 0.5 + tier_h * (float(i) + 0.5) - 0.02
		sp.position = Vector3(0.0, local_y, -0.05 - float(i) * 0.01)
		body.add_child(sp)

	root.add_child(body)
	_register_obstacle_rect(assets, x, height * 0.5, width, height)


static func _spawn_platform(root: Node3D, assets: Dictionary, x: float, y: float, width: float) -> void:
	var body := StaticBody3D.new()
	body.set_script(assets["one_way_script"])
	body.set("half_height", 0.22)
	body.position = Vector3(x, y, 0.0)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, 0.44, 1.1)
	col.shape = shape
	body.add_child(col)

	var tex: Texture2D = assets["platform"]
	var tex_w := float(tex.get_width()) if tex else 512.0
	var content_w := maxf(tex_w - 20.0, 1.0)

	var sp := Sprite3D.new()
	sp.texture = tex
	sp.pixel_size = (width * 1.06) / content_w
	sp.shaded = true
	sp.double_sided = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sp.visibility_range_end = 30.0
	sp.position = Vector3(0.0, -0.06, -0.04)
	body.add_child(sp)

	# Kết cấu đỡ hợp lý theo bối cảnh (nằm lớp hậu cảnh z=-0.34, không cản đường chạy bên dưới)
	var ch_idx: int = int(assets.get("ch_idx", 0))
	var hang_from_ceiling := (ch_idx == 2 or ch_idx == 4 or (ch_idx == 3 and y >= 2.45))
	var sup_tex: Texture2D = assets.get("support_cable") as Texture2D if (ch_idx == 3 and hang_from_ceiling and assets.get("support_cable") != null) else assets.get("support") as Texture2D
	if sup_tex:
		var sup_off := maxf(0.55, width * 0.36)
		for side: float in [-1.0, 1.0]:
			var lx: float = side * sup_off
			if not hang_from_ceiling:
				var sup_h := maxf(0.65, y - 0.12)
				var post := Sprite3D.new()
				post.texture = sup_tex
				post.pixel_size = 0.0050
				post.scale.y = sup_h / (374.0 * post.pixel_size)
				post.shaded = true
				post.double_sided = true
				post.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
				post.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
				post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				post.visibility_range_end = 30.0
				post.modulate = Color(0.92, 0.90, 0.90, 1.0)
				post.position = Vector3(lx, -y + sup_h * 0.5, -0.34)
				body.add_child(post)
			else:
				var seg_h := 2.75
				for seg_i in range(2):
					var chain := Sprite3D.new()
					chain.texture = sup_tex
					chain.pixel_size = 0.0044
					chain.scale.y = seg_h / (372.0 * chain.pixel_size)
					chain.shaded = true
					chain.double_sided = true
					chain.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
					chain.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
					chain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					chain.visibility_range_end = 30.0
					chain.modulate = Color(0.94, 0.93, 0.95, 1.0)
					chain.position = Vector3(lx, 0.10 + seg_h * (float(seg_i) + 0.5), -0.30)
					body.add_child(chain)

	root.add_child(body)
	_register_obstacle_rect(assets, x, y, width, 0.44)


static func _spawn_spikes(root: Node3D, assets: Dictionary, x: float) -> void:
	var area := Area3D.new()
	area.set_script(assets["hazard_script"])
	area.set("zone_type", 0)
	area.position = Vector3(x, 0.25, 0.0)

	var tex: Texture2D = assets["spikes"]
	var tex_w := float(tex.get_width()) if tex else 512.0
	var sp := Sprite3D.new()
	sp.texture = tex
	sp.pixel_size = 2.28 / maxf(tex_w - 20.0, 1.0)
	sp.shaded = true
	sp.double_sided = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sp.visibility_range_end = 28.0
	sp.position = Vector3(0.0, 0.30, 0.08)
	area.add_child(sp)

	var col := CollisionShape3D.new()
	col.shape = assets["spikes_shape"]
	col.position = Vector3(0.0, 0.14, 0.0)
	area.add_child(col)

	root.add_child(area)
	_register_obstacle_rect(assets, x, 0.42, 2.0, 0.84)


static func _spawn_mud(root: Node3D, assets: Dictionary, x: float) -> void:
	var area := Area3D.new()
	area.set_script(assets["hazard_script"])
	area.set("zone_type", 1)
	area.position = Vector3(x, 0.05, 0.0)

	var tex: Texture2D = assets["mud"]
	var tex_w := float(tex.get_width()) if tex else 512.0
	var sp := Sprite3D.new()
	sp.texture = tex
	sp.pixel_size = 2.72 / maxf(tex_w - 20.0, 1.0)
	sp.shaded = true
	sp.double_sided = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sp.visibility_range_end = 28.0
	sp.scale = Vector3(1.0, 0.72, 1.0)
	sp.position = Vector3(0.0, 0.34, 0.22)
	area.add_child(sp)

	var col := CollisionShape3D.new()
	col.shape = assets["mud_shape"]
	area.add_child(col)

	root.add_child(area)
	_register_obstacle_rect(assets, x, 0.25, 2.5, 0.55)


static func _spawn_croc(root: Node3D, assets: Dictionary, x: float, patrol_range: float) -> void:
	var croc := CharacterBody3D.new()
	croc.set_script(assets["croc_script"])
	croc.set("patrol_range", patrol_range)
	croc.position = Vector3(x, 0.05, 0.0)

	var asp := AnimatedSprite3D.new()
	asp.name = "AnimatedSprite3D"
	asp.position = Vector3(0.0, 0.67, 0.0)
	asp.pixel_size = 0.0058
	asp.shaded = true
	asp.double_sided = true
	asp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	asp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	asp.visibility_range_end = 30.0
	croc.add_child(asp)

	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	col.position = Vector3(0.0, 0.42, 0.0)
	col.shape = assets["croc_shape"]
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
	asp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	asp.visibility_range_end = 30.0
	spider.add_child(asp)

	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	col.shape = assets["spider_shape"]
	spider.add_child(col)

	root.add_child(spider)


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
	sp.name = "Sprite3D"
	sp.pixel_size = 0.0056
	sp.shaded = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sp.visibility_range_end = 26.0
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


static func _make_box(sz: Vector3) -> BoxShape3D:
	var b := BoxShape3D.new()
	b.size = sz
	return b
