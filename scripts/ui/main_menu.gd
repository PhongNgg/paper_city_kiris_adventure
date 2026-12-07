extends Control

@onready var safe_margin: MarginContainer = $SafeMargin
@onready var left_showcase: PanelContainer = $SafeMargin/CenterHBox/LeftShowcase
@onready var bookbinder_sprite: TextureRect = $SafeMargin/CenterHBox/LeftShowcase/ShowcaseBox/StageArea/BookbinderSprite
@onready var btn_forge: Button = $SafeMargin/CenterHBox/LeftShowcase/ShowcaseBox/BtnForge

@onready var title_card: PanelContainer = $SafeMargin/CenterHBox/TitleCard
@onready var btn_continue: Button = $SafeMargin/CenterHBox/TitleCard/TitleVBox/ActionRow/BtnContinue
@onready var btn_new_game: Button = $SafeMargin/CenterHBox/TitleCard/TitleVBox/ActionRow/BtnNewGame

@onready var confirm_modal: ColorRect = $ConfirmModal
@onready var confirm_card: PanelContainer = $ConfirmModal/Card
@onready var confirm_title: Label = $ConfirmModal/Card/VBox/ConfirmTitle
@onready var confirm_body: Label = $ConfirmModal/Card/VBox/ConfirmBody
@onready var btn_confirm_yes: Button = $ConfirmModal/Card/VBox/Row/BtnConfirmYes
@onready var btn_confirm_no: Button = $ConfirmModal/Card/VBox/Row/BtnConfirmNo

var _npc_frames: Array[Texture2D] = []
var _anim_time: float = 0.0
var _btn_sound: TextureButton = null


func _ready() -> void:
	if not GameManager.has_seen_intro:
		get_tree().call_deferred("change_scene_to_file", "res://scenes/ui/story_intro.tscn")
		return
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)

	_apply_papercraft_theme()
	_setup_sound_button()
	_load_showcase_frames()
	_refresh_buttons()

	# Tải trước scene gameplay chạy nền khi đang ở Menu Chính để bấm Chơi vào nhanh hơn
	GameManager.preload_gameplay_scene()

	btn_forge.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -4.0)
		GameManager.go_to_paper_forge()
	)
	left_showcase.gui_input.connect(func(ev: InputEvent):
		if (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
			AudioManager.play_sfx("ui_click", -4.0)
			GameManager.go_to_paper_forge()
	)
	btn_continue.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -4.0)
		var next_lvl := clampi(GameManager.unlocked_level, 1, GameManager.MAX_LEVELS)
		GameManager.start_level(next_lvl, true)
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
	GameManager.start_level(1, true)


func _apply_papercraft_theme() -> void:
	PaperTopHudStyle.style_popup_frame(left_showcase, "pause", 22.0, 20.0)
	PaperTopHudStyle.style_popup_frame(title_card, "pause", 22.0, 20.0)
	PaperTopHudStyle.style_popup_frame(confirm_card, "pause", 24.0, 22.0)

	PaperTopHudStyle.style_button(btn_forge, "gold", 18)
	if btn_forge:
		btn_forge.text = Loc.pick("Lò Rèn", "Forge")

	if confirm_title:
		confirm_title.text = Loc.pick("Bắt đầu hành trình mới?", "Start a New Journey?")
		PaperTopHudStyle.style_label(confirm_title, 26, Color(0.68, 0.16, 0.10, 1.0), Color(1, 1, 1, 0), 0)
	if confirm_body:
		confirm_body.text = Loc.pick("Toàn bộ tiến độ, Xu và Trang bị hiện tại sẽ được đặt lại từ đầu.", "All current progress, Coins, and Gear will be reset.")
		PaperTopHudStyle.style_label(confirm_body, 18, PaperTopHudStyle.INK, Color(1, 1, 1, 0), 0)
	if btn_confirm_yes:
		btn_confirm_yes.text = Loc.pick("Chơi mới", "New Game")
	if btn_confirm_no:
		btn_confirm_no.text = Loc.pick("Hủy", "Cancel")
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
	btn_continue.text = Loc.pick("Chơi tiếp", "Continue")
	btn_continue.disabled = not has_save
	btn_new_game.text = Loc.pick("Chơi mới", "New Game")

	PaperTopHudStyle.style_button(btn_continue, "gold", 18)
	PaperTopHudStyle.style_button(btn_new_game, "gold", 18)


func _load_showcase_frames() -> void:
	_npc_frames.clear()
	for i in range(4):
		var nt := SpriteHelper25D.load_cached_tex("res://assets/textures/npcs/bookbinder/idle_%d.png" % i)
		if nt:
			_npc_frames.append(nt)
	if not _npc_frames.is_empty() and bookbinder_sprite:
		bookbinder_sprite.texture = _npc_frames[0]


func _process(delta: float) -> void:
	_anim_time += delta
	if not _npc_frames.is_empty() and bookbinder_sprite:
		var n_tex := _npc_frames[int(floor(_anim_time * 5.2)) % _npc_frames.size()]
		if bookbinder_sprite.texture != n_tex:
			bookbinder_sprite.texture = n_tex


func _apply_safe_area() -> void:
	PaperTopHudStyle.apply_safe_area(safe_margin, 28, 22, 28, 22, 0.12)
