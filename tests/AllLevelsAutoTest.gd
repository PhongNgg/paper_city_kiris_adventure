extends Node

const LEVEL_SCENE_PATH: String = "res://scenes/levels/level_01_park.tscn"
const COMBAT_CHECK_LEVELS: Array[int] = [1, 10, 20, 30, 40, 50]

@onready var scene_host: Node = $SceneHost
@onready var report_label: Label = $ReportLayer/Panel/Scroll/ReportLabel

var _lines: Array[String] = []
var _passed_levels: int = 0
var _failed_levels: int = 0
var _failures: Array[String] = []
var _prev_layout_sig: String = ""
var _distinct_layouts: int = 0

func _ready() -> void:
	var perf_ov := get_node_or_null("/root/PerfOverlay")
	if perf_ov:
		perf_ov.visible = false
	call_deferred("_run_all_50_levels")

func _log(msg: String) -> void:
	_lines.append(msg)
	if report_label:
		report_label.text = "\n".join(_lines)
	print(msg)

func _clear_host() -> void:
	for child in scene_host.get_children():
		scene_host.remove_child(child)
		child.free()
	await get_tree().process_frame
	await get_tree().process_frame

func _run_all_50_levels() -> void:
	_log("=== ALL 50 LEVELS AUTOMATION TEST (Paper City: Kiri's Adventure) ===")
	var packed := load(LEVEL_SCENE_PATH) as PackedScene
	if packed == null:
		_log("[FAIL] Không thể load %s" % LEVEL_SCENE_PATH)
		_finish(false)
		return

	# Warmup 1 màn để ổn định baseline orphan
	GameManager.current_level = 1
	var warm := packed.instantiate()
	scene_host.add_child(warm)
	await get_tree().process_frame
	await _clear_host()
	var base_orphans: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_log("[Baseline] Orphans=%d — Bắt đầu kiểm tra 50 màn (5 Chương)..." % base_orphans)

	# Kiểm tra Audio (BGM nhỏ hơn SFX + đủ SFX vũ khí/Boss), bỏ hút xu từ Hạc, hồi máu ngay khi đủ 3 Hạc
	var req_sfx := ["sword", "staff", "shuriken", "bow", "bomb_throw", "bomb_explode", "boss_roar", "boss_growl", "boss_attack", "boss_slam", "heal", "crane_guide"]
	for s_name in req_sfx:
		if not AudioManager._sfx_bank.has(s_name):
			_failures.append("Thiếu SFX bắt buộc: %s" % s_name)
	if AudioManager.TARGET_VOLUME_DB > -14.0:
		_failures.append("Âm lượng BGM quá lớn (%s dB)" % str(AudioManager.TARGET_VOLUME_DB))
	var saved_jade := GameManager.jade_shards
	var saved_charms := GameManager.equipped_charms.duplicate()
	GameManager.jade_shards = 0
	GameManager.equipped_charms = []
	GameManager.powerup_magnet_timer = 0.0
	if GameManager.get_coin_magnet_radius() > 0.0:
		_failures.append("Hạc Giấy vẫn còn hút xu (radius=%.2f)" % GameManager.get_coin_magnet_radius())
	GameManager.jade_shards = saved_jade
	GameManager.equipped_charms = saved_charms

	GameManager.current_level = 1
	GameManager.reset_level_run_state()
	GameManager.player_hp = 25
	GameManager.collect_level_crane()
	GameManager.collect_level_crane()
	GameManager.collect_level_crane()
	if GameManager.player_hp != GameManager.get_max_player_hp():
		_failures.append("Đủ 3 Hạc chưa hồi đầy máu ngay lập tức (%d/%d)" % [GameManager.player_hp, GameManager.get_max_player_hp()])
	GameManager.reset_level_run_state()

	for lvl in range(1, GameManager.MAX_LEVELS + 1):
		var errs := await _verify_single_level(packed, lvl)
		if errs.is_empty():
			_passed_levels += 1
			if lvl % 10 == 0 or lvl == 1:
				_log("[PASS] Màn %02d (Ch.%d%s)" % [lvl, GameManager.get_current_chapter(), " - BOSS KHỦNG" if lvl % 10 == 0 else ""])
		else:
			_failed_levels += 1
			var msg := "[FAIL] Màn %02d: %s" % [lvl, "; ".join(errs)]
			_failures.append(msg)
			_log(msg)
		await _clear_host()

	# Kiểm tra rò rỉ node sau khi chạy đủ 50 màn
	await get_tree().process_frame
	await get_tree().process_frame
	var end_orphans: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var orphan_delta := end_orphans - base_orphans
	if orphan_delta > 0:
		_failures.append("Phát hiện %d orphan nodes sau 50 màn!" % orphan_delta)
		print_orphan_nodes()

	var all_ok := (_failed_levels == 0 and orphan_delta == 0 and _distinct_layouts >= 40 and _failures.is_empty())
	_log("\n=== TỔNG KẾT 50 MÀN CHƠI ===")
	_log("Passed: %d/50 | Failed: %d/50" % [_passed_levels, _failed_levels])
	_log("Số bố cục khác nhau liên tiếp: %d/50" % _distinct_layouts)
	_log("Orphan delta sau 50 màn: %d (yêu cầu 0)" % orphan_delta)
	_log("=== FINAL RESULT: %s ===" % ("PASSED" if all_ok else "FAILED"))
	_finish(all_ok)

