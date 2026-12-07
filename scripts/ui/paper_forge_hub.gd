extends Control

const INK: Color = Color(0.227, 0.129, 0.078, 1.0)
const SUB_INK: Color = Color(0.36, 0.21, 0.12, 1.0)
const RED_INK: Color = Color(0.68, 0.18, 0.10, 1.0)
const CREAM_TXT: Color = Color(1.0, 0.96, 0.88, 1.0)

const JADE_CHAPTER_BUFFS: Array[String] = [
	"Ch.1 · Ngọc Gốc Rễ: +10% tốc chạy & giảm lún bùn",
	"Ch.2 · Ngọc Dây Nối: Tự hút Xu tầm gần (3.2m)",
	"Ch.3 · Ngọc Nền Móng: Giảm 25% thời gian hồi Khiên",
	"Ch.4 · Ngọc Nhịp Cầu: Nhảy Kép cao thêm +12%",
	"Ch.5 · Ngọc Ánh Sáng: Mở Đấu Trường 5 Boss"
]
const JADE_CHAPTER_BUFFS_EN: Array[String] = [
	"Ch.1 · Root Jade: +10% run speed & less mud slow",
	"Ch.2 · Tether Jade: Auto-pull nearby coins (3.2m)",
	"Ch.3 · Core Jade: -25% Shield regen cooldown",
	"Ch.4 · Bridge Jade: +12% Double Jump height",
	"Ch.5 · Light Jade: Unlocks 5-Boss Arena"
]

@onready var safe_margin: MarginContainer = $SafeMargin
@onready var left_stage: Control = $SafeMargin/RootControl/LeftStage
@onready var bookbinder_sprite: TextureRect = $SafeMargin/RootControl/LeftStage/BookbinderSprite
@onready var kiri_sprite: TextureRect = $SafeMargin/RootControl/LeftStage/KiriSprite
@onready var pet_crane_sprite: TextureRect = $SafeMargin/RootControl/LeftStage/PetCraneSprite
@onready var bookbinder_bubble: PanelContainer = $SafeMargin/RootControl/LeftStage/BookbinderBubble
@onready var bubble_lbl: Label = $SafeMargin/RootControl/LeftStage/BookbinderBubble/BubbleLbl
@onready var armor_tag: PanelContainer = $SafeMargin/RootControl/LeftStage/ArmorTag
@onready var outfit_icon: TextureRect = $SafeMargin/RootControl/LeftStage/ArmorTag/HBox/OutfitIcon
@onready var armor_lbl: Label = $SafeMargin/RootControl/LeftStage/ArmorTag/HBox/ArmorLbl

@onready var top_left_ribbon: PanelContainer = $SafeMargin/RootControl/TopLeftRibbon
@onready var btn_home: TextureButton = $SafeMargin/RootControl/TopLeftRibbon/TopLeftHBox/BtnHome
@onready var coin_icon: TextureRect = $SafeMargin/RootControl/TopLeftRibbon/TopLeftHBox/CoinRow/CoinIcon
@onready var coin_lbl: Label = $SafeMargin/RootControl/TopLeftRibbon/TopLeftHBox/CoinRow/CoinLbl
@onready var jade_icon: TextureRect = $SafeMargin/RootControl/TopLeftRibbon/TopLeftHBox/JadeRow/JadeIcon
@onready var jade_lbl: Label = $SafeMargin/RootControl/TopLeftRibbon/TopLeftHBox/JadeRow/JadeLbl
@onready var btn_map: TextureButton = $SafeMargin/RootControl/BtnMap

@onready var tab_weapons_btn: TextureButton = $SafeMargin/RootControl/RightLedgerCol/TabRow/TabWeapons
@onready var tab_charms_btn: TextureButton = $SafeMargin/RootControl/RightLedgerCol/TabRow/TabCharms
@onready var tab_jade_btn: TextureButton = $SafeMargin/RootControl/RightLedgerCol/TabRow/TabJade
@onready var jade_tab_icon: TextureRect = $SafeMargin/RootControl/RightLedgerCol/TabRow/TabJade/JadeTabIcon
@onready var jade_badge: PanelContainer = $SafeMargin/RootControl/RightLedgerCol/TabRow/TabJade/JadeBadge
@onready var jade_badge_lbl: Label = $SafeMargin/RootControl/RightLedgerCol/TabRow/TabJade/JadeBadge/BadgeLbl
@onready var ledger_sheet: PanelContainer = $SafeMargin/RootControl/RightLedgerCol/LedgerSheet
@onready var upper_content: PanelContainer = $SafeMargin/RootControl/RightLedgerCol/LedgerSheet/LedgerVBox/UpperContent
@onready var grid_tab0: GridContainer = $SafeMargin/RootControl/RightLedgerCol/LedgerSheet/LedgerVBox/UpperContent/GridTab0
@onready var tab_scroll: ScrollContainer = $SafeMargin/RootControl/RightLedgerCol/LedgerSheet/LedgerVBox/UpperContent/TabScroll
@onready var scroll_list: VBoxContainer = $SafeMargin/RootControl/RightLedgerCol/LedgerSheet/LedgerVBox/UpperContent/TabScroll/ScrollList

@onready var equipped_title: Label = $SafeMargin/RootControl/RightLedgerCol/LedgerSheet/LedgerVBox/LowerTray/EquippedCol/Title
@onready var slot1_panel: PanelContainer = $SafeMargin/RootControl/RightLedgerCol/LedgerSheet/LedgerVBox/LowerTray/EquippedCol/SlotsRow/Slot1Panel
@onready var slot1_btn: Button = $SafeMargin/RootControl/RightLedgerCol/LedgerSheet/LedgerVBox/LowerTray/EquippedCol/SlotsRow/Slot1Panel/Slot1Btn
@onready var slot2_panel: PanelContainer = $SafeMargin/RootControl/RightLedgerCol/LedgerSheet/LedgerVBox/LowerTray/EquippedCol/SlotsRow/Slot2Panel
@onready var slot2_btn: Button = $SafeMargin/RootControl/RightLedgerCol/LedgerSheet/LedgerVBox/LowerTray/EquippedCol/SlotsRow/Slot2Panel/Slot2Btn
@onready var charms_title: Label = $SafeMargin/RootControl/RightLedgerCol/LedgerSheet/LedgerVBox/LowerTray/CharmsCol/Title
@onready var charm1_bg: TextureRect = $SafeMargin/RootControl/RightLedgerCol/LedgerSheet/LedgerVBox/LowerTray/CharmsCol/CirclesRow/Charm1Wrap/Bg
@onready var charm1_btn: Button = $SafeMargin/RootControl/RightLedgerCol/LedgerSheet/LedgerVBox/LowerTray/CharmsCol/CirclesRow/Charm1Wrap/Charm1Btn
@onready var charm2_bg: TextureRect = $SafeMargin/RootControl/RightLedgerCol/LedgerSheet/LedgerVBox/LowerTray/CharmsCol/CirclesRow/Charm2Wrap/Bg
@onready var charm2_btn: Button = $SafeMargin/RootControl/RightLedgerCol/LedgerSheet/LedgerVBox/LowerTray/CharmsCol/CirclesRow/Charm2Wrap/Charm2Btn
@onready var btn_refund: TextureButton = $SafeMargin/RootControl/RightLedgerCol/LedgerSheet/LedgerVBox/LowerTray/RefundCol/BtnRefund
@onready var refund_lbl: Label = $SafeMargin/RootControl/RightLedgerCol/LedgerSheet/LedgerVBox/LowerTray/RefundCol/RefundLbl
@onready var btn_boss_rush: Button = $SafeMargin/RootControl/RightLedgerCol/LedgerSheet/LedgerVBox/LowerTray/BtnBossRush
@onready var btn_launch: TextureButton = $SafeMargin/RootControl/RightLedgerCol/LedgerSheet/LedgerVBox/LowerTray/BtnLaunch

var _pending_guide_action: Callable = Callable()
var _guide_modal: ColorRect = null
var _guide_icon: TextureRect = null
var _guide_title: Label = null
var _guide_stats: Label = null
var _guide_sub: Label = null
var _guide_cost_lbl: Label = null
var _guide_confirm_btn: Button = null

