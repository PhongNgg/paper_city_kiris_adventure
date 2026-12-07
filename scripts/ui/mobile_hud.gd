extends CanvasLayer

@onready var safe_margin: MarginContainer = $SafeMargin
@onready var root_ctrl: Control = $SafeMargin/Root
@onready var top_hud_panel: PanelContainer = $SafeMargin/Root/TopHudPanel
@onready var top_bar: HBoxContainer = $SafeMargin/Root/TopHudPanel/TopBar
@onready var btn_menu: Button = $SafeMargin/Root/TopHudPanel/TopBar/BtnMenu
@onready var stats_box: HBoxContainer = $SafeMargin/Root/TopHudPanel/TopBar/Stats
@onready var coins_label: Label = $SafeMargin/Root/TopHudPanel/TopBar/Stats/CoinsLabel
@onready var hearts_label: Label = $SafeMargin/Root/TopHudPanel/TopBar/Stats/HeartsLabel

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
@onready var btn_left: TouchScreenButton = $SafeMargin/Root/BottomLeft/BtnLeft
@onready var btn_right: TouchScreenButton = $SafeMargin/Root/BottomLeft/BtnRight
@onready var btn_jump: TouchScreenButton = $SafeMargin/Root/BottomRight/BtnJump
@onready var btn_attack: TouchScreenButton = $SafeMargin/Root/BottomRight/BtnAttack
@onready var btn_swap: TouchScreenButton = $SafeMargin/Root/BottomRight/BtnSwap

var _story_timer: float = 0.0
var _boss_warn_timer: float = 0.0
var _was_boss_active: bool = false
var _victory_was_boss_rush: bool = false

var _btn_pause_top: TextureButton = null
var _btn_sound_top: TextureButton = null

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
var _boss_warn_banner: Control = null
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
var _vic_coins_lbl: Label = null
var _vic_crane_icons: Array[TextureRect] = []
var _btn_victory_forge: Button = null


