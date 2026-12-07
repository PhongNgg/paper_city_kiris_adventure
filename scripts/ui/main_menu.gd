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
var _btn_sound: TextureButton = null


func _ready() -> void:
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)

	_apply_papercraft_theme()
	_setup_sound_button()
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
	PaperTopHudStyle.style_popup_frame(left_showcase, "pause", 22.0, 20.0)
	PaperTopHudStyle.style_popup_frame(title_card, "pause", 24.0, 22.0)
	PaperTopHudStyle.style_popup_frame(confirm_card, "pause", 24.0, 22.0)

	PaperTopHudStyle.style_dark_pill(progress_pill, 18.0, 8.0)
	PaperTopHudStyle.style_label(main_title, 46, PaperTopHudStyle.GOLD_TEXT, PaperTopHudStyle.INK, 5)
	PaperTopHudStyle.style_label(sub_title, 22, PaperTopHudStyle.INK, Color(1, 1, 1, 0), 0)
	PaperTopHudStyle.style_label(progress_lbl, 17, PaperTopHudStyle.CREAM_TEXT, PaperTopHudStyle.INK, 2)
	PaperTopHudStyle.style_label(showcase_caption, 18, PaperTopHudStyle.INK, Color(1, 1, 1, 0), 0)

	if confirm_title:
		PaperTopHudStyle.style_label(confirm_title, 26, Color(0.68, 0.16, 0.10, 1.0), Color(1, 1, 1, 0), 0)
	if confirm_body:
		PaperTopHudStyle.style_label(confirm_body, 18, PaperTopHudStyle.INK, Color(1, 1, 1, 0), 0)
	PaperTopHudStyle.style_button(btn_confirm_yes, "red", 20)
	PaperTopHudStyle.style_button(btn_confirm_no, "blue", 20)


func _setup_sound_button() -> void:
	_btn_sound = PaperTopHudStyle.make_icon_button("touch_controls/touch_btn_sound_on.png", Vector2(54, 54))
	_btn_sound.name = "BtnSound"
	_btn_sound.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_btn_sound.offset_left = -76.0
	_btn_sound.offset_top = 20.0
	_btn_sound.offset_right = -22.0
	_btn_sound.offset_bottom = 74.0
	add_child(_btn_sound)
	_refresh_sound_icon()
	_btn_sound.pressed.connect(func():
		AudioManager.toggle_mute()
		if not AudioManager.is_muted:
			AudioManager.play_sfx("ui_click", -4.0)
		GameManager.save_progress()
	)
	AudioManager.audio_settings_changed.connect(func(_m: bool, _v: float): _refresh_sound_icon())


func _refresh_sound_icon() -> void:
	if _btn_sound:
		var path := "touch_controls/touch_btn_sound_off.png" if AudioManager.is_muted else "touch_controls/touch_btn_sound_on.png"
		_btn_sound.texture_normal = PaperTopHudStyle.load_tex(path)


func _refresh_buttons() -> void:
	var has_save := GameManager.has_save_data()
	var next_lvl := clampi(GameManager.unlocked_level, 1, GameManager.MAX_LEVELS)
	btn_continue.text = "Chơi tiếp (Màn %d)" % next_lvl
	btn_continue.disabled = not has_save

	if has_save:
		var ch := GameManager.get_chapter_for_level(next_lvl)
		progress_lbl.text = "Màn %d/50 · Chương %d · %d/5 Ngọc · %d Xu" % [next_lvl, ch, GameManager.jade_shards, GameManager.coins]
		PaperTopHudStyle.style_button(btn_continue, "green", 24)
		PaperTopHudStyle.style_button(btn_new_game, "blue", 22)
	else:
		progress_lbl.text = "Hành trình Cắt Giấy 50 Màn · 5 Chương"
		PaperTopHudStyle.style_button(btn_continue, "blue", 22)
		PaperTopHudStyle.style_button(btn_new_game, "green", 24)


func _load_showcase_frames() -> void:
	_kiri_frames.clear()
	_npc_frames.clear()
	var wid := "sword"
	if not GameManager.equipped_weapons.is_empty():
		wid = GameManager.equipped_weapons[0]
	var lvl := GameManager.get_weapon_level(wid)
	for i in range(2):
		var kt := SpriteHelper25D.load_cached_tex("res://assets/textures/kiri_weapons/%s/lv%d/idle_%d.png" % [wid, clampi(lvl, 1, 5), i])
		if kt:
			_kiri_frames.append(kt)
	for i in range(4):
		var nt := SpriteHelper25D.load_cached_tex("res://assets/textures/npcs/bookbinder/idle_%d.png" % i)
		if nt:
			_npc_frames.append(nt)
	if not _kiri_frames.is_empty() and kiri_sprite:
		kiri_sprite.texture = _kiri_frames[0]
	if not _npc_frames.is_empty() and bookbinder_sprite:
		bookbinder_sprite.texture = _npc_frames[0]


func _process(delta: float) -> void:
	_anim_time += delta
	if not _kiri_frames.is_empty() and kiri_sprite:
		var k_tex := _kiri_frames[int(floor(_anim_time * 4.2)) % _kiri_frames.size()]
		if kiri_sprite.texture != k_tex:
			kiri_sprite.texture = k_tex
	if not _npc_frames.is_empty() and bookbinder_sprite:
		var n_tex := _npc_frames[int(floor(_anim_time * 5.2)) % _npc_frames.size()]
		if bookbinder_sprite.texture != n_tex:
			bookbinder_sprite.texture = n_tex


func _apply_safe_area() -> void:
	PaperTopHudStyle.apply_safe_area(safe_margin, 28, 22, 28, 22, 0.12)