@onready var world_map_modal: ColorRect = $WorldMapModal
@onready var modal_frame: PanelContainer = $WorldMapModal/ModalFrame
@onready var modal_title: Label = $WorldMapModal/ModalFrame/ModalVBox/ModalTop/ModalTitle
@onready var btn_close_map: TextureButton = $WorldMapModal/ModalFrame/ModalVBox/ModalTop/BtnCloseMap
@onready var map_host: PanelContainer = $WorldMapModal/ModalFrame/ModalVBox/MapHost

var _catalog: Array[WeaponData] = []
var _current_tab: int = 0
var _selected_slot: int = 0
var _preview_item_id: String = "sword"
var _preview_weapon_id: String = "sword"

var _tex_coin: Texture2D = null
var _tex_jade: Texture2D = null
var _tex_star_full: Texture2D = null
var _tex_star_empty: Texture2D = null

var _kiri_idle_frames: Array[Texture2D] = []
var _kiri_attack_frames: Array[Texture2D] = []
var _npc_idle_frames: Array[Texture2D] = []
var _npc_talk_frames: Array[Texture2D] = []
var _pet_fly_frames: Array[Texture2D] = []
var _pet_glow_frames: Array[Texture2D] = []

var _anim_time: float = 0.0
var _kiri_attack_timer: float = 0.0
var _kiri_attack_dur: float = 0.28
var _npc_talk_timer: float = 0.0
var _pet_glow_timer: float = 0.0
var _sparkles: CPUParticles2D = null
var _lunge_tween: Tween = null
var _map_view: WorldMapView = null
var _tab2_scroll: ScrollContainer = null
var _tab2_list: VBoxContainer = null
var _tabs_dirty: Array[bool] = [true, true, true]