func _verify_single_level(packed: PackedScene, lvl: int) -> Array[String]:
	var errs: Array[String] = []
	GameManager.current_level = lvl
	var expected_ch := clampi(((lvl - 1) / 10) + 1, 1, 5)

	var inst := packed.instantiate() as Node3D
	scene_host.add_child(inst)
	await get_tree().process_frame

	# 1. Kiểm tra Backdrop & Ground theo chương
	var skyline := inst.get_node_or_null("LayerNeg4_Skyline")
	if skyline == null or skyline.get_child_count() < 3:
		errs.append("Thiếu LayerNeg4_Skyline")
	else:
		var b1 := skyline.get_child(0) as Sprite3D
		if b1 == null or b1.texture == null or not b1.texture.resource_path.contains("ch%d_" % expected_ch):
			errs.append("Sai backdrop cho Ch.%d" % expected_ch)

	var ground_mesh := inst.get_node_or_null("Layer0_GameplayGround/MeshInstance3D") as MeshInstance3D
	if ground_mesh == null:
		errs.append("Thiếu mặt đất")
	else:
		var mat := ground_mesh.get_surface_override_material(0) as StandardMaterial3D
		if mat == null or mat.albedo_texture == null or not mat.albedo_texture.resource_path.contains("ground_ch%d_" % expected_ch):
			errs.append("Sai texture mặt đất Ch.%d" % expected_ch)
		if expected_ch == 4 and mat.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
			errs.append("Ch.4 thiếu TRANSPARENCY_ALPHA_SCISSOR")

	# 1b. Kiểm tra tường đấu trường Boss & chướng ngại vật khớp chủ đề chương
	var arena_wall := inst.get_node_or_null("BossArenaWallRight")
	if arena_wall:
		var w1 := arena_wall.get_node_or_null("WallSprite1") as Sprite3D
		if w1 == null or w1.texture == null or not w1.texture.resource_path.contains("themed/ch%d/wall" % expected_ch):
			errs.append("Sai texture tường đấu trường cho Ch.%d" % expected_ch)

	# 2. Kiểm tra DynamicLevelContent (quái, xu, không trùng cột gạch-chông, cỏ không che bẫy)
	var dyn := inst.get_node_or_null("DynamicLevelContent")
	if dyn == null:
		errs.append("Thiếu DynamicLevelContent")
	else:
		var enemy_count := 0
		var coin_count := 0
		var coin_positions: Array[Vector2] = []
		var obstacle_rects: Array[Rect2] = []
		var hazard_xs: Array[float] = []
		var floating_platform_xs: Array[float] = []
		var sig_parts: Array[String] = []

		for c in dyn.get_children():
			if c.is_in_group("stompable"):
				enemy_count += 1
				var asp: AnimatedSprite3D = c.get_node_or_null("AnimatedSprite3D") as AnimatedSprite3D
				if asp == null:
					for ec in c.get_children():
						if ec is AnimatedSprite3D:
							asp = ec as AnimatedSprite3D
							break
				if asp == null or asp.sprite_frames == null:
					errs.append("Quái thiếu SpriteFrames")
			elif c is Area3D:
				if "zone_type" in c:
					var zt := int(c.get("zone_type"))
					if zt == 0 or zt == 1:
						hazard_xs.append(c.position.x)
						sig_parts.append("H%d@%.1f" % [zt, c.position.x])
						if zt == 0:
							obstacle_rects.append(Rect2(c.position.x - 0.95, 0.0, 1.9, 0.72))
						else:
							obstacle_rects.append(Rect2(c.position.x - 1.2, 0.0, 2.4, 0.45))
						for hchild in c.get_children():
							if hchild is Sprite3D:
								var expected_h := "themed/ch%d/%s" % [expected_ch, "spikes" if zt == 0 else "slow"]
								if hchild.texture == null or not hchild.texture.resource_path.contains(expected_h):
									errs.append("Bẫy sai chủ đề Ch.%d" % expected_ch)
				elif "powerup_kind" in c:
					if str(c.get("powerup_kind")) == "paper_plane":
						errs.append("Vẫn còn vật phẩm paper_plane trong màn")
				elif "value" in c:
					coin_count += 1
					coin_positions.append(Vector2(c.position.x, c.position.y))
			elif c is StaticBody3D:
				sig_parts.append("B@%.1f,%.1f" % [c.position.x, c.position.y])
				var col := c.get_child(0) as CollisionShape3D if c.get_child_count() > 0 else null
				if col and col.shape is BoxShape3D:
					var sz: Vector3 = (col.shape as BoxShape3D).size
					obstacle_rects.append(Rect2(c.position.x - sz.x * 0.5, c.position.y - sz.y * 0.5, sz.x, sz.y))
					if c.position.y > 1.35 and c.get_child_count() >= 2 and (c.position.y - sz.y * 0.5) > 0.5:
						floating_platform_xs.append(c.position.x)

		# Kiểm tra xu không bị chồng lấn lên tường/bục/bẫy
		for cp in coin_positions:
			for ob in obstacle_rects:
				if ob.grow(0.32).has_point(cp):
					errs.append("Xu (%.1f,%.1f) overlap chướng ngại vật %s" % [cp.x, cp.y, str(ob)])
					break

		if enemy_count < 3:
			errs.append("Quá ít quái (%d)" % enemy_count)
		if coin_count < 15:
			errs.append("Quá ít xu (%d)" % coin_count)

		# Không đặt bục gạch lơ lửng thẳng cùng cột với chông/bùn
		for px in floating_platform_xs:
			for hx in hazard_xs:
				if absf(px - hx) < 2.2:
					errs.append("Bục gạch (x=%.1f) cùng cột với bẫy (x=%.1f)" % [px, hx])

		# Cỏ tiền cảnh không che chông/bùn
		var fg := inst.get_node_or_null("LayerPlus1_Foreground")
		if fg:
			for child in fg.get_children():
				if child is Sprite3D and child.name.begins_with("FG_Grass") and child.visible:
					for hx in hazard_xs:
						if absf(child.position.x - hx) < 2.5:
							errs.append("FG_Grass (x=%.1f) che bẫy (x=%.1f)" % [child.position.x, hx])

		var sig := "|".join(sig_parts)
		if sig != _prev_layout_sig:
			_distinct_layouts += 1
			_prev_layout_sig = sig

	# 3. Kiểm tra Player & Boss
	var pl := inst.get_node_or_null("Player3D")
	if pl == null:
		errs.append("Thiếu Player3D")
	else:
		var rig := pl.get_node_or_null("VisualPivot/KiriRig")
		if rig == null or rig.get("sprite") == null or rig.get("sprite").sprite_frames == null:
			errs.append("Kiri thiếu SpriteFrames")

	var boss := inst.get_node_or_null("BossArmoredCrocodile")
	if boss == null:
		errs.append("Thiếu Boss")
	else:
		var is_major := (lvl % 10 == 0)
		if bool(boss.get("is_major_boss")) != is_major:
			errs.append("Sai cờ is_major_boss")
		var b_hp := int(boss.get("max_hp"))
		if (is_major and b_hp < 650) or (not is_major and b_hp < 340):
			errs.append("Máu Boss quá thấp (%d)" % b_hp)

		# 4. Kiểm tra nút Đánh gọn gàng (đã bỏ badge tròn vũ khí), Boss Title chỉ dùng chữ (không ruy băng/popup)
		var hud := inst.get_node_or_null("MobileHUD")
		if hud:
			var btn_atk := hud.get_node_or_null("SafeMargin/Root/BottomRight/BtnAttack") as TouchScreenButton
			if btn_atk == null or btn_atk.texture_normal == null:
				errs.append("Nút Đánh thiếu texture_normal")
			if hud.get_node_or_null("SafeMargin/Root/BottomRight/BtnAttack/ActiveWeaponIcon") != null:
				errs.append("Nút Đánh vẫn còn ActiveWeaponIcon")
			if hud.get_node_or_null("SafeMargin/Root/BossWarningBanner/BossWarnRibbon") != null or hud.get_node_or_null("SafeMargin/Root/BossWarningBanner/BossWarnCard") != null:
				errs.append("BossWarningBanner vẫn còn ruy băng hoặc khung popup")
			if hud.get_node_or_null("SafeMargin/Root/BossWarningBanner/BossTitleVBox/BossTitleLabel") == null:
				errs.append("BossWarningBanner thiếu BossTitleLabel")
			if hud.get_node_or_null("SafeMargin/Root/BottomRight/BtnDash") != null:
				errs.append("HUD vẫn còn BtnDash (phím máy bay)")
			if hud.get_node_or_null("SafeMargin/Root/BottomLeft/BtnJumpLeft") != null:
				errs.append("HUD vẫn còn BtnJumpLeft")
			if hud.get_node_or_null("SafeMargin/Root/TopHudPanel/TopBar/PlayerHpPanel") != null:
				errs.append("HUD vẫn còn thanh máu PlayerHpPanel")
			if hud.get_node_or_null("SafeMargin/Root/TopHudPanel/TopBar/Stats/JadeLabel") != null:
				errs.append("HUD vẫn còn JadeLabel (gem 0/5)")
			var atk_lbl := hud.get_node_or_null("SafeMargin/Root/BottomRight/BtnAttack/Lbl") as Label
			if atk_lbl != null and atk_lbl.text.contains("ĐÁNH"):
				errs.append("Nút Đánh vẫn còn chữ ĐÁNH")

		# Chạy thử combat & kỹ năng Boss trên các màn mốc (1, 10, 20, 30, 40, 50)
		if lvl in COMBAT_CHECK_LEVELS and pl != null:
			boss.activate_boss()
			boss._spawn_slam_shockwaves()
			boss._fire_boss_volley(pl)
			boss._spawn_sky_barrage(pl)
			pl._perform_attack()
			boss.take_damage(50)
			await get_tree().process_frame
			if int(boss.get("hp")) >= b_hp:
				errs.append("Boss không giảm máu khi nhận sát thương")

	return errs

func _finish(passed: bool) -> void:
	if report_label:
		report_label.add_theme_color_override("font_color", Color(0.35, 0.95, 0.48, 1.0) if passed else Color(1.0, 0.35, 0.35, 1.0))
	if "--auto-quit" in OS.get_cmdline_user_args() or DisplayServer.get_name() == "headless":
		get_tree().quit(0 if passed else 1)
