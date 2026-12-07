extends Control

@onready var map_backdrop: TextureRect = $BackdropClip/MapBackdrop
@onready var safe_margin: MarginContainer = $SafeMargin
@onready var step_dots: HBoxContainer = $SafeMargin/VBox/TopRow/StepDots
@onready var btn_skip: Button = $SafeMargin/VBox/TopRow/BtnSkip
@onready var story_card: PanelContainer = $SafeMargin/VBox/StoryCard
@onready var art_rect: TextureRect = $SafeMargin/VBox/StoryCard/HBox/ArtWrap/ArtFloatAnchor/ArtRect
@onready var title_label: Label = $SafeMargin/VBox/StoryCard/HBox/TextCol/TitleLabel
@onready var body_label: Label = $SafeMargin/VBox/StoryCard/HBox/TextCol/BodyLabel
@onready var tap_hint: Label = $SafeMargin/VBox/StoryCard/HBox/TextCol/TapHint
@onready var btn_next: Button = $SafeMargin/VBox/BottomRow/BtnNext

# Dẫn chuyện thuần cốt truyện (không nhắc số màn hay cơ chế), hỗ trợ Tiếng Việt & English theo ngôn ngữ thiết bị
const SLIDES: Array[Dictionary] = [
	{
		"title": "Thành Phố Giấy Bình Yên",
		"title_en": "The Peaceful Paper City",
		"body": "Ngày xửa ngày xưa, giữa thế giới gấp giấy diệu kỳ, có một thành phố luôn rực rỡ sức sống nhờ ánh sáng ấm áp tỏa ra từ Viên Ngọc Bội trên đỉnh Tháp Trung Tâm.",
		"body_en": "Once upon a time, in a wondrous origami world, a vibrant city thrived under the warm glow of the Jade Gem atop the Central Tower.",
		"tex": "res://assets/textures/rendered/jade_complete.png",
		"pan_x": 54.0
	},
	{
		"title": "Chiếc Kéo Của Kiến Trúc Sư",
		"title_en": "The Architect's Night Shears",
		"body": "Một đêm giông bão, Kiến Trúc Sư Gấp Giấy xuất hiện cùng Chiếc Kéo Đêm. Hắn cắt rời Viên Ngọc Bội thành năm mảnh, gieo bóng tối xuống năm vùng đất và biến thành phố thành những trang giấy lặng câm.",
		"body_en": "On a stormy night, the Origami Architect arrived with the Night Shears. He severed the Jade Gem into five shards, casting shadows over five lands and freezing the city into silent paper.",
		"tex": "res://assets/textures/bosses_2d/boss_ch5_architect/idle.png",
		"pan_x": 18.0
	},
	{
		"title": "Kiri — Cậu Bé Áo Choàng Đỏ",
		"title_en": "Kiri — The Red-Cloaked Courier",
		"body": "Giữa cơn hỗn loạn, cậu bé đưa thư Kiri là người duy nhất thoát khỏi lời nguyền nhờ chiếc ba lô giấy cũ của Ông Cụ Vá Sách. Trong tim cậu, ngọn lửa hy vọng vẫn chưa hề tắt.",
		"body_en": "Amidst the chaos, young courier Kiri alone escaped the curse thanks to the Old Bookbinder's paper satchel. Within his heart, a spark of hope still burned bright.",
		"tex": "res://assets/textures/upgrades/kiri_outfit/kiri_outfit_lv1.png",
		"pan_x": -18.0
	},
	{
		"title": "Hành Trình Đánh Thức Thành Phố",
		"title_en": "Journey to Awaken the City",
		"body": "Cùng đàn Hạc Giấy dẫn lối và sự đồng hành từ Lò Rèn cũ, Kiri bước vào chuyến phiêu lưu băng qua năm vùng đất để tìm lại năm mảnh ánh sáng và trả lại sắc màu cho quê hương.",
		"body_en": "Guided by the Golden Paper Cranes and aided by the old Forge, Kiri sets forth across five lands to recover the five shards of light and restore color to his home.",
		"tex": "res://assets/textures/companions/origami_crane/fly_0.png",
		"pan_x": -54.0
	}
]

var current_slide: int = 0
var _step_pips: Array[PanelContainer] = []
var _typing_chars: float = 0.0
var _is_typing: bool = false
var _full_body_len: int = 0
var _float_time: float = 0.0
var _map_target_x: float = 54.0


