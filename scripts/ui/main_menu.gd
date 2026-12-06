extends Control

@onready var safe_margin: MarginContainer = $SafeMargin
@onready var left_showcase: PanelContainer = $SafeMargin/CenterHBox/LeftShowcase
@onready var bookbinder_sprite: TextureRect = $SafeMargin/CenterHBox/LeftShowcase/ShowcaseBox/StageArea/BookbinderSprite
@onready var kiri_sprite: TextureRect = $SafeMargin/CenterHBox/LeftShowcase/ShowcaseBox/StageArea/KiriSprite
@onready var showcase_caption: Label = $SafeMargin/CenterHBox/LeftShowcase/ShowcaseBox/ShowcaseCaption

@onready var title_card: PanelContainer = $SafeMargin/CenterHBox/TitleCard
@onready var main_title: Label = $SafeMargin/CenterHBox/TitleCard/TitleVBox/MainTitle
@onready var sub_title: Label = $SafeMargin/CenterHBox/TitleCard/TitleVBox/SubTitle
@onready var progress_pill: PanelContainer = $SafeMargin/CenterHBox/TitleCard/TitleVBox/ProgressPill
@onready var progress_lbl: Label = $SafeMargin/CenterHBox/TitleCard/TitleVBox/ProgressPill/ProgressLbl
@onready var btn_continue: Button = $SafeMargin/CenterHBox/TitleCard/TitleVBox/BtnContinue
@onready var btn_new_game: Button = $SafeMargin/CenterHBox/TitleCard/TitleVBox/BtnNewGame

@onready var confirm_modal: ColorRect = $ConfirmModal
@onready var confirm_card: PanelContainer = $ConfirmModal/Card
@onready var confirm_title: Label = $ConfirmModal/Card/VBox/ConfirmTitle
@onready var confirm_body: Label = $ConfirmModal/Card/VBox/ConfirmBody
@onready var btn_confirm_yes: Button = $ConfirmModal/Card/VBox/Row/BtnConfirmYes
@onready var btn_confirm_no: Button = $ConfirmModal/Card/VBox/Row/BtnConfirmNo

var _kiri_frames: Array[Texture2D] = []
var _npc_frames: Array[Texture2D] = []
var _anim_time: float = 0.0


func _ready() -> void:
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)

	_apply_papercraft_theme()
	_load_showcase_frames()
	_refresh_buttons()

	btn_continue.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -4.0)
		GameManager.go_to_paper_forge()
	)
	btn_new_game.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -4.0)
		if GameManager.has_save_data() and (GameManager.highest_completed_level > 0 or GameManager.coins > 0 or GameManager.unlocked_weapons.size() > 1):
			confirm_modal.visible = true
		else:
			_begin_new_adventure()
	)
	btn_confirm_yes.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -4.0)
		confirm_modal.visible = false
		_begin_new_adventure()
	)
	btn_confirm_no.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -5.0)
		confirm_modal.visible = false
	)


func _begin_new_adventure() -> void:
	GameManager.start_new_game()
	GameManager.go_to_paper_forge()