func _ready() -> void:
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)

	_catalog = GameManager.load_all_weapons()
	if not GameManager.equipped_weapons.is_empty():
		_preview_weapon_id = GameManager.equipped_weapons[0]
		_preview_item_id = _preview_weapon_id

	_apply_forge_kit_theme()
	_setup_stage_fx()
	_load_npc_and_pet_frames()
	_load_kiri_preview_frames(_preview_weapon_id)

	btn_home.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -5.0)
		GameManager.load_level_async("res://scenes/ui/main_menu.tscn")
	)
	btn_map.pressed.connect(_open_map_modal)
	btn_close_map.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -5.0)
		world_map_modal.visible = false
	)
	tab_weapons_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -6.0)
		select_tab(0)
	)
	tab_charms_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -6.0)
		select_tab(1)
	)
	tab_jade_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -6.0)
		select_tab(2)
	)
	slot1_btn.pressed.connect(func(): _on_equipped_slot_clicked(0))
	slot2_btn.pressed.connect(func(): _on_equipped_slot_clicked(1))
	charm1_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -6.0)
		select_tab(1)
	)
	charm2_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -6.0)
		select_tab(1)
	)
	btn_refund.pressed.connect(_on_refund_pressed)
	btn_launch.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -4.0)
		GameManager.start_level(GameManager.unlocked_level)
	)
	btn_boss_rush.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -4.0)
		GameManager.start_boss_rush()
	)
	bookbinder_sprite.gui_input.connect(func(ev: InputEvent):
		if (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
			_trigger_npc_talk(_pick_bookbinder_tip())
	)

	_build_upgrade_guide_modal()
	_refresh_all()
	GameManager.preload_gameplay_scene()


func _load_kit(fname: String) -> Texture2D:
	return PaperTopHudStyle.load_tex("forge_kit/" + fname)


func _make_jade_tab_texture() -> Texture2D:
	const CACHE_KEY := "forge_tab_jade_blank"
	if PaperTopHudStyle._tex_cache.has(CACHE_KEY):
		return PaperTopHudStyle._tex_cache[CACHE_KEY] as Texture2D
	var src_img := PaperTopHudStyle.get_raw_image("forge_kit/ui_tab_charms.png")
	if src_img == null:
		return _load_kit("ui_tab_charms.png")
	var out_img := src_img.duplicate() as Image
	var clean_strip := src_img.get_region(Rect2i(186, 35, 30, 217))
	out_img.blit_rect(clean_strip, Rect2i(0, 0, 30, 217), Vector2i(92, 35))
	out_img.blit_rect(clean_strip, Rect2i(0, 0, 30, 217), Vector2i(122, 35))
	out_img.blit_rect(clean_strip, Rect2i(0, 0, 30, 217), Vector2i(152, 35))
	out_img.blit_rect(clean_strip, Rect2i(0, 0, 4, 217), Vector2i(182, 35))
	var out_tex := ImageTexture.create_from_image(out_img)
	PaperTopHudStyle._tex_cache[CACHE_KEY] = out_tex
	return out_tex


func _style_kit_pill_button(btn: Button, font_sz: int = 14, tint: Color = Color.WHITE, font_col: Color = CREAM_TXT) -> void:
	if btn == null:
		return
	var pill_tex := PaperTopHudStyle.load_scaled("forge_kit/ui_btn_price_pill.png", 0.42)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.add_theme_constant_override("h_separation", 6)
	var warm_tint := Color(1.06, 1.02, 0.96, 1.0) * tint
	var n := PaperTopHudStyle.make_9slice_from_tex(pill_tex, 15.0, 15.0, 13.0, 16.0, 14.0, 14.0, 4.0, 7.0, warm_tint)
	var h := PaperTopHudStyle.make_9slice_from_tex(pill_tex, 15.0, 15.0, 13.0, 16.0, 14.0, 14.0, 4.0, 7.0, warm_tint.lightened(0.08))
	var p := PaperTopHudStyle.make_9slice_from_tex(pill_tex, 15.0, 15.0, 13.0, 16.0, 14.0, 14.0, 5.0, 6.0, warm_tint.darkened(0.10))
	var d := PaperTopHudStyle.make_9slice_from_tex(pill_tex, 15.0, 15.0, 13.0, 16.0, 14.0, 14.0, 4.0, 7.0, Color(0.84, 0.80, 0.76, 0.84))
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("focus", h)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_stylebox_override("disabled", d)
	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_color_override("font_hover_color", font_col)
	btn.add_theme_color_override("font_focus_color", font_col)
	btn.add_theme_color_override("font_pressed_color", font_col)
	btn.add_theme_color_override("font_disabled_color", Color(font_col.r, font_col.g, font_col.b, 0.78))
	btn.add_theme_color_override("font_outline_color", INK)
	btn.add_theme_constant_override("outline_size", 3)


func _apply_forge_kit_theme() -> void:
	_tex_coin = _load_kit("ui_icon_coin.png")
	_tex_jade = _load_kit("ui_icon_jade.png")
	_tex_star_full = _load_kit("ui_star_filled.png")
	_tex_star_empty = _load_kit("ui_star_empty.png")

	var sock_tex := _load_kit("ui_socket_charm.png")
	var map_tex := _load_kit("ui_btn_world_map.png")

	if upper_content:
		upper_content.add_theme_stylebox_override("panel", PaperTopHudStyle.make_empty_stylebox())

	if top_left_ribbon:
		PaperTopHudStyle.style_cream_badge(top_left_ribbon, 18.0, 10.0)
	if armor_tag:
		armor_tag.add_theme_stylebox_override("panel", PaperTopHudStyle.make_9slice("forge_kit/ui_slot_weapon.png", 14.0, 14.0, 13.0, 15.0, 14.0, 14.0, 8.0, 10.0, Color(1.08, 1.04, 0.98, 1.0), 0.36))
	if bookbinder_bubble:
		PaperTopHudStyle.style_popup_frame(bookbinder_bubble, "tooltip", 18.0, 12.0)
	if ledger_sheet:
		ledger_sheet.add_theme_stylebox_override("panel", PaperTopHudStyle.make_9slice("forge_kit/ui_board_cream.png", 38.0, 38.0, 38.0, 40.0, 24.0, 24.0, 20.0, 24.0))
	if modal_frame:
		modal_frame.add_theme_stylebox_override("panel", PaperTopHudStyle.make_9slice("forge_kit/ui_board_cream.png", 38.0, 38.0, 38.0, 40.0, 22.0, 22.0, 18.0, 18.0))

	if coin_icon:
		coin_icon.texture = _tex_coin
	if jade_icon:
		jade_icon.texture = _tex_jade

	if btn_home:
		btn_home.texture_normal = PaperTopHudStyle.load_tex("buttons/btn_back_arrow.png")
		PaperTopHudStyle.bind_tex_btn_feedback(btn_home)
	_style_ink_label(coin_lbl, 24, INK)
	_style_ink_label(jade_lbl, 22, INK)
	_style_ink_label(armor_lbl, 18, CREAM_TXT)
	if armor_lbl:
		PaperTopHudStyle.style_label(armor_lbl, 18, CREAM_TXT, INK, 2)
	_style_ink_label(bubble_lbl, 18, INK)
	if equipped_title:
		equipped_title.text = Loc.pick("Vũ Khí Mang Theo", "Equipped Weapons")
	if charms_title:
		charms_title.text = Loc.pick("Phù Hiệu", "Charms")
	_style_ink_label(equipped_title, 17, INK)
	_style_ink_label(charms_title, 17, INK)
	_style_ink_label(refund_lbl, 15, SUB_INK)

	if btn_map:
		btn_map.texture_normal = map_tex
		PaperTopHudStyle.bind_tex_btn_feedback(btn_map)

	if tab_weapons_btn:
		tab_weapons_btn.texture_normal = _load_kit("ui_tab_weapons.png")
	if tab_charms_btn:
		tab_charms_btn.texture_normal = _load_kit("ui_tab_charms.png")
	if tab_jade_btn:
		tab_jade_btn.texture_normal = _make_jade_tab_texture()
	if jade_tab_icon:
		jade_tab_icon.texture = _tex_jade
	if jade_badge:
		var badge_sb := StyleBoxFlat.new()
		badge_sb.bg_color = Color(0.76, 0.16, 0.12, 1.0)
		badge_sb.set_corner_radius_all(9)
		badge_sb.set_border_width_all(2)
		badge_sb.border_color = CREAM_TXT
		badge_sb.content_margin_left = 4.0
		badge_sb.content_margin_right = 4.0
		badge_sb.content_margin_top = 1.0
		badge_sb.content_margin_bottom = 1.0
		jade_badge.add_theme_stylebox_override("panel", badge_sb)
	if jade_badge_lbl:
		PaperTopHudStyle.style_label(jade_badge_lbl, 13, CREAM_TXT, INK, 2)

	if tab_scroll:
		_style_scroll_bar(tab_scroll)
	if upper_content and _tab2_scroll == null:
		_tab2_scroll = ScrollContainer.new()
		_tab2_scroll.name = "Tab2Scroll"
		_tab2_scroll.visible = false
		_tab2_scroll.clip_contents = true
		_tab2_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		_tab2_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		_tab2_list = VBoxContainer.new()
		_tab2_list.name = "Tab2List"
		_tab2_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_tab2_list.add_theme_constant_override("separation", 8)
		_tab2_scroll.add_child(_tab2_list)
		upper_content.add_child(_tab2_scroll)
		_style_scroll_bar(_tab2_scroll)

	if charm1_bg:
		charm1_bg.texture = sock_tex
	if charm2_bg:
		charm2_bg.texture = sock_tex

	if btn_refund:
		btn_refund.texture_normal = _load_kit("ui_btn_refund.png")
		PaperTopHudStyle.bind_tex_btn_feedback(btn_refund)

	if btn_boss_rush:
		var rush_tex := SpriteHelper25D.load_cached_tex("res://assets/textures/items_charms/endgame/icon_boss_rush.png")
		if rush_tex:
			btn_boss_rush.icon = rush_tex
			btn_boss_rush.expand_icon = true
		PaperTopHudStyle.style_button(btn_boss_rush, "gold", 16)

	if btn_launch:
		btn_launch.texture_normal = _load_kit("ui_btn_play_red.png")
		PaperTopHudStyle.bind_tex_btn_feedback(btn_launch)

	_style_ink_label(modal_title, 25, INK)
	if btn_close_map:
		btn_close_map.texture_normal = PaperTopHudStyle.load_tex("buttons/btn_close_x.png")
		PaperTopHudStyle.bind_tex_btn_feedback(btn_close_map)


func _style_scroll_bar(sc: ScrollContainer) -> void:
	var vbar := sc.get_v_scroll_bar()
	if vbar == null:
		return
	vbar.custom_minimum_size.x = 8.0
	var sb_track := StyleBoxFlat.new()
	sb_track.bg_color = Color(0.78, 0.68, 0.54, 0.35)
	sb_track.set_corner_radius_all(4)
	var sb_grab := StyleBoxFlat.new()
	sb_grab.bg_color = Color(0.62, 0.42, 0.24, 0.82)
	sb_grab.set_corner_radius_all(4)
	var sb_grab_hl := StyleBoxFlat.new()
	sb_grab_hl.bg_color = Color(0.70, 0.48, 0.28, 0.95)
	sb_grab_hl.set_corner_radius_all(4)
	vbar.add_theme_stylebox_override("scroll", sb_track)
	vbar.add_theme_stylebox_override("grabber", sb_grab)
	vbar.add_theme_stylebox_override("grabber_highlight", sb_grab_hl)
	vbar.add_theme_stylebox_override("grabber_pressed", sb_grab_hl)


func _style_ink_label(lbl: Label, sz: int, col: Color = INK) -> void:
	if lbl == null:
		return
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", sz)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_constant_override("outline_size", 0)
	lbl.add_theme_constant_override("shadow_outline_size", 0)


func _make_wrap_label(lbl: Label, sz: int, col: Color = INK) -> void:
	_style_ink_label(lbl, sz, col)
	if lbl == null:
		return
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.custom_minimum_size.x = 1.0


func _setup_stage_fx() -> void:
	_sparkles = CPUParticles2D.new()
	_sparkles.emitting = false
	_sparkles.one_shot = true
	_sparkles.amount = 24
	_sparkles.lifetime = 0.55
	_sparkles.explosiveness = 0.92
	_sparkles.spread = 180.0
	_sparkles.initial_velocity_min = 60.0
	_sparkles.initial_velocity_max = 175.0
	_sparkles.gravity = Vector2(0, 180.0)
	_sparkles.scale_amount_min = 4.0
	_sparkles.scale_amount_max = 8.0
	_sparkles.color = Color(1.0, 0.88, 0.36, 1.0)
	left_stage.add_child(_sparkles)


func _load_npc_and_pet_frames() -> void:
	_npc_idle_frames.clear()
	_npc_talk_frames.clear()
	_pet_fly_frames.clear()
	_pet_glow_frames.clear()
	for i in range(4):
		var it := SpriteHelper25D.load_cached_tex("res://assets/textures/npcs/bookbinder/idle_%d.png" % i)
		var tt := SpriteHelper25D.load_cached_tex("res://assets/textures/npcs/bookbinder/talk_quest_%d.png" % i)
		var ft := SpriteHelper25D.load_cached_tex("res://assets/textures/companions/origami_crane/fly_%d.png" % i)
		var gt := SpriteHelper25D.load_cached_tex("res://assets/textures/companions/origami_crane/glow_pickup_%d.png" % i)
		if it:
			_npc_idle_frames.append(it)
		if tt:
			_npc_talk_frames.append(tt)
		if ft:
			_pet_fly_frames.append(ft)
		if gt:
			_pet_glow_frames.append(gt)


func _load_kiri_preview_frames(wid: String) -> void:
	_preview_weapon_id = wid
	_kiri_idle_frames.clear()
	_kiri_attack_frames.clear()
	var lvl := clampi(GameManager.get_weapon_level(wid), 1, 5)
	var folder := "res://assets/textures/kiri_weapons/%s/lv%d/" % [wid, lvl]
	for i in range(2):
		var it := SpriteHelper25D.load_cached_tex("%sidle_%d.png" % [folder, i])
		if it:
			_kiri_idle_frames.append(it)
	for i in range(6):
		var at := SpriteHelper25D.load_cached_tex("%sattack_%d.png" % [folder, i])
		if at:
			_kiri_attack_frames.append(at)
		else:
			break
	if kiri_sprite and not _kiri_idle_frames.is_empty():
		kiri_sprite.texture = _kiri_idle_frames[0]


func _trigger_kiri_showcase(wid: String, play_sound: bool = true) -> void:
	_load_kiri_preview_frames(wid)
	_kiri_attack_dur = clampf(float(maxi(4, _kiri_attack_frames.size())) / 18.0, 0.22, 0.36)
	_kiri_attack_timer = _kiri_attack_dur
	if _sparkles and kiri_sprite:
		_sparkles.position = kiri_sprite.position + kiri_sprite.size * 0.5
		_sparkles.restart()
		_sparkles.emitting = true
	if kiri_sprite:
		if _lunge_tween and _lunge_tween.is_valid():
			_lunge_tween.kill()
		kiri_sprite.pivot_offset = kiri_sprite.size * 0.5
		kiri_sprite.scale = Vector2(1.12, 1.12)
		_lunge_tween = create_tween()
		_lunge_tween.tween_property(kiri_sprite, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if play_sound:
		var sfx := "sword"
		match wid:
			"staff": sfx = "staff"
			"shuriken": sfx = "shuriken"
			"bow": sfx = "bow"
			"bomb": sfx = "bomb_throw"
		AudioManager.play_sfx(sfx, -1.0, 0.05)


func _trigger_npc_talk(msg: String) -> void:
	_npc_talk_timer = 2.2
	if bookbinder_bubble and bubble_lbl:
		bubble_lbl.text = msg
		bookbinder_bubble.visible = true


func _pick_bookbinder_tip() -> String:
	var nxt := GameManager.unlocked_level
	if nxt % 10 == 0:
		return Loc.pick("Phía trước là Boss Khủng! Cháu nhớ nâng Khiên và gắn đủ Phù Hiệu nhé!", "A Chapter Boss awaits ahead! Upgrade your Shield and equip Charms!")
	if GameManager.is_chase_level(nxt):
		return Loc.pick("Phía trước có chặng Rượt Đuổi! Hãy mang theo vũ khí linh hoạt và Bước Chân Gió!", "A Chase stage lies ahead! Bring agile weapons and Wind Stride!")
	return Loc.pick("Chạm vào vũ khí để xem Kiri vung thử, hoặc bấm Hoàn Xu để đổi lối chơi miễn phí!", "Tap a weapon to preview Kiri's swing, or use Refund to switch builds for free!")


func select_tab(idx: int) -> void:
	_current_tab = clampi(idx, 0, 2)
	_refresh_tab_buttons()
	_sync_tab_visibility_and_build()


func _on_equipped_slot_clicked(slot_idx: int) -> void:
	_selected_slot = slot_idx
	AudioManager.play_sfx("ui_click", -5.0)
	if slot_idx < GameManager.equipped_weapons.size():
		var wid := GameManager.equipped_weapons[slot_idx]
		if _preview_item_id != wid:
			_preview_item_id = wid
			_tabs_dirty[0] = true
		_trigger_kiri_showcase(wid)
	_refresh_lower_tray()
	_sync_tab_visibility_and_build()


func _on_refund_pressed() -> void:
	var refunded := 0
	var item_label := ""
	if _preview_item_id == "shield":
		refunded = GameManager.refund_shield_upgrades()
		item_label = Loc.pick("Khiên Giấy", "Paper Shield")
	else:
		var w := _find_weapon(_preview_item_id)
		if w != null:
			refunded = GameManager.refund_weapon_upgrades(w)
			item_label = GameManager.get_weapon_display_name(w)
	if refunded > 0:
		AudioManager.play_sfx("coin", -1.5, 0.04)
		_trigger_kiri_showcase(_preview_weapon_id, false)
		_trigger_npc_talk(Loc.pick("Đã hoàn lại +%d Xu nâng cấp từ %s!", "Refunded +%d Coins from %s!") % [refunded, item_label])
		_refresh_all()


func _refresh_all() -> void:
	if coin_lbl:
		coin_lbl.text = "%d" % GameManager.coins
	if jade_lbl:
		jade_lbl.text = "%d/5" % GameManager.jade_shards

	if outfit_icon:
		outfit_icon.texture = WeaponData.load_equipment_texture("kiri_outfit", GameManager.shield_level)
	if armor_lbl:
		armor_lbl.text = "HP %d" % GameManager.get_max_player_hp()
	if pet_crane_sprite:
		pet_crane_sprite.visible = (GameManager.pet_crane_level >= 1)

	_refresh_launch_bar()
	_refresh_tab_buttons()
	_refresh_lower_tray()
	_tabs_dirty = [true, true, true]
	_sync_tab_visibility_and_build()


func _refresh_launch_bar() -> void:
	if btn_boss_rush:
		var beaten := GameManager.has_beaten_game()
		btn_boss_rush.visible = beaten
		if beaten:
			btn_boss_rush.text = "5 Boss\n(%.0fs)" % GameManager.best_boss_rush_time if GameManager.best_boss_rush_time > 0.0 else "5 Boss"


func _refresh_tab_buttons() -> void:
	var tabs: Array[TextureButton] = [tab_weapons_btn, tab_charms_btn, tab_jade_btn]
	for idx in range(tabs.size()):
		var tb := tabs[idx]
		if tb == null:
			continue
		var active := (idx == _current_tab)
		tb.modulate = Color(1.06, 1.04, 1.0, 1.0) if active else Color(0.76, 0.70, 0.62, 0.90)
		tb.custom_minimum_size = Vector2(82, 68) if active else Vector2(78, 62)
	if jade_badge:
		var claimable := GameManager.get_claimable_challenge_count()
		jade_badge.visible = (claimable > 0)
		if jade_badge_lbl and claimable > 0:
			jade_badge_lbl.text = "%d" % claimable


func _refresh_lower_tray() -> void:
	var slot_panels := [slot1_panel, slot2_panel]
	var slot_btns := [slot1_btn, slot2_btn]
	for i in range(2):
		var sp := slot_panels[i] as PanelContainer
		var sb := slot_btns[i] as Button
		var active_target := (i == _selected_slot)
		sp.add_theme_stylebox_override(
			"panel",
			PaperTopHudStyle.make_9slice(
				"forge_kit/ui_slot_weapon.png",
				14.0, 14.0, 14.0, 18.0,
				8.0, 8.0, 8.0, 10.0,
				Color(1.18, 1.06, 0.72, 1.0) if active_target else Color(0.92, 0.88, 0.84, 1.0),
				0.36
			)
		)

		if i < GameManager.equipped_weapons.size():
			var wid := GameManager.equipped_weapons[i]
			var w := _find_weapon(wid)
			var wlvl := GameManager.get_weapon_level(wid)
			sb.icon = w.get_equipment_texture(wlvl) if w else null
			sb.text = ""
			sb.tooltip_text = GameManager.get_weapon_display_name(w) if w else wid
		else:
			sb.icon = null
			sb.text = Loc.pick("Ô %d", "Slot %d") % (i + 1)
			sb.add_theme_font_size_override("font_size", 17)
			sb.add_theme_color_override("font_color", SUB_INK)

	var c_btns := [charm1_btn, charm2_btn]
	for i in range(2):
		var cb := c_btns[i] as Button
		if i < GameManager.equipped_charms.size():
			var cid := GameManager.equipped_charms[i]
			var info := GameManager.get_charm_info(cid)
			var ic_path := str(info.get("icon", ""))
			cb.icon = SpriteHelper25D.load_cached_tex(ic_path)
			cb.text = ""
		else:
			cb.icon = null
			cb.text = "+"
			cb.add_theme_font_size_override("font_size", 24)
			cb.add_theme_color_override("font_color", SUB_INK)

	var refund_amt := 0
	if _preview_item_id == "shield":
		refund_amt = GameManager.get_shield_refund_amount()
	else:
		refund_amt = GameManager.get_weapon_refund_amount(_find_weapon(_preview_item_id))
	if btn_refund:
		btn_refund.disabled = (refund_amt <= 0)
		btn_refund.modulate = Color(0.75, 0.72, 0.68, 0.55) if btn_refund.disabled else Color.WHITE
	if refund_lbl:
		refund_lbl.text = ("+%d" % refund_amt) if refund_amt > 0 else Loc.pick("Hoàn Xu", "Refund")


func _clear_container(box: Node) -> void:
	if box == null:
		return
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


func _sync_tab_visibility_and_build() -> void:
	grid_tab0.visible = (_current_tab == 0)
	tab_scroll.visible = (_current_tab == 1)
	if _tab2_scroll:
		_tab2_scroll.visible = (_current_tab == 2)

	if not _tabs_dirty[_current_tab]:
		return
	_tabs_dirty[_current_tab] = false

	match _current_tab:
		0:
			_clear_container(grid_tab0)
			_build_weapons_and_shield_grid()
		1:
			_clear_container(scroll_list)
			_build_charms_and_pet_tab()
		2:
			var dst := _tab2_list if _tab2_list != null else scroll_list
			_clear_container(dst)
			_build_jade_and_challenges_tab(dst)


func _make_kit_card(selected: bool = false, compact_rows: bool = false) -> PanelContainer:
	var card := PanelContainer.new()
	var m_side := 22.0
	var m_vert := 22.0
	var pad_x := 24.0
	var pad_t := 20.0
	var pad_b := 22.0
	var scale_f := 0.55
	if compact_rows:
		m_side = 17.0
		m_vert = 17.0
		pad_x = 18.0
		pad_t = 13.0
		pad_b = 14.0
		scale_f = 0.42
	var tex_path := "forge_kit/ui_card_selected.png" if selected else "forge_kit/ui_card_kraft.png"
	card.add_theme_stylebox_override(
		"panel",
		PaperTopHudStyle.make_9slice(tex_path, m_side, m_side, m_vert, m_vert, pad_x, pad_x, pad_t, pad_b, Color.WHITE, scale_f)
	)
	return card


func _make_star_row(lvl: int) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 3)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in range(5):
		var st := TextureRect.new()
		st.custom_minimum_size = Vector2(14, 14)
		st.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		st.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		st.texture = _tex_star_full if i < lvl else _tex_star_empty
		hb.add_child(st)
	return hb


func _build_weapons_and_shield_grid() -> void:
	for w in _catalog:
		var wid := w.weapon_id
		var lvl := GameManager.get_weapon_level(wid)
		var unlocked := GameManager.is_weapon_unlocked(wid)
		var equipped := GameManager.is_weapon_equipped(wid)
		var is_selected := (_preview_item_id == wid)

		var card := _make_kit_card(is_selected or equipped)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL

		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 2)
		card.add_child(vbox)

		var top_row := HBoxContainer.new()
		top_row.add_theme_constant_override("separation", 4)
		vbox.add_child(top_row)

		var name_lbl := Label.new()
		name_lbl.text = GameManager.get_weapon_display_name(w)
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_lbl.custom_minimum_size.x = 1.0
		_style_ink_label(name_lbl, 17, INK)
		top_row.add_child(name_lbl)

		if unlocked:
			var slot_idx := GameManager.equipped_weapons.find(wid)
			if slot_idx >= 0:
				var slot_tag := Label.new()
				slot_tag.text = Loc.pick("[Ô%d]", "[S%d]") % (slot_idx + 1)
				_style_ink_label(slot_tag, 14, RED_INK)
				top_row.add_child(slot_tag)

		if unlocked:
			vbox.add_child(_make_star_row(lvl))
		else:
			var locked_lbl := Label.new()
			locked_lbl.text = Loc.pick("Chưa mở", "Locked")
			locked_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_style_ink_label(locked_lbl, 14, SUB_INK)
			vbox.add_child(locked_lbl)

		var icon_btn := Button.new()
		icon_btn.flat = true
		icon_btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		icon_btn.custom_minimum_size = Vector2(52, 48)
		icon_btn.icon = w.get_equipment_texture(lvl)
		icon_btn.expand_icon = true
		icon_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if not unlocked:
			icon_btn.modulate = Color(0.55, 0.48, 0.42, 0.78)
		var wid_ref := wid
		var w_obj := w
		icon_btn.pressed.connect(func():
			_preview_item_id = wid_ref
			if GameManager.is_weapon_unlocked(wid_ref):
				GameManager.equip_weapon_to_slot(wid_ref, _selected_slot)
				_trigger_kiri_showcase(wid_ref)
			else:
				var need := GameManager.get_weapon_unlock_cost(wid_ref)
				_trigger_npc_talk(Loc.pick("Cần %d Xu để rèn %s cho Kiri!", "Need %d Coins to forge %s!") % [need, GameManager.get_weapon_display_name(w_obj)])
			_refresh_all()
		)
		vbox.add_child(icon_btn)

		var action_btn := Button.new()
		action_btn.custom_minimum_size = Vector2(0, 38)
		if not unlocked:
			var cost := GameManager.get_weapon_unlock_cost(wid)
			action_btn.text = "%d" % cost
			action_btn.icon = _tex_coin
			action_btn.expand_icon = true
			action_btn.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			var can_buy := GameManager.coins >= cost
			_style_kit_pill_button(action_btn, 17, Color(1.0, 0.65, 0.56, 1.0) if can_buy else Color(0.82, 0.78, 0.72, 1.0), CREAM_TXT if can_buy else SUB_INK)
			action_btn.pressed.connect(func():
				AudioManager.play_sfx("ui_click", -5.0)
				_open_weapon_guide_modal(w_obj, true)
			)
		else:
			var upg_cost := w.get_upgrade_cost(lvl)
			if upg_cost < 0:
				action_btn.text = "MAX ★"
				action_btn.disabled = true
				_style_kit_pill_button(action_btn, 17)
			elif not GameManager.can_upgrade_tier(lvl):
				action_btn.text = Loc.pick("Khóa", "Locked")
				_style_kit_pill_button(action_btn, 15, Color(0.82, 0.78, 0.72, 1.0), SUB_INK)
				action_btn.pressed.connect(func():
					AudioManager.play_sfx("ui_click", -5.0)
					_open_weapon_guide_modal(w_obj, false)
				)
			else:
				action_btn.text = "%d" % upg_cost
				action_btn.icon = _tex_coin
				action_btn.expand_icon = true
				action_btn.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				var can_upg := GameManager.coins >= upg_cost
				_style_kit_pill_button(action_btn, 17, Color.WHITE if can_upg else Color(0.84, 0.80, 0.74, 1.0), INK if can_upg else SUB_INK)
				action_btn.pressed.connect(func():
					AudioManager.play_sfx("ui_click", -5.0)
					_open_weapon_guide_modal(w_obj, false)
				)
		action_btn.size_flags_vertical = Control.SIZE_SHRINK_END
		vbox.add_child(action_btn)
		grid_tab0.add_child(card)

	# Thẻ thứ 6: Khiên Giấy
	var sh_card := _make_kit_card(_preview_item_id == "shield")
	sh_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sh_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sh_vbox := VBoxContainer.new()
	sh_vbox.add_theme_constant_override("separation", 2)
	sh_card.add_child(sh_vbox)

	var sh_name := Label.new()
	sh_name.text = Loc.pick("Khiên Giấy", "Paper Shield")
	sh_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sh_name.custom_minimum_size.x = 1.0
	_style_ink_label(sh_name, 17, INK)
	sh_vbox.add_child(sh_name)
	sh_vbox.add_child(_make_star_row(GameManager.shield_level))

	var sh_btn := Button.new()
	sh_btn.flat = true
	sh_btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sh_btn.custom_minimum_size = Vector2(52, 48)
	sh_btn.icon = WeaponData.load_equipment_texture("shield", GameManager.shield_level)
	sh_btn.expand_icon = true
	sh_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sh_btn.pressed.connect(func():
		_preview_item_id = "shield"
		AudioManager.play_sfx("shield_block", -3.0)
		_trigger_npc_talk(Loc.pick("Khiên Giấy cho Kiri %d HP và %d lớp giáp!", "Paper Shield gives Kiri %d HP and %d shield charges!") % [GameManager.get_max_player_hp(), GameManager.get_max_shield_charges()])
		_refresh_all()
	)
	sh_vbox.add_child(sh_btn)

	var sc := GameManager.get_shield_upgrade_cost()
	var sh_upg := Button.new()
	sh_upg.custom_minimum_size = Vector2(0, 38)
	if sc < 0:
		sh_upg.text = "MAX ★"
		sh_upg.disabled = true
		_style_kit_pill_button(sh_upg, 17)
	elif not GameManager.can_upgrade_tier(GameManager.shield_level):
		sh_upg.text = Loc.pick("Khóa", "Locked")
		_style_kit_pill_button(sh_upg, 15, Color(0.82, 0.78, 0.72, 1.0), SUB_INK)
		sh_upg.pressed.connect(func():
			AudioManager.play_sfx("ui_click", -5.0)
			_open_shield_guide_modal()
		)
	else:
		sh_upg.text = "%d" % sc
		sh_upg.icon = _tex_coin
		sh_upg.expand_icon = true
		sh_upg.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var can_sh := GameManager.coins >= sc
		_style_kit_pill_button(sh_upg, 17, Color.WHITE if can_sh else Color(0.84, 0.80, 0.74, 1.0), INK if can_sh else SUB_INK)
		sh_upg.pressed.connect(func():
			AudioManager.play_sfx("ui_click", -5.0)
			_open_shield_guide_modal()
		)
	sh_upg.size_flags_vertical = Control.SIZE_SHRINK_END
	sh_vbox.add_child(sh_upg)
	grid_tab0.add_child(sh_card)


