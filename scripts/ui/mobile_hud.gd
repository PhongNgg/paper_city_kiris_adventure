extends CanvasLayer

@onready var safe_margin: MarginContainer = $SafeMargin
@onready var root_ctrl: Control = $SafeMargin/Root
@onready var top_hud_panel: PanelContainer = $SafeMargin/Root/TopHudPanel
@onready var top_bar: HBoxContainer = $SafeMargin/Root/TopHudPanel/TopBar
@onready var btn_menu: Button = $SafeMargin/Root/TopHudPanel/TopBar/BtnMenu
@onready var stats_box: HBoxContainer = $SafeMargin/Root/TopHudPanel/TopBar/Stats
@onready var coins_label: Label = $SafeMargin/Root/TopHudPanel/TopBar/Stats/CoinsLabel
@onready var hearts_label: Label = $SafeMargin/Root/TopHudPanel/TopBar/Stats/HeartsLabel
@onready var jade_label: Label = $SafeMargin/Root/TopHudPanel/TopBar/Stats/JadeLabel

@onready var boss_banner: PanelContainer = $SafeMargin/Root/BossBanner
@onready var boss_hbox: HBoxContainer = $SafeMargin/Root/BossBanner/HBox

@onready var story_banner: PanelContainer = $SafeMargin/Root/StoryBanner
@onready var story_hbox: HBoxContainer = $SafeMargin/Root/StoryBanner/HBox
@onready var story_portrait: TextureRect = $SafeMargin/Root/StoryBanner/HBox/Portrait
@onready var story_speaker: Label = $SafeMargin/Root/StoryBanner/HBox/VBox/Speaker
@onready var story_text: Label = $SafeMargin/Root/StoryBanner/HBox/VBox/Message

@onready var victory_panel: PanelContainer = $SafeMargin/Root/UpgradeShopPanel
@onready var victory_vbox: VBoxContainer = $SafeMargin/Root/UpgradeShopPanel/VBox
@onready var victory_summary: Label = $SafeMargin/Root/UpgradeShopPanel/VBox/Summary
@onready var victory_footer: HBoxContainer = $SafeMargin/Root/UpgradeShopPanel/VBox/Footer
@onready var btn_next_level: Button = $SafeMargin/Root/UpgradeShopPanel/VBox/Footer/BtnNextLevel

@onready var bottom_left: Control = $SafeMargin/Root/BottomLeft
@onready var bottom_right: Control = $SafeMargin/Root/BottomRight
@onready var btn_jump_left: TouchScreenButton = $SafeMargin/Root/BottomLeft/BtnJumpLeft
@onready var btn_left: TouchScreenButton = $SafeMargin/Root/BottomLeft/BtnLeft
@onready var btn_right: TouchScreenButton = $SafeMargin/Root/BottomLeft/BtnRight
@onready var btn_dash: TouchScreenButton = $SafeMargin/Root/BottomRight/BtnDash
@onready var btn_jump: TouchScreenButton = $SafeMargin/Root/BottomRight/BtnJump
@onready var btn_attack: TouchScreenButton = $SafeMargin/Root/BottomRight/BtnAttack
@onready var btn_swap: TouchScreenButton = $SafeMargin/Root/BottomRight/BtnSwap

var _story_timer: float = 0.0
var _boss_warn_timer: float = 0.0
var _was_boss_active: bool = false
var _victory_was_boss_rush: bool = false

var _btn_pause_top: TextureButton = null
var _btn_sound_top: TextureButton = null
var _player_hp_bar: ProgressBar = null
var _player_hp_lbl: Label = null
var _player_hp_is_red: bool = false

var _shield_label: Label = null
var _cranes_label: Label = null
var _powerup_label: Label = null
var _powerup_pill: PanelContainer = null

var _heart_icons: Array[TextureRect] = []
var _crane_icons: Array[TextureRect] = []
var _tex_heart_full: Texture2D = null
var _tex_heart_empty: Texture2D = null
var _tex_crane_found: Texture2D = null
var _tex_crane_empty: Texture2D = null

var _boss_portrait_rect: TextureRect = null
var _boss_bar: ProgressBar = null
var _boss_label: Label = null
var _boss_warn_banner: TextureRect = null
var _boss_warn_lbl: Label = null
var _story_portrait_wrap: Control = null

var _attack_weapon_icon: TextureRect = null
var _attack_badge_bg: TextureRect = null
var _attack_ribbon_lbl: Label = null
var _swap_weapon_icon: TextureRect = null

var _pause_modal: ColorRect = null
var _btn_pause_sound: TextureButton = null
var _vol_slider: HSlider = null
var _vol_dirty: bool = false
var _defeat_modal: ColorRect = null
var _defeat_body_lbl: Label = null


