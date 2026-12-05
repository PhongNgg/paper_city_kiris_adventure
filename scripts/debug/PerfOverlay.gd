extends CanvasLayer

const UPDATE_INTERVAL: float = 0.25

var _panel: PanelContainer
var _label: Label
var _timer: float = 0.0
var _enabled: bool = false

func _ready() -> void:
	layer = 120
	if not OS.is_debug_build():
		return
	_enabled = true
	_build_ui()
	_refresh_metrics()

func _build_ui() -> void:
	_panel = PanelContainer.new()
	_panel.name = "PerfPanel"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.position = Vector2(12, 62)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.07, 0.11, 0.78)
	style.border_color = Color(0.25, 0.35, 0.48, 0.85)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(8)
	_panel.add_theme_stylebox_override("panel", style)

	_label = Label.new()
	_label.name = "PerfLabel"
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override("font_size", 13)
	_panel.add_child(_label)
	add_child(_panel)

func _unhandled_input(event: InputEvent) -> void:
	if not _enabled:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F9:
			visible = not visible
		elif event.keycode == KEY_F10:
			print("=== [PerfOverlay F10] Orphan Nodes Dump ===")
			print_orphan_nodes()

func _process(delta: float) -> void:
	if not _enabled or not visible:
		return
	_timer += delta
	if _timer >= UPDATE_INTERVAL:
		_timer = 0.0
		_refresh_metrics()

func _refresh_metrics() -> void:
	if _label == null:
		return
	var fps: float = Performance.get_monitor(Performance.TIME_FPS)
	var cpu_ms: float = Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var draw_calls: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var ram_mb: float = Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0)
	var vram_mb: float = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / (1024.0 * 1024.0)
	var nodes: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var orphans: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	_label.text = "FPS: %.1f | CPU: %.2f ms\nDraw Calls: %d\nRAM: %.1f MB | VRAM: %.1f MB\nNodes: %d | Orphans: %d\n[F9] Toggle  [F10] Orphans" % [
		fps, cpu_ms, draw_calls, ram_mb, vram_mb, nodes, orphans
	]

	var col := Color(0.35, 0.95, 0.48, 1.0) # Xanh: ổn
	if fps < 50.0 or draw_calls > 200 or orphans > 0:
		col = Color(1.0, 0.32, 0.32, 1.0) # Đỏ: nguy hiểm
	elif fps < 56.0 or draw_calls > 140:
		col = Color(1.0, 0.85, 0.28, 1.0) # Vàng: cảnh báo
	_label.add_theme_color_override("font_color", col)