func _build_upgrade_guide_modal() -> void:
	_guide_modal = ColorRect.new()
	_guide_modal.name = "UpgradeGuideModal"
	_guide_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_guide_modal.color = Color(0.08, 0.05, 0.03, 0.68)
	_guide_modal.visible = false
	_guide_modal.z_index = 40
	add_child(_guide_modal)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_guide_modal.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(520, 340)
	PaperTopHudStyle.style_popup_frame(card, "pause", 28.0, 24.0)
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 12)
	card.add_child(vbox)

	var header := HBoxContainer.new()
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_theme_constant_override("separation", 14)
	vbox.add_child(header)

	_guide_icon = TextureRect.new()
	_guide_icon.custom_minimum_size = Vector2(68, 68)
	_guide_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_guide_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	header.add_child(_guide_icon)

	_guide_title = Label.new()
	_guide_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	PaperTopHudStyle.style_label(_guide_title, 26, RED_INK, Color(1, 1, 1, 0), 0)
	header.add_child(_guide_title)

	var info_box := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.95, 0.90, 0.80, 0.92)
	sb.border_color = Color(0.55, 0.38, 0.22, 0.65)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(14)
	info_box.add_theme_stylebox_override("panel", sb)
	vbox.add_child(info_box)

	var info_v := VBoxContainer.new()
	info_v.add_theme_constant_override("separation", 6)
	info_box.add_child(info_v)

	_guide_stats = Label.new()
	_guide_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_guide_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	PaperTopHudStyle.style_label(_guide_stats, 20, Color(0.08, 0.45, 0.22, 1.0), Color(1, 1, 1, 0), 0)
	info_v.add_child(_guide_stats)

	_guide_sub = Label.new()
	_guide_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_guide_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	PaperTopHudStyle.style_label(_guide_sub, 16, SUB_INK, Color(1, 1, 1, 0), 0)
	info_v.add_child(_guide_sub)

	var cost_row := HBoxContainer.new()
	cost_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cost_row.add_theme_constant_override("separation", 8)
	vbox.add_child(cost_row)

	var coin_ic := TextureRect.new()
	coin_ic.custom_minimum_size = Vector2(28, 28)
	coin_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin_ic.texture = _tex_coin
	cost_row.add_child(coin_ic)

	_guide_cost_lbl = Label.new()
	PaperTopHudStyle.style_label(_guide_cost_lbl, 20, Color(0.55, 0.30, 0.04, 1.0), Color(1, 1, 1, 0), 0)
	cost_row.add_child(_guide_cost_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 16)
	vbox.add_child(btn_row)

	var btn_close := Button.new()
	btn_close.text = Loc.pick("Đóng", "Close")
	btn_close.custom_minimum_size = Vector2(150, 50)
	PaperTopHudStyle.style_button(btn_close, "blue", 18)
	btn_close.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -5.0)
		_guide_modal.visible = false
	)
	btn_row.add_child(btn_close)

	_guide_confirm_btn = Button.new()
	_guide_confirm_btn.text = Loc.pick("Nâng cấp", "Upgrade")
	_guide_confirm_btn.custom_minimum_size = Vector2(190, 50)
	PaperTopHudStyle.style_button(_guide_confirm_btn, "gold", 18)
	_guide_confirm_btn.pressed.connect(func():
		if _pending_guide_action.is_valid():
			_pending_guide_action.call()
		_guide_modal.visible = false
	)
	btn_row.add_child(_guide_confirm_btn)