func _ready() -> void:
	PaperTopHudStyle.apply_safe_area(safe_margin, 24, 18, 24, 18, 0.0)
	get_viewport().size_changed.connect(_apply_safe_area)

	# Pre-cache portrait của Boss chương hiện tại và Kiri để không khựng khi bật hội thoại giữa màn
	SpriteHelper25D.load_cached_tex("res://assets/textures/rendered/boss_ch%d.png" % clampi(GameManager.get_current_chapter(), 1, 5))

	_apply_papercraft_hud_theme()
	_build_pause_and_defeat_modals()
	_setup_papercraft_touch_buttons()

	GameManager.coins_changed.connect(_on_coins_changed)
	GameManager.player_hp_changed.connect(_on_player_hp_changed)
	GameManager.hearts_changed.connect(_on_hearts_changed)
	GameManager.shield_changed.connect(_on_shield_changed)
	GameManager.jade_shards_changed.connect(_on_jade_changed)
	GameManager.weapons_changed.connect(_on_weapons_changed)
	GameManager.upgrades_changed.connect(_on_upgrades_changed)
	GameManager.boss_hp_changed.connect(_on_boss_hp_changed)
	GameManager.story_message_requested.connect(_show_story)
	GameManager.level_victory.connect(_on_level_victory)
	GameManager.player_defeated.connect(_on_player_defeated)
	GameManager.cranes_changed.connect(_on_cranes_changed)
	GameManager.powerup_changed.connect(_on_powerup_changed)
	AudioManager.audio_settings_changed.connect(_on_audio_settings_changed)

	btn_menu.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -5.0)
		GameManager.go_to_paper_forge()
	)
	story_banner.gui_input.connect(func(ev: InputEvent):
		if (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
			story_banner.visible = false
	)
	btn_next_level.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -4.0)
		if _victory_was_boss_rush:
			GameManager.go_to_paper_forge()
		else:
			GameManager.go_to_world_map_transition()
	)

	_on_coins_changed(GameManager.get_display_coins())
	_on_player_hp_changed(GameManager.player_hp, GameManager.get_max_player_hp())
	_on_hearts_changed(GameManager.player_hearts, GameManager.MAX_HEARTS)
	_on_shield_changed(GameManager.shield_charges, GameManager.get_max_shield_charges(), GameManager.shield_level)
	_on_jade_changed(GameManager.jade_shards)
	_on_cranes_changed(GameManager.current_level_cranes, GameManager.get_total_cranes_collected())
	_on_weapons_changed(GameManager.weapons, GameManager.active_weapon_index)
	_on_audio_settings_changed(AudioManager.is_muted, AudioManager.master_volume)

	boss_banner.visible = false
	story_banner.visible = false
	victory_panel.visible = false


func _exit_tree() -> void:
	if get_tree():
		get_tree().paused = false


func _load_ui_tex(rel_path: String) -> Texture2D:
	return PaperTopHudStyle.load_tex(rel_path)


func _wrap_hearts_pill(lbl: Label) -> PanelContainer:
	var built := PaperTopHudStyle.build_stat_pill("", PaperTopHudStyle.CREAM_TEXT, lbl, 18)
	var pill := built["panel"] as PanelContainer
	var hb := built["hbox"] as HBoxContainer
	hb.add_theme_constant_override("separation", 4)
	if lbl:
		lbl.visible = false
	_tex_heart_full = _load_ui_tex("hud/hud_heart_full.png")
	_tex_heart_empty = _load_ui_tex("hud/hud_heart_empty.png")
	_heart_icons.clear()
	for _i in range(GameManager.MAX_HEARTS):
		var hic := TextureRect.new()
		hic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hic.custom_minimum_size = Vector2(28, 28)
		hic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		hic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hic.texture = _tex_heart_full
		hb.add_child(hic)
		_heart_icons.append(hic)
	return pill


func _build_cranes_pill() -> PanelContainer:
	_cranes_label = Label.new()
	var built := PaperTopHudStyle.build_stat_pill("", PaperTopHudStyle.GOLD_TEXT, _cranes_label, 19)
	var pill := built["panel"] as PanelContainer
	var hb := built["hbox"] as HBoxContainer
	hb.add_theme_constant_override("separation", 3)
	_tex_crane_found = _load_ui_tex("hud/hud_crane_found.png")
	_tex_crane_empty = _load_ui_tex("hud/hud_crane_empty.png")
	_crane_icons.clear()
	for i in range(3):
		var cic := TextureRect.new()
		cic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cic.custom_minimum_size = Vector2(26, 26)
		cic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		cic.texture = _tex_crane_empty
		hb.add_child(cic)
		hb.move_child(cic, i)
		_crane_icons.append(cic)
	return pill


