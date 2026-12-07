extends Node

const SCENE_STORY_INTRO: String = "res://scenes/ui/story_intro.tscn"
const SCENE_MAIN_MENU: String = "res://scenes/ui/main_menu.tscn"
const SCENE_PAPER_FORGE: String = "res://scenes/ui/paper_forge_hub.tscn"
const SCENE_WORLD_MAP: String = "res://scenes/ui/world_map_transition.tscn"
const SCENE_GAMEPLAY: String = "res://scenes/levels/level_01_park.tscn"

const LEAK_LOOPS: int = 5
const MAX_RAM_DELTA_MB: float = 8.0
const SAMPLE_FRAMES: int = 90
const MIN_AVG_FPS: float = 52.0
const MAX_DRAW_CALLS: int = 200

@onready var scene_host: Node = $SceneHost
@onready var report_label: Label = $ReportLayer/Panel/ReportLabel

var _lines: Array[String] = []
var _all_passed: bool = true
var _prev_vsync_mode: int = DisplayServer.VSYNC_ENABLED

func _ready() -> void:
	# Tắt VSync tạm thời khi benchmark để đo đúng năng lực FPS thực của GPU/CPU (tránh Windows/Intel khóa ~30Hz ở cửa sổ nền)
	if DisplayServer.get_name() != "headless":
		_prev_vsync_mode = DisplayServer.window_get_vsync_mode()
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	# Ẩn PerfOverlay tạm thời để kết quả đo thuần của màn chơi không bị cộng draw call của HUD debug
	var perf_ov := get_node_or_null("/root/PerfOverlay")
	if perf_ov:
		perf_ov.visible = false
	call_deferred("_run_all_tests")

func _log(msg: String) -> void:
	_lines.append(msg)
	if report_label:
		report_label.text = "\n".join(_lines)
	print(msg)

func _wait_frames(count: int) -> void:
	for _i in range(count):
		await get_tree().process_frame

func _clear_host() -> void:
	for child in scene_host.get_children():
		scene_host.remove_child(child)
		child.free()
	await _wait_frames(3)

func _load_into_host(path: String) -> Node:
	await _clear_host()
	var packed := load(path) as PackedScene
	if packed == null:
		return null
	var inst := packed.instantiate()
	scene_host.add_child(inst)
	await _wait_frames(4)
	return inst

func _get_ram_mb() -> float:
	return Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0)

func _get_orphans() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