func _open_weapon_guide_modal(w: WeaponData, is_buy: bool) -> void:
	if _guide_modal == null or w == null:
		return
	var wid := w.weapon_id
	var wname := GameManager.get_weapon_display_name(w)
	if is_buy:
		var cost := GameManager.get_weapon_unlock_cost(wid)
		var dmg1 := w.get_damage(1)
		_guide_icon.texture = w.get_equipment_texture(1)
		_guide_title.text = wname
		var stat_lines := [Loc.pick("Sát thương: %d DMG", "Damage: %d DMG") % dmg1]
		if w.max_ammo > 0:
			stat_lines.append(Loc.pick("Đạn tối đa: %d viên", "Max Ammo: %d") % w.get_max_ammo(1))
		_guide_stats.text = "\n".join(stat_lines)
		_guide_sub.text = Loc.pick("Mở khóa để trang bị ngay vào 1 trong 2 ô Vũ khí của Kiri.", "Unlock to equip into one of Kiri's 2 Weapon slots.")
		_guide_cost_lbl.text = "%d" % cost
		var can_buy := GameManager.coins >= cost
		_guide_confirm_btn.disabled = not can_buy
		_guide_confirm_btn.text = Loc.pick("Mua", "Buy")
		_pending_guide_action = func():
			if GameManager.buy_weapon(w, cost):
				_preview_item_id = wid
				_trigger_kiri_showcase(wid)
				_trigger_npc_talk(Loc.pick("Rèn xong %s rồi! Kiri thử chiêu ngay nhé!", "Forged %s! Try it out, Kiri!") % wname)
				_refresh_all()
	else:
		var cur_lvl := GameManager.get_weapon_level(wid)
		var next_lvl := cur_lvl + 1
		var cost := w.get_upgrade_cost(cur_lvl)
		if cost < 0:
			return
		var cur_dmg := w.get_damage(cur_lvl)
		var next_dmg := w.get_damage(next_lvl)
		var add_dmg := next_dmg - cur_dmg
		_guide_icon.texture = w.get_equipment_texture(next_lvl)
		_guide_title.text = wname
		var stat_lines := [Loc.pick("Sát thương: %d → %d  (+%d DMG)", "Damage: %d → %d  (+%d DMG)") % [cur_dmg, next_dmg, add_dmg]]
		if w.max_ammo > 0:
			var cur_a := w.get_max_ammo(cur_lvl)
			var next_a := w.get_max_ammo(next_lvl)
			if next_a > cur_a:
				stat_lines.append(Loc.pick("Đạn tối đa: %d → %d  (+%d viên)", "Max Ammo: %d → %d  (+%d)") % [cur_a, next_a, next_a - cur_a])
		_guide_stats.text = "\n".join(stat_lines)
		var req_ch := GameManager.get_chapter_for_level(GameManager.get_upgrade_required_level(cur_lvl))
		var tier_ok := GameManager.can_upgrade_tier(cur_lvl)
		var coin_ok := GameManager.coins >= cost
		if not tier_ok:
			_guide_sub.text = Loc.pick("Hoàn thành Chương %d để mở khóa bậc tiến hóa này.", "Complete Chapter %d to unlock this upgrade tier.") % req_ch
		else:
			_guide_sub.text = Loc.pick("Sát thương tăng thêm +%d DMG giúp hạ Boss và quái nhanh hơn.", "+%d extra DMG to defeat enemies and bosses faster.") % add_dmg
		_guide_confirm_btn.disabled = (not tier_ok or not coin_ok)
		_guide_confirm_btn.text = Loc.pick("Nâng cấp", "Upgrade")
		_guide_cost_lbl.text = "%d" % cost
		_pending_guide_action = func():
			if GameManager.upgrade_weapon(w):
				_preview_item_id = wid
				_trigger_kiri_showcase(wid)
				_trigger_npc_talk(Loc.pick("Sắc bén tuyệt đối! %s đã mạnh hơn!", "Razor sharp! %s is stronger now!") % wname)
				_refresh_all()
	_guide_modal.visible = true