func _apply_papercraft_hud_theme() -> void:
	var ink := PaperTopHudStyle.INK

	PaperTopHudStyle.style_top_bar_panel(top_hud_panel, 0.0, 0.0)
	if top_hud_panel:
		top_hud_panel.offset_bottom = 54.0

	if top_bar:
		top_bar.add_theme_constant_override("separation", 8)
		_btn_pause_top = PaperTopHudStyle.make_icon_button("touch_controls/touch_btn_pause.png", Vector2(46, 46))
		_btn_pause_top.name = "BtnPause"
		_btn_pause_top.pressed.connect(_open_pause_modal)
		top_bar.add_child(_btn_pause_top)
		top_bar.move_child(_btn_pause_top, 0)

		_btn_sound_top = PaperTopHudStyle.make_icon_button("touch_controls/touch_btn_sound_on.png", Vector2(46, 46))
		_btn_sound_top.name = "BtnSound"
		_btn_sound_top.pressed.connect(_toggle_sound_from_hud)
		top_bar.add_child(_btn_sound_top)
		top_bar.move_child(_btn_sound_top, 1)

	if btn_menu:
		btn_menu.icon = _load_ui_tex("forge_kit/ui_btn_world_map.png")
		btn_menu.text = "Lò Rèn"
		btn_menu.expand_icon = true
		btn_menu.custom_minimum_size = Vector2(128, 46)
		PaperTopHudStyle.style_button(btn_menu, "blue", 16)

	if top_bar:
		var hp_built := PaperTopHudStyle.build_hp_bar(196.0, 38.0, false, 15)
		var hp_panel := hp_built["panel"] as PanelContainer
		hp_panel.name = "PlayerHpPanel"
		_player_hp_bar = hp_built["bar"] as ProgressBar
		_player_hp_lbl = hp_built["label"] as Label
		top_bar.add_child(hp_panel)
		top_bar.move_child(hp_panel, 3)

	if stats_box:
		stats_box.add_theme_constant_override("separation", 12)
		var pills: Array[PanelContainer] = []
		pills.append(_wrap_hearts_pill(hearts_label))

		_shield_label = Label.new()
		pills.append(PaperTopHudStyle.build_stat_pill("hud/hud_shield_charge.png", PaperTopHudStyle.SKY_TEXT, _shield_label, 19)["panel"] as PanelContainer)
		pills.append(PaperTopHudStyle.build_stat_pill("forge_kit/ui_icon_coin.png", PaperTopHudStyle.GOLD_TEXT, coins_label, 20)["panel"] as PanelContainer)
		pills.append(PaperTopHudStyle.build_stat_pill("forge_kit/ui_icon_jade.png", PaperTopHudStyle.JADE_TEXT, jade_label, 20)["panel"] as PanelContainer)
		pills.append(_build_cranes_pill())

		_powerup_label = Label.new()
		var p_built := PaperTopHudStyle.build_stat_pill("forge_kit/ui_star_filled.png", PaperTopHudStyle.SKY_TEXT, _powerup_label, 17)
		_powerup_pill = p_built["panel"] as PanelContainer
		_powerup_pill.visible = false
		pills.append(_powerup_pill)

		for p in pills:
			stats_box.add_child(p)

	if boss_banner and boss_hbox:
		PaperTopHudStyle.style_top_bar_panel(boss_banner, 0.0, 0.0)
		boss_banner.offset_left = -265.0
		boss_banner.offset_right = 265.0
		boss_banner.offset_top = 56.0
		boss_banner.offset_bottom = 104.0

		var bp_built := PaperTopHudStyle.build_framed_portrait(Vector2(48, 50))
		_boss_portrait_rect = bp_built["portrait"] as TextureRect
		var default_boss_tex := SpriteHelper25D.load_cached_tex("res://assets/textures/items_charms/endgame/icon_boss_rush.png")
		if default_boss_tex:
			_boss_portrait_rect.texture = default_boss_tex
		boss_hbox.add_child(bp_built["root"] as Control)

		var bb_built := PaperTopHudStyle.build_hp_bar(430.0, 42.0, true, 16)
		var bb_panel := bb_built["panel"] as PanelContainer
		bb_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_boss_bar = bb_built["bar"] as ProgressBar
		_boss_label = bb_built["label"] as Label
		boss_hbox.add_child(bb_panel)

	if root_ctrl:
		_boss_warn_banner = TextureRect.new()
		_boss_warn_banner.name = "BossWarningBanner"
		_boss_warn_banner.visible = false
		_boss_warn_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_boss_warn_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
		_boss_warn_banner.offset_left = -210.0
		_boss_warn_banner.offset_top = 104.0
		_boss_warn_banner.offset_right = 210.0
		_boss_warn_banner.offset_bottom = 290.0
		_boss_warn_banner.pivot_offset = Vector2(210.0, 40.0)
		_boss_warn_banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_boss_warn_banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_boss_warn_banner.texture = _load_ui_tex("popups/popup_boss_warning_banner.png")
		_boss_warn_lbl = Label.new()
		_boss_warn_lbl.anchor_left = 0.14
		_boss_warn_lbl.anchor_top = 0.08
		_boss_warn_lbl.anchor_right = 0.86
		_boss_warn_lbl.anchor_bottom = 0.36
		_boss_warn_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_boss_warn_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		PaperTopHudStyle.style_label(_boss_warn_lbl, 19, PaperTopHudStyle.GOLD_TEXT, ink, 4)
		_boss_warn_banner.add_child(_boss_warn_lbl)
		root_ctrl.add_child(_boss_warn_banner)

	if story_banner:
		PaperTopHudStyle.style_popup_frame(story_banner, "dialogue", 18.0, 14.0)
		story_banner.mouse_filter = Control.MOUSE_FILTER_STOP
		story_banner.offset_left = -340.0
		story_banner.offset_right = 340.0
		story_banner.offset_top = 62.0
		story_banner.offset_bottom = 164.0
		if story_portrait and story_hbox:
			var sp_built := PaperTopHudStyle.build_framed_portrait(Vector2(68, 70))
			_story_portrait_wrap = sp_built["root"] as Control
			story_hbox.remove_child(story_portrait)
			var inner_slot := sp_built["portrait"] as TextureRect
			inner_slot.visible = false
			story_portrait.anchor_left = 0.20
			story_portrait.anchor_top = 0.21
			story_portrait.anchor_right = 0.80
			story_portrait.anchor_bottom = 0.79
			story_portrait.offset_left = 0.0
			story_portrait.offset_top = 0.0
			story_portrait.offset_right = 0.0
			story_portrait.offset_bottom = 0.0
			story_portrait.custom_minimum_size = Vector2.ZERO
			_story_portrait_wrap.add_child(story_portrait)
			_story_portrait_wrap.move_child(story_portrait, 0)
			story_hbox.add_child(_story_portrait_wrap)
			story_hbox.move_child(_story_portrait_wrap, 0)
		if story_speaker:
			PaperTopHudStyle.style_label(story_speaker, 18, Color(0.58, 0.18, 0.12, 1.0), Color(1, 1, 1, 0), 0)
		if story_text:
			PaperTopHudStyle.style_label(story_text, 17, ink, Color(1, 1, 1, 0), 0)

	if victory_panel:
		var vic_sb := PaperTopHudStyle.make_9slice(
			"popups/popup_victory_frame.png",
			0.0, 0.0, 0.0, 0.0,
			52.0, 52.0, 120.0, 42.0
		)
		victory_panel.add_theme_stylebox_override("panel", vic_sb)
		victory_panel.offset_left = -235.0
		victory_panel.offset_right = 235.0
		victory_panel.offset_top = -238.0
		victory_panel.offset_bottom = 238.0

		if victory_vbox:
			victory_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
			victory_vbox.add_theme_constant_override("separation", 12)
			var rib_wrap := PanelContainer.new()
			PaperTopHudStyle.style_popup_frame(rib_wrap, "reward_ribbon", 26.0, 8.0)
			var rib_lbl := Label.new()
			rib_lbl.text = "CHIẾN THẮNG!"
			rib_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			PaperTopHudStyle.style_label(rib_lbl, 20, PaperTopHudStyle.CREAM_TEXT, ink, 3)
			rib_wrap.add_child(rib_lbl)
			victory_vbox.add_child(rib_wrap)
			victory_vbox.move_child(rib_wrap, 0)

		if victory_footer:
			var btn_replay_vic := PaperTopHudStyle.make_icon_button("buttons/btn_retry_loop.png", Vector2(54, 54))
			btn_replay_vic.name = "BtnReplayLevel"
			btn_replay_vic.pressed.connect(func():
				AudioManager.play_sfx("ui_click", -4.0)
				victory_panel.visible = false
				GameManager.restart_current_level()
			)
			victory_footer.add_child(btn_replay_vic)
			victory_footer.move_child(btn_replay_vic, 0)

	if victory_summary:
		PaperTopHudStyle.style_label(victory_summary, 18, ink, Color(1, 1, 1, 0), 0)
		victory_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if btn_next_level:
		btn_next_level.custom_minimum_size = Vector2(230, 56)
		btn_next_level.text = "TIẾP TỤC →"
		PaperTopHudStyle.style_button(btn_next_level, "green", 19)


