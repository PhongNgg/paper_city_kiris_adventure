extends Control

@onready var safe_margin: MarginContainer = $SafeMargin
@onready var top_hud_panel: PanelContainer = $SafeMargin/VBox/TopHudPanel
@onready var story_brand_badge: PanelContainer = $SafeMargin/VBox/TopHudPanel/TopRow/StoryBrandBadge
@onready var story_icon: TextureRect = $SafeMargin/VBox/TopHudPanel/TopRow/StoryBrandBadge/HBox/StoryIcon
@onready var story_title: Label = $SafeMargin/VBox/TopHudPanel/TopRow/StoryBrandBadge/HBox/StoryTitle
@onready var step_badge: PanelContainer = $SafeMargin/VBox/TopHudPanel/TopRow/StepCluster/StepBadge
@onready var step_label: Label = $SafeMargin/VBox/TopHudPanel/TopRow/StepCluster/StepBadge/HBox/StepLabel
@onready var step_dots: HBoxContainer = $SafeMargin/VBox/TopHudPanel/TopRow/StepCluster/StepBadge/HBox/StepDots
@onready var btn_skip: Button = $SafeMargin/VBox/TopHudPanel/TopRow/BtnSkip
@onready var card_panel: PanelContainer = $SafeMargin/VBox/Card
@onready var art_rect: TextureRect = $SafeMargin/VBox/Card/HBox/ArtRect
@onready var title_label: Label = $SafeMargin/VBox/Card/HBox/TextCol/TitleLabel
@onready var body_label: Label = $SafeMargin/VBox/Card/HBox/TextCol/BodyLabel
@onready var btn_next: Button = $SafeMargin/VBox/BottomRow/BtnNext

var slides: Array[Dictionary] = [
	{
		"title": "Thành Phố Gấp Giấy Gặp Nguy",
		"body": "Thành phố Kiri từng tỏa sáng nhờ Viên Ngọc Bội Ánh Sáng. Một đêm nọ, Kiến Trúc Sư Gấp Giấy đã dùng Chiếc Kéo Đêm cắt rời Ngọc Bội thành 5 mảnh và giấu khắp 5 quận thành phố.",
		"tex": "res://assets/textures/rendered/jade_shards.png"
	},
	{
		"title": "Kiri — Cậu Bé Đưa Thư Áo Choàng Đỏ",
		"body": "Nhờ chiếc ba lô giấy cũ, Kiri là người duy nhất thoát khỏi phép làm phẳng. Với cú Nhảy Kép linh hoạt, cậu lên đường thắp sáng các cột đèn Checkpoint và giải cứu thành phố.",
		"tex": "res://assets/textures/upgrades/kiri_outfit/kiri_outfit_lv1.png"
	},
	{
		"title": "50 Màn Chơi · 5 Boss Khủng · 5 Mảnh Ngọc",
		"body": "Hạ Boss mỗi màn để nhận Xu nâng cấp Khiên và Vũ khí (mang tối đa 2 món tùy chọn). Đánh bại 5 Boss Khủng tại Màn 10, 20, 30, 40 và 50 để ghép lại Viên Ngọc Bội Hoàn Chỉnh!",
		"tex": "res://assets/textures/rendered/boss_ch1.png"
	}
]

var current_slide: int = 0
var _step_pips: Array[PanelContainer] = []

func _ready() -> void:
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)
	_apply_top_hud_theme()
	btn_skip.pressed.connect(_finish_intro)
	btn_next.pressed.connect(_on_next)
	_show_slide(0)

func _apply_top_hud_theme() -> void:
	PaperTopHudStyle.style_top_bar_panel(top_hud_panel, 0.0, 0.0)
	PaperTopHudStyle.style_cream_badge(story_brand_badge, 15.0, 7.0)
	if story_icon:
		story_icon.texture = PaperTopHudStyle.load_tex("icon_story.png")
	if story_title:
		PaperTopHudStyle.style_label(story_title, 15, PaperTopHudStyle.INK, Color(1, 1, 1, 0), 0)

	PaperTopHudStyle.style_dark_pill(step_badge, 16.0, 6.0)
	PaperTopHudStyle.style_label(step_label, 14, PaperTopHudStyle.GOLD_TEXT)

	_step_pips.clear()
	if step_dots:
		for _i in range(slides.size()):
			var pip := PaperTopHudStyle.make_step_pip(Color(0.32, 0.20, 0.14, 1.0))
			step_dots.add_child(pip)
			_step_pips.append(pip)

	if btn_skip:
		btn_skip.icon = PaperTopHudStyle.load_tex("icon_skip.png")
		btn_skip.expand_icon = true
		PaperTopHudStyle.style_button(btn_skip, "red", 14)

	if card_panel:
		card_panel.add_theme_stylebox_override(
			"panel",
			PaperTopHudStyle.make_9slice("tophud_bar_9slice.png", 28.0, 28.0, 22.0, 24.0, 24.0, 24.0, 20.0, 22.0)
		)
	PaperTopHudStyle.style_label(title_label, 28, PaperTopHudStyle.GOLD_TEXT)
	PaperTopHudStyle.style_label(body_label, 18, PaperTopHudStyle.CREAM_TEXT)
	PaperTopHudStyle.style_button(btn_next, "cream", 16)

func _apply_safe_area() -> void:
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	var win: Vector2i = DisplayServer.window_get_size()
	if win.x <= 0 or win.y <= 0:
		return
	safe_margin.add_theme_constant_override("margin_left", maxi(28, safe.position.x))
	safe_margin.add_theme_constant_override("margin_top", maxi(24, safe.position.y))
	safe_margin.add_theme_constant_override("margin_right", maxi(28, win.x - safe.end.x))
	safe_margin.add_theme_constant_override("margin_bottom", maxi(24, win.y - safe.end.y))

func _show_slide(idx: int) -> void:
	current_slide = idx
	var data := slides[current_slide]
	step_label.text = "Trang %d / %d" % [current_slide + 1, slides.size()]
	for i in range(_step_pips.size()):
		var pip := _step_pips[i]
		var sb := pip.get_theme_stylebox("panel") as StyleBoxFlat
		if i == current_slide:
			pip.custom_minimum_size = Vector2(26.0, 10.0)
			if sb: sb.bg_color = Color(0.98, 0.80, 0.32, 1.0)
		elif i < current_slide:
			pip.custom_minimum_size = Vector2(14.0, 10.0)
			if sb: sb.bg_color = Color(0.86, 0.30, 0.22, 1.0)
		else:
			pip.custom_minimum_size = Vector2(14.0, 10.0)
			if sb: sb.bg_color = Color(0.28, 0.16, 0.12, 1.0)
	title_label.text = data["title"]
	body_label.text = data["body"]
	if ResourceLoader.exists(data["tex"]):
		art_rect.texture = load(data["tex"])
	btn_next.text = "Bắt đầu Màn 1!" if current_slide == slides.size() - 1 else "Tiếp theo →"

func _on_next() -> void:
	if current_slide < slides.size() - 1:
		_show_slide(current_slide + 1)
	else:
		_finish_intro()

func _finish_intro() -> void:
	GameManager.has_seen_intro = true
	GameManager.save_progress()
	GameManager.start_level(1, true)