func _open_shield_guide_modal() -> void:
	if _guide_modal == null:
		return
	var cur_lvl := GameManager.shield_level
	var next_lvl := cur_lvl + 1
	var cost := GameManager.get_shield_upgrade_cost()
	if cost < 0:
		return
	var cur_hp := GameManager.get_max_player_hp()
	var next_hp := cur_hp + 25
	_guide_icon.texture = WeaponData.load_equipment_texture("shield", next_lvl)
	_guide_title.text = Loc.pick("Khiên Giấy", "Paper Shield")
	_guide_stats.text = Loc.pick("Giáp Khiên: %d → %d lớp (+1 giáp)\nMáu tối đa: %d → %d HP (+25 HP)", "Shield: %d → %d charges (+1 shield)\nMax HP: %d → %d HP (+25 HP)") % [cur_lvl, next_lvl, cur_hp, next_hp]
	var req_ch := GameManager.get_chapter_for_level(GameManager.get_upgrade_required_level(cur_lvl))
	var tier_ok := GameManager.can_upgrade_tier(cur_lvl)
	var coin_ok := GameManager.coins >= cost
	var bonus_tip := Loc.pick("Mỗi lớp giáp giảm 50% sát thương nhận vào.", "Each shield charge reduces incoming damage by 50%.")
	if next_lvl >= 5:
		bonus_tip = Loc.pick("Bậc tối đa giảm 65% sát thương và tự hồi lớp giáp theo thời gian!", "Max tier reduces damage by 65% and auto-regenerates shield charges!")
	_guide_sub.text = (Loc.pick("Hoàn thành Chương %d để mở khóa bậc tiến hóa này.", "Complete Chapter %d to unlock this upgrade tier.") % req_ch) if not tier_ok else bonus_tip
	_guide_confirm_btn.disabled = (not tier_ok or not coin_ok)
	_guide_confirm_btn.text = Loc.pick("Nâng cấp", "Upgrade")
	_guide_cost_lbl.text = "%d" % cost
	_pending_guide_action = func():
		if GameManager.upgrade_shield():
			_preview_item_id = "shield"
			_trigger_kiri_showcase(_preview_weapon_id, false)
			AudioManager.play_sfx("heal", -1.0, 0.03)
			_trigger_npc_talk(Loc.pick("Bộ giáp mới giúp Kiri lên %d HP và %d lớp giáp!", "New armor boosts Kiri to %d HP and %d shield charges!") % [GameManager.get_max_player_hp(), GameManager.get_max_shield_charges()])
			_refresh_all()
	_guide_modal.visible = true