func _build_pause_and_defeat_modals() -> void:
	# 1. Pause Modal (popup_pause_frame.png + ui_slider_track_knob.png + btn_close_x + btn_retry_loop)
	_pause_modal = ColorRect.new()
	_pause_modal.name = "PauseModal"
	_pause_modal.visible = false
	_pause_modal.process_mode = Node.PROCESS_MODE_ALWAYS
	_pause_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_modal.color = Color(0.06, 0.02, 0.01, 0.72)
	add_child(_pause_modal)

	var p_card := PanelContainer.new()
	p_card.set_anchors_preset(Control.PRESET_CENTER)
	p_card.offset_left = -230.0
	p_card.offset_top = -185.0
	p_card.offset_right = 230.0
	p_card.offset_bottom = 185.0
	PaperTopHudStyle.style_popup_frame(p_card, "pause", 28.0, 24.0)
	_pause_modal.add_child(p_card)

	var p_vbox := VBoxContainer.new()
	p_vbox.add_theme_constant_override("separation", 12)
	p_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	p_card.add_child(p_vbox)

	var p_head := HBoxContainer.new()
	p_head.alignment = BoxContainer.ALIGNMENT_CENTER
	p_vbox.add_child(p_head)

	var p_title := Label.new()
	p_title.text = "TẠM DỪNG"
	p_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	PaperTopHudStyle.style_label(p_title, 26, PaperTopHudStyle.INK, Color(1, 1, 1, 0), 0)
	p_head.add_child(p_title)

	var btn_close_p := PaperTopHudStyle.make_icon_button("buttons/btn_close_x.png", Vector2(44, 44))
	btn_close_p.pressed.connect(_close_pause_modal)
	p_head.add_child(btn_close_p)

	var aud_row := HBoxContainer.new()
	aud_row.add_theme_constant_override("separation", 12)
	aud_row.alignment = BoxContainer.ALIGNMENT_CENTER
	p_vbox.add_child(aud_row)

	_btn_pause_sound = PaperTopHudStyle.make_icon_button("touch_controls/touch_btn_sound_on.png", Vector2(46, 46))
	_btn_pause_sound.pressed.connect(_toggle_sound_from_hud)
	aud_row.add_child(_btn_pause_sound)

	_vol_slider = HSlider.new()
	_vol_slider.min_value = 0.0
	_vol_slider.max_value = 1.0
	_vol_slider.step = 0.02
	_vol_slider.value = AudioManager.master_volume
	_vol_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vol_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_vol_slider.custom_minimum_size = Vector2(220, 38)
	PaperTopHudStyle.style_volume_slider(_vol_slider)
	_vol_slider.value_changed.connect(func(val: float):
		AudioManager.set_master_volume(val)
		_vol_dirty = true
	)
	_vol_slider.drag_ended.connect(func(_changed: bool):
		if _vol_dirty:
			_vol_dirty = false
			GameManager.save_progress()
	)
	aud_row.add_child(_vol_slider)

	var btn_resume := Button.new()
	btn_resume.text = "TIẾP TỤC CHƠI"
	btn_resume.custom_minimum_size = Vector2(320, 52)
	PaperTopHudStyle.style_button(btn_resume, "green", 19)
	btn_resume.pressed.connect(_close_pause_modal)
	p_vbox.add_child(btn_resume)

	var mid_row := HBoxContainer.new()
	mid_row.add_theme_constant_override("separation", 10)
	mid_row.alignment = BoxContainer.ALIGNMENT_CENTER
	p_vbox.add_child(mid_row)

	var btn_p_retry := PaperTopHudStyle.make_icon_button("buttons/btn_retry_loop.png", Vector2(52, 52))
	btn_p_retry.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -4.0)
		_pause_modal.visible = false
		GameManager.restart_current_level()
	)
	mid_row.add_child(btn_p_retry)

	var btn_p_forge := Button.new()
	btn_p_forge.text = "VỀ LÒ RÈN"
	btn_p_forge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_p_forge.custom_minimum_size = Vector2(160, 50)
	PaperTopHudStyle.style_button(btn_p_forge, "blue", 18)
	btn_p_forge.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -4.0)
		_pause_modal.visible = false
		GameManager.go_to_paper_forge()
	)
	mid_row.add_child(btn_p_forge)

	var btn_p_menu := Button.new()
	btn_p_menu.text = "MENU CHÍNH"
	btn_p_menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_p_menu.custom_minimum_size = Vector2(140, 50)
	PaperTopHudStyle.style_button(btn_p_menu, "red", 18)
	btn_p_menu.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -4.0)
		_pause_modal.visible = false
		GameManager.discard_run_coins(true)
		GameManager.boss_rush_mode = false
		GameManager.load_level_async("res://scenes/ui/main_menu.tscn")
	)
	mid_row.add_child(btn_p_menu)

	# 2. Defeat Modal (popup_defeat_frame.png)
	_defeat_modal = ColorRect.new()
	_defeat_modal.name = "DefeatModal"
	_defeat_modal.visible = false
	_defeat_modal.process_mode = Node.PROCESS_MODE_ALWAYS
	_defeat_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_defeat_modal.color = Color(0.08, 0.02, 0.01, 0.78)
	add_child(_defeat_modal)

	var d_card := PanelContainer.new()
	d_card.set_anchors_preset(Control.PRESET_CENTER)
	d_card.offset_left = -240.0
	d_card.offset_top = -165.0
	d_card.offset_right = 240.0
	d_card.offset_bottom = 165.0
	PaperTopHudStyle.style_popup_frame(d_card, "defeat", 36.0, 32.0)
	_defeat_modal.add_child(d_card)

	var d_vbox := VBoxContainer.new()
	d_vbox.add_theme_constant_override("separation", 14)
	d_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	d_card.add_child(d_vbox)

	var d_title := Label.new()
	d_title.text = "KIRI GỤC NGÃ!"
	d_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	PaperTopHudStyle.style_label(d_title, 28, Color(0.98, 0.34, 0.24, 1.0), PaperTopHudStyle.INK, 4)
	d_vbox.add_child(d_title)

	_defeat_body_lbl = Label.new()
	_defeat_body_lbl.text = "Hết 3 Tim Giấy! Hãy thử lại hoặc về Lò Rèn nâng cấp trang bị."
	_defeat_body_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_defeat_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	PaperTopHudStyle.style_label(_defeat_body_lbl, 18, PaperTopHudStyle.CREAM_TEXT, PaperTopHudStyle.INK, 3)
	d_vbox.add_child(_defeat_body_lbl)

	var d_row := HBoxContainer.new()
	d_row.add_theme_constant_override("separation", 12)
	d_row.alignment = BoxContainer.ALIGNMENT_CENTER
	d_vbox.add_child(d_row)

	var btn_d_retry_ic := PaperTopHudStyle.make_icon_button("buttons/btn_retry_loop.png", Vector2(54, 54))
	btn_d_retry_ic.pressed.connect(_retry_from_defeat)
	d_row.add_child(btn_d_retry_ic)

	var btn_d_retry := Button.new()
	btn_d_retry.text = "THỬ LẠI"
	btn_d_retry.custom_minimum_size = Vector2(170, 52)
	PaperTopHudStyle.style_button(btn_d_retry, "green", 19)
	btn_d_retry.pressed.connect(_retry_from_defeat)
	d_row.add_child(btn_d_retry)

	var btn_d_forge := Button.new()
	btn_d_forge.text = "LÒ RÈN"
	btn_d_forge.custom_minimum_size = Vector2(146, 52)
	PaperTopHudStyle.style_button(btn_d_forge, "blue", 18)
	btn_d_forge.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -4.0)
		_defeat_modal.visible = false
		GameManager.go_to_paper_forge()
	)
	d_row.add_child(btn_d_forge)


