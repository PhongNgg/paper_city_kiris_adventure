extends Control

@onready var safe_margin: MarginContainer = $SafeMargin
@onready var art_rect: TextureRect = $SafeMargin/VBox/Card/HBox/ArtRect
@onready var title_label: Label = $SafeMargin/VBox/Card/HBox/TextCol/TitleLabel
@onready var body_label: Label = $SafeMargin/VBox/Card/HBox/TextCol/BodyLabel
@onready var step_label: Label = $SafeMargin/VBox/TopRow/StepLabel
@onready var btn_skip: Button = $SafeMargin/VBox/TopRow/BtnSkip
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

func _ready() -> void:
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)
	btn_skip.pressed.connect(_finish_intro)
	btn_next.pressed.connect(_on_next)
	_show_slide(0)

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
	step_label.text = "GIỚI THIỆU CỐT TRUYỆN (%d / %d)" % [current_slide + 1, slides.size()]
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