func _ready() -> void:
	PaperTopHudStyle.apply_safe_area(safe_margin, 14, 14, 14, 8, 0.0)
	get_viewport().size_changed.connect(_apply_safe_area)

	# Pre-cache portrait của Boss chương hiện tại và Kiri để không khựng khi bật hội thoại giữa màn
	SpriteHelper25D.load_cached_tex("res://assets/textures/rendered/boss_ch%d.png" % clampi(GameManager.get_current_chapter(), 1, 5))

	_apply_papercraft_hud_theme()
	_build_pause_and_defeat_modals()
	_setup_papercraft_touch_buttons()

	GameManager.coins_changed.connect(_on_coins_changed)
	GameManager.hearts_changed.connect(_on_hearts_changed)
	GameManager.shield_changed.connect(_on_shield_changed)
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
	_on_hearts_changed(GameManager.player_hearts, GameManager.MAX_HEARTS)
	_on_shield_changed(GameManager.shield_charges, GameManager.get_max_shield_charges(), GameManager.shield_level)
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
	if _cranes_label:
		_cranes_label.visible = false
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
		btn_menu.icon = SpriteHelper25D.load_cached_tex("res://assets/textures/upgrades/sword/sword_lv1.png")
		btn_menu.text = Loc.pick("Lò Rèn", "Forge")
		btn_menu.expand_icon = true
		btn_menu.custom_minimum_size = Vector2(128, 46)
		PaperTopHudStyle.style_button(btn_menu, "blue", 16)

	if stats_box:
		stats_box.add_theme_constant_override("separation", 12)
		var pills: Array[PanelContainer] = []
		pills.append(_wrap_hearts_pill(hearts_label))

		_shield_label = Label.new()
		pills.append(PaperTopHudStyle.build_stat_pill("hud/hud_shield_charge.png", PaperTopHudStyle.SKY_TEXT, _shield_label, 19)["panel"] as PanelContainer)
		pills.append(PaperTopHudStyle.build_stat_pill("forge_kit/ui_icon_coin.png", PaperTopHudStyle.GOLD_TEXT, coins_label, 20)["panel"] as PanelContainer)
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
		if _boss_label:
			_boss_label.text = ""
			_boss_label.visible = false
		boss_hbox.add_child(bb_panel)

	if root_ctrl:
		_boss_warn_banner = Control.new()
		_boss_warn_banner.name = "BossWarningBanner"
		_boss_warn_banner.visible = false
		_boss_warn_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_boss_warn_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
		_boss_warn_banner.offset_left = -200.0
		_boss_warn_banner.offset_top = 104.0
		_boss_warn_banner.offset_right = 200.0
		_boss_warn_banner.offset_bottom = 246.0
		_boss_warn_banner.pivot_offset = Vector2(200.0, 71.0)

		var warn_card := PanelContainer.new()
		warn_card.name = "BossWarnCard"
		warn_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		warn_card.set_anchors_preset(Control.PRESET_FULL_RECT)
		warn_card.offset_left = 10.0
		warn_card.offset_top = 36.0
		warn_card.offset_right = -10.0
		warn_card.offset_bottom = 0.0
		PaperTopHudStyle.style_popup_frame(warn_card, "pause", 26.0, 16.0)
		_boss_warn_banner.add_child(warn_card)

		var warn_margin := MarginContainer.new()
		warn_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		warn_margin.add_theme_constant_override("margin_left", 8)
		warn_margin.add_theme_constant_override("margin_right", 8)
		warn_margin.add_theme_constant_override("margin_top", 14)
		warn_margin.add_theme_constant_override("margin_bottom", 4)
		warn_card.add_child(warn_margin)

		_boss_warn_lbl = Label.new()
		_boss_warn_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_boss_warn_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_boss_warn_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_boss_warn_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_boss_warn_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		PaperTopHudStyle.style_label(_boss_warn_lbl, 22, Color(0.68, 0.14, 0.08, 1.0), Color(1, 1, 1, 0), 0)
		warn_margin.add_child(_boss_warn_lbl)

		var warn_ribbon := TextureRect.new()
		warn_ribbon.name = "BossWarnRibbon"
		warn_ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		warn_ribbon.set_anchors_preset(Control.PRESET_CENTER_TOP)
		warn_ribbon.offset_left = -110.0
		warn_ribbon.offset_top = 0.0
		warn_ribbon.offset_right = 110.0
		warn_ribbon.offset_bottom = 104.0
		warn_ribbon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		warn_ribbon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		warn_ribbon.texture = _load_ui_tex("popups/popup_boss_warning_banner.png")
		_boss_warn_banner.add_child(warn_ribbon)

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
			_story_portrait_wrap.move_child(story_portrait, 1)
			story_hbox.add_child(_story_portrait_wrap)
			story_hbox.move_child(_story_portrait_wrap, 0)
		if story_speaker:
			PaperTopHudStyle.style_label(story_speaker, 20, Color(0.58, 0.18, 0.12, 1.0), Color(1, 1, 1, 0), 0)
			var vbox := story_speaker.get_parent() as VBoxContainer
			if vbox:
				vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		if story_text:
			PaperTopHudStyle.style_label(story_text, 17, ink, Color(1, 1, 1, 0), 0)

	if victory_panel:
		var vic_sb := PaperTopHudStyle.make_9slice(
			"popups/popup_victory_frame.png",
			0.0, 0.0, 0.0, 0.0,
			52.0, 52.0, 108.0, 40.0
		)
		victory_panel.add_theme_stylebox_override("panel", vic_sb)
		victory_panel.offset_left = -235.0
		victory_panel.offset_right = 235.0
		victory_panel.offset_top = -238.0
		victory_panel.offset_bottom = 238.0

		if victory_vbox:
			victory_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
			victory_vbox.add_theme_constant_override("separation", 10)

			# Ruy băng popup_reward_ribbon với chữ VICTORY uốn cong theo đường vòm
			var rib_wrap := Control.new()
			rib_wrap.name = "VictoryRibbon"
			rib_wrap.custom_minimum_size = Vector2(320, 96)
			rib_wrap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			rib_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE

			var rib_tex := TextureRect.new()
			rib_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
			rib_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			rib_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			rib_tex.texture = _load_ui_tex("popups/popup_reward_ribbon.png")
			rib_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
			rib_wrap.add_child(rib_tex)

			var title_str := "VICTORY"
			var char_count := title_str.length()
			var rw := 320.0
			var rh := 96.0
			for i in range(char_count):
				var t := (float(i) - float(char_count - 1) * 0.5) / (float(char_count - 1) * 0.5)
				var cx := rw * (0.5 + t * 0.25)
				var cy := rh * (0.31 + t * t * 0.088)
				var ch_lbl := Label.new()
				ch_lbl.text = title_str.substr(i, 1)
				ch_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				ch_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				ch_lbl.size = Vector2(36, 36)
				ch_lbl.pivot_offset = Vector2(18, 18)
				ch_lbl.position = Vector2(cx - 18.0, cy - 18.0)
				ch_lbl.rotation = t * 0.165
				ch_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
				PaperTopHudStyle.style_label(ch_lbl, 25, PaperTopHudStyle.CREAM_TEXT, ink, 4)
				rib_wrap.add_child(ch_lbl)

			victory_vbox.add_child(rib_wrap)
			victory_vbox.move_child(rib_wrap, 0)

			# 2 hàng phần thưởng bằng icon thay vì text
			var rows_box := VBoxContainer.new()
			rows_box.name = "RewardRows"
			rows_box.alignment = BoxContainer.ALIGNMENT_CENTER
			rows_box.add_theme_constant_override("separation", 12)
			rows_box.mouse_filter = Control.MOUSE_FILTER_IGNORE

			# Hàng 1: Xu
			var row_coins := HBoxContainer.new()
			row_coins.alignment = BoxContainer.ALIGNMENT_CENTER
			row_coins.add_theme_constant_override("separation", 10)
			row_coins.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var ic_coin := TextureRect.new()
			ic_coin.custom_minimum_size = Vector2(32, 32)
			ic_coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic_coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic_coin.texture = _load_ui_tex("forge_kit/ui_icon_coin.png")
			ic_coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row_coins.add_child(ic_coin)
			_vic_coins_lbl = Label.new()
			_vic_coins_lbl.text = "+0"
			_vic_coins_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			PaperTopHudStyle.style_label(_vic_coins_lbl, 22, Color(0.55, 0.30, 0.04, 1.0), Color(1, 1, 1, 0), 0)
			row_coins.add_child(_vic_coins_lbl)
			rows_box.add_child(row_coins)

			# Hàng 2: 3 Hạc Giấy
			var row_cranes := HBoxContainer.new()
			row_cranes.alignment = BoxContainer.ALIGNMENT_CENTER
			row_cranes.add_theme_constant_override("separation", 8)
			row_cranes.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_vic_crane_icons.clear()
			for _ci in range(3):
				var ic_crane := TextureRect.new()
				ic_crane.custom_minimum_size = Vector2(34, 34)
				ic_crane.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				ic_crane.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				ic_crane.texture = _tex_crane_empty if _tex_crane_empty else _load_ui_tex("hud/hud_crane_empty.png")
				ic_crane.mouse_filter = Control.MOUSE_FILTER_IGNORE
				row_cranes.add_child(ic_crane)
				_vic_crane_icons.append(ic_crane)
			rows_box.add_child(row_cranes)

			victory_vbox.add_child(rows_box)
			victory_vbox.move_child(rows_box, 1)

		if victory_footer:
			victory_footer.alignment = BoxContainer.ALIGNMENT_CENTER
			victory_footer.add_theme_constant_override("separation", 14)
			_btn_victory_forge = Button.new()
			_btn_victory_forge.name = "BtnForgeVictory"
			_btn_victory_forge.text = Loc.pick("Lò Rèn", "Forge")
			_btn_victory_forge.custom_minimum_size = Vector2(168, 54)
			_btn_victory_forge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			PaperTopHudStyle.style_button(_btn_victory_forge, "gold", 18)
			_btn_victory_forge.pressed.connect(func():
				AudioManager.play_sfx("ui_click", -4.0)
				victory_panel.visible = false
				GameManager.go_to_paper_forge()
			)
			victory_footer.add_child(_btn_victory_forge)
			victory_footer.move_child(_btn_victory_forge, 0)

	if victory_summary:
		victory_summary.visible = false
	if btn_next_level:
		btn_next_level.custom_minimum_size = Vector2(168, 54)
		btn_next_level.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn_next_level.text = "Next"
		PaperTopHudStyle.style_button(btn_next_level, "gold", 18)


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
	p_title.text = Loc.pick("TẠM DỪNG", "PAUSED")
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
	btn_resume.text = Loc.pick("TIẾP TỤC CHƠI", "RESUME")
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
	btn_p_forge.text = Loc.pick("VỀ LÒ RÈN", "GO TO FORGE")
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
	btn_p_menu.text = Loc.pick("MENU CHÍNH", "MAIN MENU")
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
	d_title.text = Loc.pick("KIRI GỤC NGÃ!", "DEFEATED!")
	d_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	PaperTopHudStyle.style_label(d_title, 28, Color(0.98, 0.34, 0.24, 1.0), PaperTopHudStyle.INK, 4)
	d_vbox.add_child(d_title)

	_defeat_body_lbl = Label.new()
	_defeat_body_lbl.text = Loc.pick("Hết 3 Tim Giấy! Hãy thử lại hoặc về Lò Rèn nâng cấp trang bị.", "Out of 3 Paper Hearts! Try again or upgrade gear at the Forge.")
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
	btn_d_retry.text = Loc.pick("THỬ LẠI", "RETRY")
	btn_d_retry.custom_minimum_size = Vector2(170, 52)
	PaperTopHudStyle.style_button(btn_d_retry, "green", 19)
	btn_d_retry.pressed.connect(_retry_from_defeat)
	d_row.add_child(btn_d_retry)

	var btn_d_forge := Button.new()
	btn_d_forge.text = Loc.pick("LÒ RÈN", "FORGE")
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
		# Hitbox lớn hơn hình nút ~12% (0.56 * width -> đường kính 1.12x) để bấm không bị hụt
		cs.radius = t_norm.get_size().x * 0.56
		btn.shape_centered = true
		btn.set_meta("base_size", t_norm.get_size())
	btn.set_meta("base_pos", pos)
	btn.set_meta("base_scale", sc)
	btn.set_meta("base_alpha", alpha)
	btn.position = pos
	btn.scale = sc
	btn.modulate = Color(1, 1, 1, alpha)
	if not btn.has_meta("press_bound"):
		btn.set_meta("press_bound", true)
		btn.pressed.connect(func():
			var b_pos: Vector2 = btn.get_meta("base_pos", btn.position)
			var b_sc: Vector2 = btn.get_meta("base_scale", btn.scale)
			var b_sz: Vector2 = btn.get_meta("base_size", Vector2.ZERO)
			var b_a: float = btn.get_meta("base_alpha", 1.0)
			var pressed_sc := b_sc * 0.92
			btn.scale = pressed_sc
			btn.position = b_pos + (b_sz * (b_sc - pressed_sc)) * 0.5
			btn.modulate = Color(1.08, 1.04, 0.96, b_a)
		)
		btn.released.connect(func():
			var b_pos: Vector2 = btn.get_meta("base_pos", btn.position)
			var b_sc: Vector2 = btn.get_meta("base_scale", btn.scale)
			var b_a: float = btn.get_meta("base_alpha", 1.0)
			btn.scale = b_sc
			btn.position = b_pos
			btn.modulate = Color(1.0, 1.0, 1.0, b_a)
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
			_attack_ribbon_lbl.text = ""
			_attack_ribbon_lbl.visible = false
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
	var edge_inset_x := 0.0
	var edge_inset_bottom := 0.0

	if bottom_left:
		var bl_w := 296.0 * k
		var bl_h := 136.0 * k
		bottom_left.offset_left = edge_inset_x
		bottom_left.offset_right = edge_inset_x + bl_w
		bottom_left.offset_bottom = -edge_inset_bottom
		bottom_left.offset_top = -(edge_inset_bottom + bl_h)

	if bottom_right:
		var br_w := 326.0 * k
		var br_h := 274.0 * k
		bottom_right.offset_right = -edge_inset_x
		bottom_right.offset_left = -(edge_inset_x + br_w)
		bottom_right.offset_bottom = -edge_inset_bottom
		bottom_right.offset_top = -(edge_inset_bottom + br_h)

	_apply_touch_btn(btn_left, "touch_controls/touch_btn_left.png", Vector2(0, 0) * k, Vector2(0.465, 0.465) * k, 0.96)
	_apply_touch_btn(btn_right, "touch_controls/touch_btn_right.png", Vector2(162, 0) * k, Vector2(0.465, 0.465) * k, 0.96)
	_apply_touch_btn(btn_swap, "forge_kit/ui_slot_weapon.png", Vector2(214, 0) * k, Vector2(0.34, 0.34) * k, 0.96)
	_apply_touch_btn(btn_jump, "touch_controls/touch_btn_jump.png", Vector2(8, 138) * k, Vector2(0.43, 0.43) * k, 0.96)
	_apply_touch_btn(btn_attack, "touch_controls/touch_btn_attack.png", Vector2(160, 108) * k, Vector2(0.54, 0.54) * k, 1.0, false)


func _process(delta: float) -> void:
	if story_banner.visible:
		_story_timer -= delta
		if _story_timer <= 0.0:
			story_banner.visible = false
	if _boss_warn_banner and _boss_warn_banner.visible:
		_boss_warn_timer -= delta
		if _boss_warn_timer <= 0.0:
			_boss_warn_banner.visible = false


func _apply_safe_area() -> void:
	PaperTopHudStyle.apply_safe_area(safe_margin, 14, 14, 14, 8, 0.0)
	_layout_touch_controls()


func _show_story(speaker: String, msg: String, portrait_path: String = "") -> void:
	if boss_banner and boss_banner.visible:
		return
	story_speaker.text = speaker
	story_text.text = msg
	story_text.visible = not msg.is_empty()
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
	_story_timer = 3.2 if msg.is_empty() else 5.4


func _on_coins_changed(total: int) -> void:
	coins_label.text = "%d" % total


func _on_hearts_changed(hearts: int, max_hearts: int) -> void:
	if hearts_label:
		hearts_label.text = "%s%s" % ["♥".repeat(hearts), "♡".repeat(maxi(0, max_hearts - hearts))]
	for i in range(_heart_icons.size()):
		_heart_icons[i].texture = _tex_heart_full if i < hearts else _tex_heart_empty


func _on_shield_changed(charges: int, max_charges: int, _shield_level: int) -> void:
	if _shield_label:
		_shield_label.text = "%d/%d" % [charges, max_charges]


func _on_cranes_changed(in_level: int, _total_all: int) -> void:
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
		var show_ammo := false
		var next_lbl := ""
		if active_w != null:
			var lvl := GameManager.get_weapon_level(active_w.weapon_id)
			var max_a := active_w.get_max_ammo(lvl)
			if max_a > 0:
				show_ammo = true
				next_lbl = "%d" % active_w.current_ammo
		_attack_ribbon_lbl.visible = show_ammo
		if _attack_ribbon_lbl.text != next_lbl:
			_attack_ribbon_lbl.text = next_lbl


func _on_boss_hp_changed(current_hp: int, max_hp: int, boss_name: String) -> void:
	var now_active := current_hp > 0
	boss_banner.visible = now_active
	if now_active and not _was_boss_active:
		# Ẩn ngay lập tức khung chat báo vật phẩm/cốt truyện khi boss xuất hiện
		if story_banner:
			story_banner.visible = false
		_story_timer = 0.0
		if _boss_portrait_rect:
			var ch_num := clampi(GameManager.get_current_chapter(), 1, 5)
			var b_tex := SpriteHelper25D.load_cached_tex("res://assets/textures/rendered/boss_ch%d.png" % ch_num)
			if b_tex:
				_boss_portrait_rect.texture = b_tex
		if _boss_warn_banner and _boss_warn_lbl:
			_boss_warn_lbl.text = boss_name
			_boss_warn_banner.visible = true
			_boss_warn_banner.scale = Vector2(0.82, 0.82)
			_boss_warn_timer = 2.6
			var tw := create_tween()
			tw.tween_property(_boss_warn_banner, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_was_boss_active = now_active

	if _boss_bar:
		_boss_bar.max_value = maxi(1, max_hp)
		_boss_bar.value = clampi(current_hp, 0, max_hp)
	if _boss_label:
		_boss_label.text = ""
		_boss_label.visible = false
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
			_defeat_body_lbl.text = Loc.pick("Dừng bước tại Đấu Trường 5 Boss! Thử sức lại hoặc quay về Lò Rèn.", "Fallen in the 5-Boss Arena! Try again or return to the Forge.")
		else:
			_defeat_body_lbl.text = Loc.pick("Hết 3 Tim Giấy! Thử lại ngay hoặc về Lò Rèn nâng cấp.", "Out of 3 Paper Hearts! Try again or upgrade at the Forge.")
	if _defeat_modal:
		_defeat_modal.visible = true
	if get_tree():
		get_tree().paused = true


func _on_level_victory(reward_coins: int, _dropped_jade: bool, next_path: String) -> void:
	if get_tree():
		get_tree().paused = false
	if _pause_modal:
		_pause_modal.visible = false
	if _defeat_modal:
		_defeat_modal.visible = false
	AudioManager.play_sfx("victory", -2.5)
	_victory_was_boss_rush = (next_path == "boss_rush")

	# Hàng 1: Xu
	if _vic_coins_lbl:
		_vic_coins_lbl.text = "+%d" % reward_coins if reward_coins > 0 else "%d" % GameManager.coins

	# Hàng 2: 3 Hạc Giấy
	for i in range(_vic_crane_icons.size()):
		var found := i < GameManager.current_level_cranes
		_vic_crane_icons[i].texture = _tex_crane_found if found else _tex_crane_empty

	if btn_next_level:
		btn_next_level.text = "Next"
	victory_panel.visible = true