func _open_pause_modal() -> void:
	if victory_panel.visible or (_defeat_modal and _defeat_modal.visible):
		return
	AudioManager.play_sfx("ui_click", -5.0)
	if _vol_slider:
		_vol_slider.set_value_no_signal(AudioManager.master_volume)
	if _pause_modal:
		_pause_modal.visible = true
	if get_tree():
		get_tree().paused = true


func _close_pause_modal() -> void:
	AudioManager.play_sfx("ui_click", -5.0)
	if _vol_dirty:
		_vol_dirty = false
		GameManager.save_progress()
	if _pause_modal:
		_pause_modal.visible = false
	if get_tree():
		get_tree().paused = false


func _retry_from_defeat() -> void:
	AudioManager.play_sfx("ui_click", -4.0)
	if _defeat_modal:
		_defeat_modal.visible = false
	GameManager.restart_current_level()


func _toggle_sound_from_hud() -> void:
	AudioManager.toggle_mute()
	if not AudioManager.is_muted:
		AudioManager.play_sfx("ui_click", -5.0)
	GameManager.save_progress()


func _on_audio_settings_changed(muted: bool, volume: float) -> void:
	var icon_path := "touch_controls/touch_btn_sound_off.png" if (muted or volume <= 0.005) else "touch_controls/touch_btn_sound_on.png"
	var tex := _load_ui_tex(icon_path)
	if _btn_sound_top:
		_btn_sound_top.texture_normal = tex
	if _btn_pause_sound:
		_btn_pause_sound.texture_normal = tex
	if _vol_slider and not is_equal_approx(_vol_slider.value, volume):
		_vol_slider.set_value_no_signal(volume)