func _run_all_tests() -> void:
	_log("=== PERF & MEMORY AUTO-TEST (Paper City: Kiri's Adventure) ===")

	# 0. Warmup + Baseline
	_log("[Warmup] Nạp 1 vòng StoryIntro -> MainMenu -> PaperForge -> WorldMap -> Level01Park để ổn định cache...")
	await _load_into_host(SCENE_STORY_INTRO)
	await _load_into_host(SCENE_MAIN_MENU)
	await _load_into_host(SCENE_PAPER_FORGE)
	await _load_into_host(SCENE_WORLD_MAP)
	await _load_into_host(SCENE_GAMEPLAY)
	await _clear_host()
	await _wait_frames(6)

	var base_ram: float = _get_ram_mb()
	var base_orphans: int = _get_orphans()
	_log("[Baseline] RAM=%.2f MB | Orphans=%d" % [base_ram, base_orphans])

	# Test 1: Memory Leak & Orphan Nodes (5 vòng)
	_log("\n[Test 1] Săn Memory Leak & Orphan Nodes (%d vòng)..." % LEAK_LOOPS)
	for loop_idx in range(LEAK_LOOPS):
		await _load_into_host(SCENE_STORY_INTRO)
		await _load_into_host(SCENE_MAIN_MENU)
		await _load_into_host(SCENE_PAPER_FORGE)
		await _load_into_host(SCENE_WORLD_MAP)
		await _load_into_host(SCENE_GAMEPLAY)
		await _clear_host()
	await _wait_frames(8)

	var after_ram: float = _get_ram_mb()
	var after_orphans: int = _get_orphans()
	var ram_delta: float = after_ram - base_ram
	var orphan_delta: int = after_orphans - base_orphans
	var t1_ok: bool = (orphan_delta == 0) and (ram_delta <= MAX_RAM_DELTA_MB)
	if orphan_delta > 0:
		print("=== [Test 1] Phát hiện Orphan Nodes rò rỉ ===")
		print_orphan_nodes()
	_record_result("Test 1 (Leak & Orphans)", t1_ok, "orphan_delta=%d (yêu cầu 0) | ram_delta=%.2f MB (yêu cầu <= %.1f MB)" % [orphan_delta, ram_delta, MAX_RAM_DELTA_MB])

	# Test 2: Paper Forge Hub (90 frames + chuyển 3 Tab liên tục)
	_log("\n[Test 2] Đo FPS & Draw Calls trên PaperForgeHub (%d frames)..." % SAMPLE_FRAMES)
	var forge := await _load_into_host(SCENE_PAPER_FORGE)
	var m2 := await _sample_scene_perf(SAMPLE_FRAMES, func(frame_i: int):
		if forge and forge.has_method("select_tab") and frame_i % 15 == 0:
			forge.select_tab((frame_i / 15) % 3)
	)
	var t2_ok: bool = (m2["avg_fps"] >= MIN_AVG_FPS) and (m2["max_draw_calls"] <= MAX_DRAW_CALLS)
	_record_result("Test 2 (PaperForgeHub)", t2_ok, "avg_fps=%.1f (>= %.0f) | max_draw_calls=%d (<= %d)" % [m2["avg_fps"], MIN_AVG_FPS, m2["max_draw_calls"], MAX_DRAW_CALLS])

	# Test 3: Gameplay (Level01Park, 90 frames — bao gồm giao chiến Cá Sấu đầu tiên & kích hoạt PaperVFX)
	_log("\n[Test 3] Đo FPS & Draw Calls trên Gameplay Level01Park + Giao chiến Cá Sấu (%d frames)..." % SAMPLE_FRAMES)
	GameManager.current_level = 1
	var lvl_scene := await _load_into_host(SCENE_GAMEPLAY)
	var first_croc: Node3D = null
	var dyn_root := lvl_scene.get_node_or_null("DynamicLevelContent") if lvl_scene else null
	if dyn_root:
		var best_x := 999999.0
		for ch in dyn_root.get_children():
			if ch is CharacterBody3D and ch.has_method("on_stomped") and ch.has_method("take_damage") and ch.global_position.x < best_x:
				best_x = ch.global_position.x
				first_croc = ch as Node3D
	var pl := GameManager.get_player() as Node3D
	if pl != null and first_croc != null:
		pl.global_position = Vector3(first_croc.global_position.x - 1.4, 0.2, 0.0)
	var m3 := await _sample_scene_perf(SAMPLE_FRAMES, func(frame_i: int):
		if lvl_scene != null and first_croc != null and is_instance_valid(first_croc):
			if frame_i == 10 or frame_i == 35 or frame_i == 60:
				first_croc.take_damage(10, Vector3(1.5, 1.0, 0.0))
				PaperVFX.spawn_confetti(lvl_scene, first_croc.global_position + Vector3(0.0, 0.6, 0.0), Color(0.85, 0.72, 0.52, 1.0), 12)
	)
	var t3_ok: bool = (m3["avg_fps"] >= MIN_AVG_FPS) and (m3["max_draw_calls"] <= MAX_DRAW_CALLS)
	_record_result("Test 3 (Gameplay + Croc Combat)", t3_ok, "avg_fps=%.1f (>= %.0f) | max_draw_calls=%d (<= %d)" % [m3["avg_fps"], MIN_AVG_FPS, m3["max_draw_calls"], MAX_DRAW_CALLS])

	# Test 4: Kiểm tra cấu hình nén VRAM ETC2/ASTC cho các ảnh lớn (backdrops 1920x1080 & grounds 1920x540)
	_log("\n[Test 4] Kiểm tra nén VRAM ETC2/ASTC cho ảnh lớn (1920x1080 / 1920x540)...")
	var vram_check := _check_vram_compression()
	_record_result("Test 4 (VRAM ETC2/ASTC)", vram_check["ok"], vram_check["detail"])

	await _clear_host()
	var final_banner := "\n=== FINAL RESULT: %s ===" % ("PASSED" if _all_passed else "FAILED")
	_log(final_banner)
	if report_label:
		report_label.add_theme_color_override("font_color", Color(0.35, 0.95, 0.48, 1.0) if _all_passed else Color(1.0, 0.35, 0.35, 1.0))

	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(_prev_vsync_mode)

	if "--auto-quit" in OS.get_cmdline_user_args() or DisplayServer.get_name() == "headless":
		get_tree().quit(0 if _all_passed else 1)

func _sample_scene_perf(frames: int, per_frame_cb: Callable) -> Dictionary:
	# Chờ 15 frame sau khi nạp scene để shader/VSync ổn định trước khi đo
	await _wait_frames(15)
	var total_sec: float = 0.0
	var max_dc: int = 0
	var prev_usec: int = Time.get_ticks_usec()
	for i in range(frames):
		if per_frame_cb.is_valid():
			per_frame_cb.call(i)
		await get_tree().process_frame
		var now_usec: int = Time.get_ticks_usec()
		total_sec += float(now_usec - prev_usec) / 1000000.0
		prev_usec = now_usec
		var dc: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		if dc > max_dc:
			max_dc = dc
	var avg_fps: float = float(frames) / maxf(total_sec, 0.001)
	return {
		"avg_fps": avg_fps,
		"max_draw_calls": max_dc
	}

func _record_result(name: String, passed: bool, detail: String) -> void:
	if not passed:
		_all_passed = false
	var tag := "[PASS]" if passed else "[FAIL]"
	_log("%s %s — %s" % [tag, name, detail])

func _check_vram_compression() -> Dictionary:
	var etc2_enabled := bool(ProjectSettings.get_setting("rendering/textures/vram_compression/import_etc2_astc", false))
	var dirs := [
		"res://assets/textures/environments/backdrops",
		"res://assets/textures/environments/grounds"
	]
	var checked := 0
	var bad_files: Array[String] = []
	for dir_path in dirs:
		var d := DirAccess.open(dir_path)
		if d == null:
			continue
		d.list_dir_begin()
		var fname := d.get_next()
		while not fname.is_empty():
			if fname.ends_with(".png.import"):
				checked += 1
				var txt := FileAccess.get_file_as_string("%s/%s" % [dir_path, fname])
				if not txt.contains("compress/mode=2"):
					bad_files.append(fname)
			fname = d.get_next()
		d.list_dir_end()
	var ok := etc2_enabled and checked > 0 and bad_files.is_empty()
	var detail := "import_etc2_astc=%s | checked=%d | uncompressed=%d" % [str(etc2_enabled), checked, bad_files.size()]
	if not bad_files.is_empty():
		detail += " (%s)" % ", ".join(bad_files)
	return {"ok": ok, "detail": detail}
