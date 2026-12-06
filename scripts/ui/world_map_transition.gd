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
		PaperTopHudStyle.style_dark_pill(banner_panel, 20.0, 10.0)
	if map_host:
		map_host.add_theme_stylebox_override(
			"panel",
			PaperTopHudStyle.make_9slice("tophud_bar_9slice.png", 20.0, 20.0, 18.0, 18.0, 10.0, 10.0, 10.0, 10.0)
		)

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
			banner_lbl.text = "CHÚC MỪNG! KIRI ĐÃ GIẢI CỨU THÀNH PHỐ GIẤY · MỞ ĐẤU TRƯỜNG 5 BOSS!"
		else:
			banner_lbl.text = "Màn %d Hoàn Thành!  →  Màn %d/50 · %s" % [from_lvl, to_lvl, GameManager.CHAPTER_NAMES[ch - 1]]
		PaperTopHudStyle.style_label(banner_lbl, 24, PaperTopHudStyle.GOLD_TEXT, PaperTopHudStyle.INK, 4)

	if hint_lbl:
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