func _apply_touch_btn(btn: TouchScreenButton, tex_file: String, pos: Vector2, sc: Vector2, alpha: float = 0.96, hide_lbl: bool = true) -> void:
	if btn == null:
		return
	var t_norm := _load_ui_tex(tex_file)
	if t_norm:
		btn.texture_normal = t_norm
		btn.texture_pressed = t_norm
		var cs := btn.shape as CircleShape2D
		if cs == null:
			cs = CircleShape2D.new()
			btn.shape = cs
		cs.radius = t_norm.get_size().x * 0.48
		btn.shape_centered = true
	btn.position = pos
	btn.scale = sc
	btn.modulate = Color(1, 1, 1, alpha)
	if not btn.has_meta("press_bound"):
		btn.set_meta("press_bound", true)
		btn.pressed.connect(func():
			btn.modulate = Color(0.80, 0.76, 0.72, btn.modulate.a)
		)
		btn.released.connect(func():
			btn.modulate = Color(1.0, 1.0, 1.0, btn.modulate.a)
		)
	if hide_lbl:
		var lbl := btn.get_node_or_null("Lbl") as Label
		if lbl:
			lbl.visible = false


func _set_attack_pressed_visual(is_pressed: bool) -> void:
	if _attack_badge_bg:
		_attack_badge_bg.position = Vector2(6, 12) if is_pressed else Vector2(4, 6)
	if _attack_weapon_icon:
		_attack_weapon_icon.position = Vector2(22, 28) if is_pressed else Vector2(20, 22)
		_attack_weapon_icon.size = Vector2(78, 78) if is_pressed else Vector2(82, 82)
	if _attack_ribbon_lbl:
		_attack_ribbon_lbl.position = Vector2(48, 250) if is_pressed else Vector2(48, 246)


func _setup_papercraft_touch_buttons() -> void:
	if btn_attack:
		_attack_badge_bg = TextureRect.new()
		_attack_badge_bg.name = "WeaponBadgeBg"
		_attack_badge_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_attack_badge_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_attack_badge_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_attack_badge_bg.size = Vector2(114, 114)
		_attack_badge_bg.texture = _load_ui_tex("forge_kit/ui_socket_charm.png")
		btn_attack.add_child(_attack_badge_bg)

		_attack_weapon_icon = TextureRect.new()
		_attack_weapon_icon.name = "ActiveWeaponIcon"
		_attack_weapon_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_attack_weapon_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_attack_weapon_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		btn_attack.add_child(_attack_weapon_icon)

		_attack_ribbon_lbl = btn_attack.get_node_or_null("Lbl") as Label
		if _attack_ribbon_lbl:
			_attack_ribbon_lbl.size = Vector2(210, 44)
			_attack_ribbon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_attack_ribbon_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			PaperTopHudStyle.style_label(_attack_ribbon_lbl, 30, PaperTopHudStyle.CREAM_TEXT, PaperTopHudStyle.INK, 6)
			_attack_ribbon_lbl.text = "ĐÁNH"
			btn_attack.move_child(_attack_ribbon_lbl, btn_attack.get_child_count() - 1)

		_set_attack_pressed_visual(false)
		btn_attack.pressed.connect(func(): _set_attack_pressed_visual(true))
		btn_attack.released.connect(func(): _set_attack_pressed_visual(false))

	if btn_swap:
		_swap_weapon_icon = TextureRect.new()
		_swap_weapon_icon.name = "SwapWeaponIcon"
		_swap_weapon_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_swap_weapon_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_swap_weapon_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_swap_weapon_icon.position = Vector2(48, 46)
		_swap_weapon_icon.size = Vector2(182, 182)
		btn_swap.add_child(_swap_weapon_icon)

		var swap_cycle := TextureRect.new()
		swap_cycle.mouse_filter = Control.MOUSE_FILTER_IGNORE
		swap_cycle.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		swap_cycle.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		swap_cycle.position = Vector2(182, 184)
		swap_cycle.size = Vector2(96, 96)
		swap_cycle.texture = _load_ui_tex("buttons/btn_retry_loop.png")
		btn_swap.add_child(swap_cycle)

	_layout_touch_controls()