func _apply_papercraft_theme() -> void:
	var frame_sb := PaperTopHudStyle.make_9slice("tophud_bar_9slice.png", 26.0, 26.0, 22.0, 24.0, 22.0, 22.0, 20.0, 20.0)
	if left_showcase:
		left_showcase.add_theme_stylebox_override("panel", frame_sb)
	if title_card:
		title_card.add_theme_stylebox_override("panel", frame_sb.duplicate())
	if confirm_card:
		confirm_card.add_theme_stylebox_override("panel", frame_sb.duplicate())

	PaperTopHudStyle.style_dark_pill(progress_pill, 16.0, 7.0)
	PaperTopHudStyle.style_label(main_title, 38, PaperTopHudStyle.GOLD_TEXT, PaperTopHudStyle.INK, 5)
	PaperTopHudStyle.style_label(sub_title, 18, PaperTopHudStyle.CREAM_TEXT, PaperTopHudStyle.INK, 3)
	PaperTopHudStyle.style_label(progress_lbl, 14, PaperTopHudStyle.SKY_TEXT, PaperTopHudStyle.INK, 2)
	PaperTopHudStyle.style_label(showcase_caption, 15, PaperTopHudStyle.CREAM_TEXT, PaperTopHudStyle.INK, 3)

	if confirm_title:
		PaperTopHudStyle.style_label(confirm_title, 22, PaperTopHudStyle.GOLD_TEXT, PaperTopHudStyle.INK, 4)
	if confirm_body:
		PaperTopHudStyle.style_label(confirm_body, 15, PaperTopHudStyle.CREAM_TEXT, PaperTopHudStyle.INK, 2)
	PaperTopHudStyle.style_button(btn_confirm_yes, "red", 16)
	PaperTopHudStyle.style_button(btn_confirm_no, "cream", 16)


func _refresh_buttons() -> void:
	var has_save := GameManager.has_save_data()
	var next_lvl := clampi(GameManager.unlocked_level, 1, GameManager.MAX_LEVELS)
	btn_continue.text = "Chơi tiếp (Màn %d)" % next_lvl
	btn_continue.disabled = not has_save

	if has_save:
		var ch := GameManager.get_chapter_for_level(next_lvl)
		progress_lbl.text = "Màn %d/50 · Chương %d · %d/5 Ngọc · %d Xu" % [next_lvl, ch, GameManager.jade_shards, GameManager.coins]
		PaperTopHudStyle.style_button(btn_continue, "red", 20)
		PaperTopHudStyle.style_button(btn_new_game, "cream", 18)
	else:
		progress_lbl.text = "Hành trình Cắt Giấy 50 Màn · 5 Chương"
		PaperTopHudStyle.style_button(btn_continue, "cream", 19)
		PaperTopHudStyle.style_button(btn_new_game, "red", 20)


func _load_showcase_frames() -> void:
	_kiri_frames.clear()
	_npc_frames.clear()
	var wid := "sword"
	if not GameManager.equipped_weapons.is_empty():
		wid = GameManager.equipped_weapons[0]
	var lvl := GameManager.get_weapon_level(wid)
	for i in range(2):
		var kp := "res://assets/textures/kiri_weapons/%s/lv%d/idle_%d.png" % [wid, clampi(lvl, 1, 5), i]
		if ResourceLoader.exists(kp):
			_kiri_frames.append(load(kp) as Texture2D)
	for i in range(4):
		var np := "res://assets/textures/npcs/bookbinder/idle_%d.png" % i
		if ResourceLoader.exists(np):
			_npc_frames.append(load(np) as Texture2D)
	if not _kiri_frames.is_empty() and kiri_sprite:
		kiri_sprite.texture = _kiri_frames[0]
	if not _npc_frames.is_empty() and bookbinder_sprite:
		bookbinder_sprite.texture = _npc_frames[0]


func _process(delta: float) -> void:
	_anim_time += delta
	if not _kiri_frames.is_empty() and kiri_sprite:
		kiri_sprite.texture = _kiri_frames[int(floor(_anim_time * 4.2)) % _kiri_frames.size()]
	if not _npc_frames.is_empty() and bookbinder_sprite:
		bookbinder_sprite.texture = _npc_frames[int(floor(_anim_time * 5.2)) % _npc_frames.size()]


func _apply_safe_area() -> void:
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	var win: Vector2i = DisplayServer.window_get_size()
	if win.x <= 0 or win.y <= 0:
		return
	safe_margin.add_theme_constant_override("margin_left", maxi(24, safe.position.x))
	safe_margin.add_theme_constant_override("margin_top", maxi(20, safe.position.y))
	safe_margin.add_theme_constant_override("margin_right", maxi(24, win.x - safe.end.x))
	safe_margin.add_theme_constant_override("margin_bottom", maxi(20, win.y - safe.end.y))