func _ready() -> void:
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)
	_apply_storybook_theme()

	btn_skip.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -4.0)
		_finish_intro()
	)
	btn_next.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -4.0)
		_advance_or_complete()
	)
	story_card.gui_input.connect(func(ev: InputEvent):
		if (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
			AudioManager.play_sfx("ui_click", -6.0)
			_advance_or_complete()
	)

	_show_slide(0)


func _process(delta: float) -> void:
	_float_time += delta
	if art_rect:
		art_rect.position.y = sin(_float_time * 2.2) * 5.0
	if map_backdrop:
		var cur_x := map_backdrop.offset_left
		var next_x := lerpf(cur_x, _map_target_x - 80.0, minf(1.0, delta * 1.8))
		map_backdrop.offset_left = next_x
		map_backdrop.offset_right = next_x + 160.0
	if _is_typing and body_label:
		_typing_chars += delta * 42.0
		var vis := int(_typing_chars)
		if vis >= _full_body_len:
			body_label.visible_characters = -1
			_is_typing = false
			if tap_hint:
				tap_hint.modulate.a = 0.85
		else:
			body_label.visible_characters = vis
	elif tap_hint:
		tap_hint.modulate.a = 0.45 + 0.45 * absf(sin(_float_time * 2.6))


func _apply_storybook_theme() -> void:
	_step_pips.clear()
	if step_dots:
		for _i in range(SLIDES.size()):
			var pip := PaperTopHudStyle.make_step_pip(Color(0.32, 0.20, 0.14, 1.0))
			step_dots.add_child(pip)
			_step_pips.append(pip)

	if btn_skip:
		btn_skip.text = Loc.pick("Bỏ qua »", "Skip »")
	PaperTopHudStyle.style_button(btn_skip, "red", 16)
	PaperTopHudStyle.style_popup_frame(story_card, "pause", 30.0, 26.0)
	PaperTopHudStyle.style_label(title_label, 30, Color(0.58, 0.18, 0.10, 1.0), Color(1, 1, 1, 0), 0)
	PaperTopHudStyle.style_label(body_label, 21, PaperTopHudStyle.INK, Color(1, 1, 1, 0), 0)
	PaperTopHudStyle.style_label(tap_hint, 15, Color(0.45, 0.28, 0.15, 0.85), Color(1, 1, 1, 0), 0)
	PaperTopHudStyle.style_button(btn_next, "gold", 19)


func _apply_safe_area() -> void:
	PaperTopHudStyle.apply_safe_area(safe_margin, 44, 54, 44, 54, 0.08)


func _show_slide(idx: int) -> void:
	current_slide = idx
	var data := SLIDES[current_slide]
	_map_target_x = float(data["pan_x"])

	for i in range(_step_pips.size()):
		var pip := _step_pips[i]
		var sb := pip.get_theme_stylebox("panel") as StyleBoxFlat
		if i == current_slide:
			pip.custom_minimum_size = Vector2(30.0, 10.0)
			if sb:
				sb.bg_color = Color(0.98, 0.80, 0.32, 1.0)
		elif i < current_slide:
			pip.custom_minimum_size = Vector2(14.0, 10.0)
			if sb:
				sb.bg_color = Color(0.86, 0.36, 0.22, 1.0)
		else:
			pip.custom_minimum_size = Vector2(14.0, 10.0)
			if sb:
				sb.bg_color = Color(0.28, 0.16, 0.12, 0.85)

	title_label.text = str(data["title"]) if Loc.is_vi() else str(data["title_en"])
	body_label.text = str(data["body"]) if Loc.is_vi() else str(data["body_en"])
	_full_body_len = body_label.text.length()
	_typing_chars = 0.0
	_is_typing = true
	body_label.visible_characters = 0

	art_rect.texture = SpriteHelper25D.load_cached_tex(str(data["tex"]))
	art_rect.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(art_rect, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE)

	var is_last := (current_slide == SLIDES.size() - 1)
	btn_next.text = Loc.pick("Bắt đầu hành trình", "Begin Journey") if is_last else Loc.pick("Tiếp theo →", "Next →")
	tap_hint.text = Loc.pick("Chạm để vào Thành Phố Giấy ▸", "Tap to enter Paper City ▸") if is_last else Loc.pick("Chạm màn hình để tiếp tục ▸", "Tap screen to continue ▸")
	tap_hint.modulate.a = 0.0


func _advance_or_complete() -> void:
	if _is_typing:
		_is_typing = false
		body_label.visible_characters = -1
		if tap_hint:
			tap_hint.modulate.a = 0.85
		return
	if current_slide < SLIDES.size() - 1:
		_show_slide(current_slide + 1)
	else:
		_finish_intro()


func _finish_intro() -> void:
	GameManager.has_seen_intro = true
	GameManager.save_progress()
	GameManager.load_level_async("res://scenes/ui/main_menu.tscn")