func _layout_touch_controls() -> void:
	var k := PaperTopHudStyle.get_touch_scale(self)
	var vp := get_viewport().get_visible_rect().size if get_viewport() else Vector2(1280.0, 720.0)
	var extra_wide_x := clampf((vp.x - 1280.0) * 0.22, 0.0, 96.0)
	var edge_inset_x := 64.0 + extra_wide_x
	var edge_inset_bottom := 44.0

	if bottom_left:
		var bl_w := 304.0 * k
		var bl_h := 288.0 * k
		bottom_left.offset_left = edge_inset_x
		bottom_left.offset_right = edge_inset_x + bl_w
		bottom_left.offset_bottom = -edge_inset_bottom
		bottom_left.offset_top = -(edge_inset_bottom + bl_h)

	if bottom_right:
		var br_w := 356.0 * k
		var br_h := 314.0 * k
		bottom_right.offset_right = -edge_inset_x
		bottom_right.offset_left = -(edge_inset_x + br_w)
		bottom_right.offset_bottom = -edge_inset_bottom
		bottom_right.offset_top = -(edge_inset_bottom + br_h)

	_apply_touch_btn(btn_jump_left, "touch_controls/touch_btn_jump.png", Vector2(88, 8) * k, Vector2(0.40, 0.40) * k, 0.96)
	_apply_touch_btn(btn_left, "touch_controls/touch_btn_left.png", Vector2(0, 148) * k, Vector2(0.465, 0.465) * k, 0.96)
	_apply_touch_btn(btn_right, "touch_controls/touch_btn_right.png", Vector2(162, 148) * k, Vector2(0.465, 0.465) * k, 0.96)
	_apply_touch_btn(btn_dash, "touch_controls/touch_btn_dash.png", Vector2(46, 54) * k, Vector2(0.37, 0.37) * k, 0.96)
	_apply_touch_btn(btn_swap, "forge_kit/ui_slot_weapon.png", Vector2(176, 0) * k, Vector2(0.34, 0.34) * k, 0.96)
	_apply_touch_btn(btn_jump, "touch_controls/touch_btn_jump.png", Vector2(34, 176) * k, Vector2(0.43, 0.43) * k, 0.96)
	_apply_touch_btn(btn_attack, "touch_controls/touch_btn_attack.png", Vector2(180, 86) * k, Vector2(0.54, 0.54) * k, 1.0, false)


func _process(delta: float) -> void:
	if story_banner.visible:
		_story_timer -= delta
		if _story_timer <= 0.0:
			story_banner.visible = false
	if _boss_warn_banner and _boss_warn_banner.visible:
		_boss_warn_timer -= delta
		if _boss_warn_timer <= 0.0:
			_boss_warn_banner.visible = false
	if btn_dash:
		var pl := GameManager.get_player()
		if pl and pl.has_method("is_dash_on_cooldown"):
			var target_a := 0.42 if pl.is_dash_on_cooldown() else 0.96
			if not is_equal_approx(btn_dash.modulate.a, target_a):
				btn_dash.modulate.a = target_a


func _apply_safe_area() -> void:
	PaperTopHudStyle.apply_safe_area(safe_margin, 24, 18, 24, 18, 0.0)
	_layout_touch_controls()


func _show_story(speaker: String, msg: String, portrait_path: String = "") -> void:
	story_speaker.text = speaker
	story_text.text = msg
	var ptex := SpriteHelper25D.load_cached_tex(portrait_path) if not portrait_path.is_empty() else null
	if ptex != null:
		story_portrait.texture = ptex
		story_portrait.visible = true
		if _story_portrait_wrap:
			_story_portrait_wrap.visible = true
		if boss_banner.visible and _boss_portrait_rect and portrait_path.contains("boss_"):
			_boss_portrait_rect.texture = ptex
	else:
		story_portrait.visible = false
		if _story_portrait_wrap:
			_story_portrait_wrap.visible = false
	story_banner.visible = true
	_story_timer = 5.4


func _on_coins_changed(total: int) -> void:
	coins_label.text = "%d" % total


func _on_player_hp_changed(cur_hp: int, max_hp: int) -> void:
	if _player_hp_bar:
		_player_hp_bar.max_value = maxi(1, max_hp)
		_player_hp_bar.value = clampi(cur_hp, 0, max_hp)
		var is_crit := (float(cur_hp) <= float(maxi(1, max_hp)) * 0.35)
		if is_crit != _player_hp_is_red:
			_player_hp_is_red = is_crit
			PaperTopHudStyle.set_hp_bar_fill(_player_hp_bar, is_crit)
	if _player_hp_lbl:
		_player_hp_lbl.text = "%d/%d" % [cur_hp, max_hp]


func _on_hearts_changed(hearts: int, max_hearts: int) -> void:
	if hearts_label:
		hearts_label.text = "%s%s" % ["♥".repeat(hearts), "♡".repeat(maxi(0, max_hearts - hearts))]
	for i in range(_heart_icons.size()):
		_heart_icons[i].texture = _tex_heart_full if i < hearts else _tex_heart_empty


func _on_shield_changed(charges: int, max_charges: int, _shield_level: int) -> void:
	if _shield_label:
		_shield_label.text = "%d/%d" % [charges, max_charges]


func _on_jade_changed(total: int) -> void:
	jade_label.text = "%d/5" % total


func _on_cranes_changed(in_level: int, _total_all: int) -> void:
	if _cranes_label:
		_cranes_label.text = "%d/3" % in_level
	for i in range(_crane_icons.size()):
		_crane_icons[i].texture = _tex_crane_found if i < in_level else _tex_crane_empty


func _on_powerup_changed(active_label: String) -> void:
	if _powerup_label:
		_powerup_label.text = active_label
	if _powerup_pill:
		_powerup_pill.visible = not active_label.is_empty()


func _on_upgrades_changed() -> void:
	_on_weapons_changed(GameManager.weapons, GameManager.active_weapon_index)