func _build_charms_and_pet_tab() -> void:
	scroll_list.add_theme_constant_override("separation", 6)
	var pet_card := _make_kit_card(GameManager.pet_crane_level >= 1, true)
	pet_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pet_row := HBoxContainer.new()
	pet_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pet_row.add_theme_constant_override("separation", 10)
	pet_card.add_child(pet_row)

	var pet_ic := TextureRect.new()
	pet_ic.custom_minimum_size = Vector2(48, 48)
	pet_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pet_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pet_ic.texture = SpriteHelper25D.load_cached_tex("res://assets/textures/companions/origami_crane/fly_0.png")
	pet_row.add_child(pet_ic)

	var pet_col := VBoxContainer.new()
	pet_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pet_col.add_theme_constant_override("separation", 2)
	pet_row.add_child(pet_col)

	var p_lvl := GameManager.pet_crane_level
	var pet_title := Label.new()
	pet_title.text = Loc.pick("Chim Hạc Giấy", "Paper Crane")
	_make_wrap_label(pet_title, 18, INK)
	pet_col.add_child(pet_title)

	var pet_desc := Label.new()
	pet_desc.text = Loc.pick("Mẹo Boss · Tự mổ 14→22 ST · +10% Xu khi tối đa", "Boss tips · Auto-peck 14→22 DMG · +10% Coins at max")
	_make_wrap_label(pet_desc, 15, SUB_INK)
	pet_col.add_child(pet_desc)

	var p_cost := GameManager.get_pet_upgrade_cost()
	var b_pet := Button.new()
	b_pet.custom_minimum_size = Vector2(138, 38)
	if p_cost < 0:
		b_pet.text = "MAX ★"
		b_pet.disabled = true
	elif p_lvl <= 0:
		b_pet.text = "%d" % p_cost
		b_pet.icon = _tex_coin
		b_pet.expand_icon = true
		b_pet.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b_pet.disabled = (GameManager.coins < p_cost)
	else:
		b_pet.text = "%d" % p_cost
		b_pet.icon = _tex_coin
		b_pet.expand_icon = true
		b_pet.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b_pet.disabled = (GameManager.coins < p_cost)
	_style_kit_pill_button(b_pet, 16)
	b_pet.pressed.connect(func():
		if GameManager.upgrade_pet_crane():
			_pet_glow_timer = 1.6
			AudioManager.play_sfx("crane_guide", -1.0, 0.03)
			_trigger_npc_talk(Loc.pick("Hạc Giấy đã sẵn sàng bay bên vai Kiri!", "The Paper Crane is ready to fly beside Kiri!"))
			_refresh_all()
	)
	pet_row.add_child(b_pet)
	scroll_list.add_child(pet_card)

	var hdr := Label.new()
	hdr.text = Loc.pick("Phù Hiệu Giấy Thụ Động (%d/%d)", "Passive Paper Charms (%d/%d)") % [GameManager.equipped_charms.size(), GameManager.MAX_CHARMS]
	_make_wrap_label(hdr, 17, INK)
	scroll_list.add_child(hdr)

	var charm_grid := GridContainer.new()
	charm_grid.columns = 2
	charm_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	charm_grid.add_theme_constant_override("h_separation", 8)
	charm_grid.add_theme_constant_override("v_separation", 6)
	scroll_list.add_child(charm_grid)

	for c in GameManager.CHARM_CATALOG:
		var cid := str(c["id"])
		var unlocked := GameManager.is_charm_unlocked(cid)
		var equipped := GameManager.is_charm_equipped(cid)
		var card := _make_kit_card(equipped, true)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		var vbox := VBoxContainer.new()
		vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vbox.add_theme_constant_override("separation", 3)
		card.add_child(vbox)

		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 8)
		vbox.add_child(row)

		var ic := TextureRect.new()
		ic.custom_minimum_size = Vector2(34, 34)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var ic_path := str(c.get("icon", ""))
		ic.texture = SpriteHelper25D.load_cached_tex(ic_path)
		row.add_child(ic)

		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 1)
		row.add_child(col)

		var nm := Label.new()
		nm.text = GameManager.get_charm_display_name(c)
		_make_wrap_label(nm, 16, RED_INK if equipped else INK)
		col.add_child(nm)

		var ds := Label.new()
		ds.text = GameManager.get_charm_display_desc(c)
		_make_wrap_label(ds, 14, SUB_INK)
		col.add_child(ds)

		var cbtn := Button.new()
		cbtn.custom_minimum_size = Vector2(112, 34)
		cbtn.size_flags_horizontal = Control.SIZE_SHRINK_END
		if not unlocked:
			var cost := int(c["cost"])
			cbtn.text = "%d" % cost
			cbtn.icon = _tex_coin
			cbtn.expand_icon = true
			cbtn.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			cbtn.disabled = (GameManager.coins < cost)
			_style_kit_pill_button(cbtn, 16, Color(1.0, 0.72, 0.62, 1.0) if not cbtn.disabled else Color.WHITE, CREAM_TXT)
			cbtn.pressed.connect(func():
				if GameManager.buy_charm(cid):
					AudioManager.play_sfx("powerup", -2.0, 0.03)
					_trigger_npc_talk(Loc.pick("Đã gấp xong %s cho Kiri!", "Folded %s for Kiri!") % GameManager.get_charm_display_name(c))
					_refresh_all()
			)
		else:
			cbtn.text = Loc.pick("Đã gắn ✓", "Equipped ✓") if equipped else Loc.pick("Gắn", "Equip")
			_style_kit_pill_button(cbtn, 16, Color(1.0, 0.86, 0.56, 1.0) if equipped else Color.WHITE, CREAM_TXT)
			cbtn.pressed.connect(func():
				GameManager.toggle_equip_charm(cid)
				AudioManager.play_sfx("ui_click", -5.0)
				_refresh_all()
			)
		vbox.add_child(cbtn)
		charm_grid.add_child(card)


