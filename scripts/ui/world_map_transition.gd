extends Control

@onready var safe_margin: MarginContainer = $SafeMargin
@onready var map_host: PanelContainer = $SafeMargin/VBox/MapFrame
@onready var banner_panel: PanelContainer = $SafeMargin/VBox/TopBanner
@onready var banner_lbl: Label = $SafeMargin/VBox/TopBanner/BannerLbl
@onready var hint_lbl: Label = $SafeMargin/VBox/HintLbl

var _map_view: WorldMapView = null
var _elapsed: float = 0.0
var _transitioned: bool = false


func _ready() -> void:
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)

	if banner_panel:
		PaperTopHudStyle.style_popup_frame(banner_panel, "reward_ribbon", 38.0, 12.0)
	if map_host:
		PaperTopHudStyle.style_popup_frame(map_host, "pause", 12.0, 12.0)

	_map_view = WorldMapView.new()
	_map_view.name = "WorldMapView"
	_map_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_host.add_child(_map_view)

	var from_lvl := clampi(GameManager.pending_map_from_level, 1, GameManager.MAX_LEVELS)
	var to_lvl := clampi(GameManager.pending_map_to_level, 1, GameManager.MAX_LEVELS)
	var ch := GameManager.get_chapter_for_level(to_lvl)
	if banner_lbl:
		if from_lvl >= GameManager.MAX_LEVELS and GameManager.has_beaten_game():
			banner_lbl.text = Loc.pick("CHÚC MỪNG! KIRI ĐÃ GIẢI CỨU THÀNH PHỐ GIẤY!", "CONGRATULATIONS! KIRI SAVED PAPER CITY!")
		else:
			banner_lbl.text = GameManager.get_chapter_name(ch)
		PaperTopHudStyle.style_label(banner_lbl, 23, PaperTopHudStyle.CREAM_TEXT, PaperTopHudStyle.INK, 4)

	if hint_lbl:
		hint_lbl.text = Loc.pick("Đang hành quân tới Lò Rèn Giấy... (Chạm để bỏ qua)", "Heading to the Paper Forge... (Tap to skip)")
		PaperTopHudStyle.style_label(hint_lbl, 18, PaperTopHudStyle.CREAM_TEXT, PaperTopHudStyle.INK, 3)

	_map_view.play_level_advance(from_lvl, to_lvl, 2.0, _go_hub)


func _process(delta: float) -> void:
	_elapsed += delta


func _input(event: InputEvent) -> void:
	if _transitioned or _elapsed < 0.6:
		return
	if (event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed):
		_go_hub()


func _go_hub() -> void:
	if _transitioned:
		return
	_transitioned = true
	GameManager.go_to_paper_forge()


func _apply_safe_area() -> void:
	PaperTopHudStyle.apply_safe_area(safe_margin, 24, 18, 24, 18, 0.06)