func _on_weapons_changed(weapons: Array, active_index: int) -> void:
	var active_w: WeaponData = weapons[active_index] if (active_index >= 0 and active_index < weapons.size()) else null
	var out_of_ammo := (active_w != null and active_w.max_ammo > 0 and active_w.current_ammo <= 0)
	btn_attack.modulate.a = 0.42 if (weapons.is_empty() or out_of_ammo) else 1.0
	if btn_swap:
		btn_swap.modulate.a = 0.38 if weapons.size() <= 1 else 0.96

	if _attack_weapon_icon:
		if active_w != null:
			var lvl := GameManager.get_weapon_level(active_w.weapon_id)
			var wtex := active_w.get_equipment_texture(lvl)
			if _attack_weapon_icon.texture != wtex:
				_attack_weapon_icon.texture = wtex
			_attack_weapon_icon.visible = true
			if _attack_badge_bg:
				_attack_badge_bg.visible = true
		else:
			_attack_weapon_icon.texture = null
			_attack_weapon_icon.visible = false
			if _attack_badge_bg:
				_attack_badge_bg.visible = false

	if _swap_weapon_icon:
		if weapons.size() > 1:
			var next_idx := (active_index + 1) % weapons.size()
			var next_w: WeaponData = weapons[next_idx]
			if next_w != null:
				var stex := next_w.get_equipment_texture(GameManager.get_weapon_level(next_w.weapon_id))
				if _swap_weapon_icon.texture != stex:
					_swap_weapon_icon.texture = stex
				_swap_weapon_icon.visible = true
			else:
				_swap_weapon_icon.visible = false
		elif active_w != null:
			var atex := active_w.get_equipment_texture(GameManager.get_weapon_level(active_w.weapon_id))
			if _swap_weapon_icon.texture != atex:
				_swap_weapon_icon.texture = atex
			_swap_weapon_icon.visible = true
		else:
			_swap_weapon_icon.visible = false

	if _attack_ribbon_lbl:
		var next_lbl := "ĐÁNH"
		if active_w != null:
			var lvl := GameManager.get_weapon_level(active_w.weapon_id)
			var max_a := active_w.get_max_ammo(lvl)
			if max_a > 0:
				next_lbl = "ĐÁNH · %d" % active_w.current_ammo
		if _attack_ribbon_lbl.text != next_lbl:
			_attack_ribbon_lbl.text = next_lbl


func _on_boss_hp_changed(current_hp: int, max_hp: int, boss_name: String) -> void:
	var now_active := current_hp > 0
	boss_banner.visible = now_active
	if now_active and not _was_boss_active and _boss_warn_banner and _boss_warn_lbl:
		_boss_warn_lbl.text = "⚠ CẢNH BÁO BOSS · %s" % boss_name
		_boss_warn_banner.visible = true
		_boss_warn_banner.scale = Vector2(0.82, 0.82)
		_boss_warn_timer = 2.4
		var tw := create_tween()
		tw.tween_property(_boss_warn_banner, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_was_boss_active = now_active

	if _boss_bar:
		_boss_bar.max_value = maxi(1, max_hp)
		_boss_bar.value = clampi(current_hp, 0, max_hp)
	if _boss_label:
		_boss_label.text = "%s  (%d / %d)" % [boss_name, current_hp, max_hp]
	if story_banner:
		var top_y := 112.0 if boss_banner.visible else 62.0
		story_banner.offset_top = top_y
		story_banner.offset_bottom = top_y + 102.0


func _on_player_defeated() -> void:
	if victory_panel.visible:
		return
	AudioManager.play_sfx("hurt", -1.5)
	if _pause_modal:
		_pause_modal.visible = false
	if _defeat_body_lbl:
		if GameManager.boss_rush_mode:
			_defeat_body_lbl.text = "Dừng bước tại Đấu Trường 5 Boss! Thử sức lại hoặc quay về Lò Rèn."
		else:
			_defeat_body_lbl.text = "Hết 3 Tim Giấy tại Màn %d! Thử lại ngay hoặc về Lò Rèn nâng cấp." % GameManager.current_level
	if _defeat_modal:
		_defeat_modal.visible = true
	if get_tree():
		get_tree().paused = true


func _on_level_victory(reward_coins: int, dropped_jade: bool, next_path: String) -> void:
	if get_tree():
		get_tree().paused = false
	if _pause_modal:
		_pause_modal.visible = false
	if _defeat_modal:
		_defeat_modal.visible = false
	AudioManager.play_sfx("victory", -2.5)
	_victory_was_boss_rush = (next_path == "boss_rush")
	var jade_msg := "\n+1 MẢNH NGỌC BỘI!" if dropped_jade else ""
	var crane_msg := " | Hạc Giấy: %d/3" % GameManager.current_level_cranes
	var coin_msg := "+%d Xu đã lưu kho" % reward_coins if reward_coins > 0 else "Đã giữ kỷ lục Xu màn này"
	if _victory_was_boss_rush:
		victory_summary.text = "VÔ ĐỊCH ĐẤU TRƯỜNG 5 BOSS!\n%s\nTổng Xu: %d" % [coin_msg, GameManager.coins]
		if btn_next_level:
			btn_next_level.text = "VỀ LÒ RÈN →"
	else:
		victory_summary.text = "HOÀN THÀNH MÀN %d!\n%s%s\nTổng Xu: %d%s" % [GameManager.current_level, coin_msg, crane_msg, GameManager.coins, jade_msg]
		if btn_next_level:
			btn_next_level.text = "BẢN ĐỒ & LÒ RÈN →"
	victory_panel.visible = true