func _build_jade_and_challenges_tab(target_list: VBoxContainer = null) -> void:
	var list_box := target_list if target_list != null else scroll_list
	list_box.add_theme_constant_override("separation", 8)
	var jade_card := _make_kit_card(GameManager.jade_shards >= 5, true)
	jade_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var j_row := HBoxContainer.new()
	j_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	j_row.add_theme_constant_override("separation", 10)
	jade_card.add_child(j_row)

	var j_img := TextureRect.new()
	j_img.custom_minimum_size = Vector2(80, 80)
	j_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	j_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	j_img.texture = SpriteHelper25D.load_cached_tex("res://assets/textures/rendered/%s.png" % ("jade_complete" if GameManager.jade_shards >= 5 else "jade_shards"))
	j_row.add_child(j_img)

	var j_col := VBoxContainer.new()
	j_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	j_col.add_theme_constant_override("separation", 3)
	j_row.add_child(j_col)

	var j_hdr := Label.new()
	j_hdr.text = Loc.pick("Ngọc Bội Ánh Sáng (%d/5)", "Jade Gem of Light (%d/5)") % GameManager.jade_shards
	_make_wrap_label(j_hdr, 19, INK)
	j_col.add_child(j_hdr)

	for i in range(5):
		var unlocked := (i + 1 <= GameManager.jade_shards)
		var b_lbl := Label.new()
		var buff_txt := JADE_CHAPTER_BUFFS[i] if Loc.is_vi() else JADE_CHAPTER_BUFFS_EN[i]
		b_lbl.text = "%s %s" % ["✓" if unlocked else "○", buff_txt]
		_make_wrap_label(b_lbl, 15, INK if unlocked else SUB_INK)
		j_col.add_child(b_lbl)

	list_box.add_child(jade_card)

	var ch_hdr := Label.new()
	ch_hdr.text = Loc.pick("Thử Thách Ông Cụ Vá Sách", "Bookbinder's Challenges")
	_make_wrap_label(ch_hdr, 19, INK)
	list_box.add_child(ch_hdr)

	for entry in GameManager.CHALLENGE_CATALOG:
		var cid := str(entry["id"])
		var reward := int(entry["reward"])
		var prog := GameManager.get_challenge_progress(cid)
		var completed := bool(prog["completed"])
		var claimed := bool(prog["claimed"])

		var card := _make_kit_card(completed and not claimed, true)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 2)
		row.add_child(col)

		var t_lbl := Label.new()
		t_lbl.text = "%s (%d/%d)" % [GameManager.get_challenge_display_title(entry), int(prog["current"]), int(prog["target"])]
		_make_wrap_label(t_lbl, 18, RED_INK if (completed and not claimed) else INK)
		col.add_child(t_lbl)

		var d_lbl := Label.new()
		d_lbl.text = GameManager.get_challenge_display_desc(entry)
		_make_wrap_label(d_lbl, 15, SUB_INK)
		col.add_child(d_lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(130, 42)
		if claimed:
			btn.text = Loc.pick("Đã nhận ✓", "Claimed ✓")
			btn.disabled = true
			_style_kit_pill_button(btn, 16)
		elif completed:
			btn.text = "+%d" % reward
			btn.icon = _tex_coin
			btn.expand_icon = true
			btn.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			_style_kit_pill_button(btn, 16, Color(1.0, 0.70, 0.58, 1.0), CREAM_TXT)
			btn.pressed.connect(func():
				var got := GameManager.claim_challenge(cid)
				if got > 0:
					AudioManager.play_sfx("coin", -2.0, 0.03)
					_trigger_npc_talk(Loc.pick("Phần thưởng +%d Xu cho sự nỗ lực của Kiri!", "+%d Coins rewarded for Kiri's courage!") % got)
					_refresh_all()
			)
		else:
			btn.text = "+%d" % reward
			btn.icon = _tex_coin
			btn.expand_icon = true
			btn.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			btn.disabled = true
			_style_kit_pill_button(btn, 16)
		row.add_child(btn)
		list_box.add_child(card)


func _open_map_modal() -> void:
	AudioManager.play_sfx("ui_click", -5.0)
	if _map_view == null and map_host != null:
		_map_view = WorldMapView.new()
		_map_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_map_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
		map_host.add_child(_map_view)
	if modal_title:
		modal_title.text = Loc.pick("Bản Đồ Hành Trình 5 Chương", "5-Chapter Journey Map")
	world_map_modal.visible = true
	if _map_view:
		_map_view.show_static_progress(GameManager.unlocked_level, GameManager.highest_completed_level)


func _find_weapon(wid: String) -> WeaponData:
	for w in _catalog:
		if w.weapon_id == wid:
			return w
	return null


func _process(delta: float) -> void:
	_anim_time += delta

	if _npc_talk_timer > 0.0:
		_npc_talk_timer = maxf(0.0, _npc_talk_timer - delta)
		if _npc_talk_timer <= 0.0 and bookbinder_bubble:
			bookbinder_bubble.visible = false
	if bookbinder_sprite:
		var n_frames := _npc_talk_frames if (_npc_talk_timer > 0.0 and not _npc_talk_frames.is_empty()) else _npc_idle_frames
		if not n_frames.is_empty():
			var fps := 8.0 if _npc_talk_timer > 0.0 else 5.0
			var n_tex := n_frames[int(floor(_anim_time * fps)) % n_frames.size()]
			if bookbinder_sprite.texture != n_tex:
				bookbinder_sprite.texture = n_tex

	if _kiri_attack_timer > 0.0 and not _kiri_attack_frames.is_empty() and kiri_sprite:
		_kiri_attack_timer = maxf(0.0, _kiri_attack_timer - delta)
		var progress := 1.0 - (_kiri_attack_timer / maxf(0.01, _kiri_attack_dur))
		var idx := clampi(int(floor(progress * float(_kiri_attack_frames.size()))), 0, _kiri_attack_frames.size() - 1)
		var a_tex := _kiri_attack_frames[idx]
		if kiri_sprite.texture != a_tex:
			kiri_sprite.texture = a_tex
	elif kiri_sprite and not _kiri_idle_frames.is_empty():
		var i_tex := _kiri_idle_frames[int(floor(_anim_time * 4.2)) % _kiri_idle_frames.size()]
		if kiri_sprite.texture != i_tex:
			kiri_sprite.texture = i_tex

	if pet_crane_sprite and pet_crane_sprite.visible:
		if _pet_glow_timer > 0.0:
			_pet_glow_timer = maxf(0.0, _pet_glow_timer - delta)
		var p_frames := _pet_glow_frames if (_pet_glow_timer > 0.0 and not _pet_glow_frames.is_empty()) else _pet_fly_frames
		if not p_frames.is_empty():
			var p_tex := p_frames[int(floor(_anim_time * 9.5)) % p_frames.size()]
			if pet_crane_sprite.texture != p_tex:
				pet_crane_sprite.texture = p_tex
		var hover := sin(_anim_time * 4.2) * 8.0
		pet_crane_sprite.offset_top = hover
		pet_crane_sprite.offset_bottom = hover


func _apply_safe_area() -> void:
	PaperTopHudStyle.apply_safe_area(safe_margin, 20, 14, 20, 14, 0.06)
