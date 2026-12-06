extends Control

const KIT_DIR: String = "res://assets/textures/ui/forge_kit/"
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
@onready var btn_home: Button = $SafeMargin/RootControl/TopLeftRibbon/TopLeftHBox/BtnHome
@onready var coin_icon: TextureRect = $SafeMargin/RootControl/TopLeftRibbon/TopLeftHBox/CoinRow/CoinIcon
@onready var coin_lbl: Label = $SafeMargin/RootControl/TopLeftRibbon/TopLeftHBox/CoinRow/CoinLbl
@onready var jade_icon: TextureRect = $SafeMargin/RootControl/TopLeftRibbon/TopLeftHBox/JadeRow/JadeIcon
@onready var jade_lbl: Label = $SafeMargin/RootControl/TopLeftRibbon/TopLeftHBox/JadeRow/JadeLbl
@onready var stage_icon: TextureRect = $SafeMargin/RootControl/TopLeftRibbon/TopLeftHBox/StageRow/StageIcon
@onready var stage_lbl: Label = $SafeMargin/RootControl/TopLeftRibbon/TopLeftHBox/StageRow/StageLbl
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
@onready var launch_lbl: Label = $SafeMargin/RootControl/RightLedgerCol/LedgerSheet/LedgerVBox/LowerTray/BtnLaunch/LaunchLbl

@onready var world_map_modal: ColorRect = $WorldMapModal
@onready var modal_frame: PanelContainer = $WorldMapModal/ModalFrame
@onready var modal_title: Label = $WorldMapModal/ModalFrame/ModalVBox/ModalTop/ModalTitle
@onready var btn_close_map: Button = $WorldMapModal/ModalFrame/ModalVBox/ModalTop/BtnCloseMap
@onready var map_host: PanelContainer = $WorldMapModal/ModalFrame/ModalVBox/MapHost

var _catalog: Array[WeaponData] = []
var _current_tab: int = 0
var _selected_slot: int = 0
var _preview_item_id: String = "sword"
var _preview_weapon_id: String = "sword"
var _kit_cache: Dictionary = {}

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

	_refresh_all()


func _load_kit(fname: String) -> Texture2D:
	if _kit_cache.has(fname):
		return _kit_cache[fname] as Texture2D
	var p := KIT_DIR + fname
	if ResourceLoader.exists(p):
		var t := load(p) as Texture2D
		_kit_cache[fname] = t
		return t
	return null


func _load_kit_cropped(cache_key: String, fname: String, region: Rect2i, scale_factor: float = 1.0) -> Texture2D:
	if _kit_cache.has(cache_key):
		return _kit_cache[cache_key] as Texture2D
	var base_tex := _load_kit(fname)
	if base_tex == null:
		return null
	var src_img := base_tex.get_image()
	if src_img == null:
		return base_tex
	if src_img.is_compressed():
		src_img.decompress()
	var cropped := src_img.get_region(region)
	if scale_factor > 0.0 and not is_equal_approx(scale_factor, 1.0):
		var tw := maxi(8, int(round(float(cropped.get_width()) * scale_factor)))
		var th := maxi(8, int(round(float(cropped.get_height()) * scale_factor)))
		cropped.resize(tw, th, Image.INTERPOLATE_LANCZOS)
	var out_tex := ImageTexture.create_from_image(cropped)
	_kit_cache[cache_key] = out_tex
	return out_tex


func _load_kit_symmetric(cache_key: String, fname: String, left_w: int, right_mirror_w: int, src_y: int, src_h: int) -> Texture2D:
	if _kit_cache.has(cache_key):
		return _kit_cache[cache_key] as Texture2D
	var base_tex := _load_kit(fname)
	if base_tex == null:
		return null
	var src_img := base_tex.get_image()
	if src_img == null:
		return base_tex
	if src_img.is_compressed():
		src_img.decompress()
	var total_w := left_w + right_mirror_w
	var out_img := Image.create(total_w, src_h, false, src_img.get_format())
	out_img.blit_rect(src_img, Rect2i(2, src_y, left_w, src_h), Vector2i(0, 0))
	var right_part := src_img.get_region(Rect2i(2, src_y, right_mirror_w, src_h))
	right_part.flip_x()
	out_img.blit_rect(right_part, Rect2i(0, 0, right_mirror_w, src_h), Vector2i(left_w, 0))
	var out_tex := ImageTexture.create_from_image(out_img)
	_kit_cache[cache_key] = out_tex
	return out_tex


func _make_jade_tab_texture() -> Texture2D:
	const CACHE_KEY := "tab_jade_blank"
	if _kit_cache.has(CACHE_KEY):
		return _kit_cache[CACHE_KEY] as Texture2D
	var base_tex := _load_kit("ui_tab_charms.png")
	if base_tex == null:
		return null
	var src_img := base_tex.get_image()
	if src_img == null:
		return base_tex
	if src_img.is_compressed():
		src_img.decompress()
	var out_img := src_img.duplicate() as Image
	var clean_strip := src_img.get_region(Rect2i(186, 35, 30, 217))
	out_img.blit_rect(clean_strip, Rect2i(0, 0, 30, 217), Vector2i(92, 35))
	out_img.blit_rect(clean_strip, Rect2i(0, 0, 30, 217), Vector2i(122, 35))
	out_img.blit_rect(clean_strip, Rect2i(0, 0, 30, 217), Vector2i(152, 35))
	out_img.blit_rect(clean_strip, Rect2i(0, 0, 4, 217), Vector2i(182, 35))
	var out_tex := ImageTexture.create_from_image(out_img)
	_kit_cache[CACHE_KEY] = out_tex
	return out_tex


func _make_kit_9slice_tex(
	tex: Texture2D,
	ml: float,
	mr: float,
	mt: float,
	mb: float,
	pad_l: float,
	pad_r: float,
	pad_t: float,
	pad_b: float,
	tint: Color = Color.WHITE
) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = ml
	sb.texture_margin_right = mr
	sb.texture_margin_top = mt
	sb.texture_margin_bottom = mb
	sb.content_margin_left = pad_l
	sb.content_margin_right = pad_r
	sb.content_margin_top = pad_t
	sb.content_margin_bottom = pad_b
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.modulate_color = tint
	return sb


func _style_kit_pill_button(btn: Button, font_sz: int = 14, tint: Color = Color.WHITE, font_col: Color = CREAM_TXT) -> void:
	if btn == null:
		return
	var pill_tex := _load_kit_cropped("pill_clean_sm", "ui_btn_price_pill.png", Rect2i(2, 2, 286, 141), 0.42)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.add_theme_constant_override("h_separation", 6)
	var warm_tint := Color(1.06, 1.02, 0.96, 1.0) * tint
	var n := _make_kit_9slice_tex(pill_tex, 13.0, 13.0, 12.0, 15.0, 14.0, 14.0, 4.0, 7.0, warm_tint)
	var h := _make_kit_9slice_tex(pill_tex, 13.0, 13.0, 12.0, 15.0, 14.0, 14.0, 4.0, 7.0, warm_tint.lightened(0.08))
	var p := _make_kit_9slice_tex(pill_tex, 13.0, 13.0, 12.0, 15.0, 14.0, 14.0, 5.0, 6.0, warm_tint.darkened(0.10))
	var d := _make_kit_9slice_tex(pill_tex, 13.0, 13.0, 12.0, 15.0, 14.0, 14.0, 4.0, 7.0, Color(0.84, 0.80, 0.76, 0.84))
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


func _bind_texture_btn_hover(tb: TextureButton) -> void:
	if tb == null:
		return
	tb.mouse_entered.connect(func():
		if not tb.disabled:
			tb.modulate = Color(1.07, 1.05, 1.02, 1.0)
	)
	tb.mouse_exited.connect(func():
		tb.modulate = Color(0.75, 0.72, 0.68, 0.62) if tb.disabled else Color.WHITE
	)
	tb.button_down.connect(func():
		if not tb.disabled:
			tb.modulate = Color(0.88, 0.85, 0.80, 1.0)
	)
	tb.button_up.connect(func():
		tb.modulate = Color(0.75, 0.72, 0.68, 0.62) if tb.disabled else Color.WHITE
	)


func _apply_forge_kit_theme() -> void:
	_tex_coin = _load_kit("ui_icon_coin.png")
	_tex_jade = _load_kit("ui_icon_jade.png")
	_tex_star_full = _load_kit("ui_star_filled.png")
	_tex_star_empty = _load_kit("ui_star_empty.png")

	# Tạo bản textures đã cắt sạch mảnh thừa & ghép đối xứng 4 cạnh hoàn chỉnh trong bộ nhớ
	var ribbon_sym := _load_kit_symmetric("ribbon_sym", "ui_ribbon_top.png", 180, 180, 2, 129)
	var board_sym := _load_kit_symmetric("board_sym", "ui_board_cream.png", 142, 142, 2, 242)
	var sock_clean := _load_kit_cropped("sock_clean", "ui_socket_charm.png", Rect2i(56, 2, 257, 256))
	var map_clean := _load_kit_cropped("map_clean", "ui_btn_world_map.png", Rect2i(96, 0, 248, 257))
	var slot_clean_sm := _load_kit_cropped("slot_clean_sm", "ui_slot_weapon.png", Rect2i(2, 2, 262, 274), 0.36)

	if upper_content:
		upper_content.add_theme_stylebox_override("panel", StyleBoxEmpty.new())

	if top_left_ribbon:
		top_left_ribbon.add_theme_stylebox_override("panel", _make_kit_9slice_tex(ribbon_sym, 84.0, 84.0, 26.0, 32.0, 62.0, 62.0, 10.0, 14.0))
	if armor_tag:
		armor_tag.add_theme_stylebox_override("panel", _make_kit_9slice_tex(slot_clean_sm, 14.0, 14.0, 12.0, 14.0, 14.0, 14.0, 8.0, 10.0, Color(1.08, 1.04, 0.98, 1.0)))
	if bookbinder_bubble:
		bookbinder_bubble.add_theme_stylebox_override("panel", _make_kit_9slice_tex(board_sym, 34.0, 34.0, 34.0, 34.0, 18.0, 18.0, 14.0, 14.0))
	if ledger_sheet:
		ledger_sheet.add_theme_stylebox_override("panel", _make_kit_9slice_tex(board_sym, 36.0, 36.0, 36.0, 36.0, 24.0, 24.0, 20.0, 24.0))
	if modal_frame:
		modal_frame.add_theme_stylebox_override("panel", _make_kit_9slice_tex(board_sym, 36.0, 36.0, 36.0, 36.0, 22.0, 22.0, 18.0, 18.0))

	if coin_icon:
		coin_icon.texture = _tex_coin
	if jade_icon:
		jade_icon.texture = _tex_jade
	if stage_icon:
		stage_icon.texture = PaperTopHudStyle.load_tex("icon_stage.png")

	_style_kit_pill_button(btn_home, 22)
	if btn_home:
		var pill_tex_h := _load_kit_cropped("pill_clean_sm", "ui_btn_price_pill.png", Rect2i(2, 2, 286, 141), 0.42)
		var h_sb := _make_kit_9slice_tex(pill_tex_h, 13.0, 13.0, 12.0, 15.0, 8.0, 8.0, 3.0, 5.0)
		btn_home.add_theme_stylebox_override("normal", h_sb)
		btn_home.add_theme_stylebox_override("hover", h_sb)
		btn_home.add_theme_stylebox_override("pressed", h_sb)
	_style_ink_label(coin_lbl, 24, INK)
	_style_ink_label(jade_lbl, 22, INK)
	_style_ink_label(stage_lbl, 18, SUB_INK)
	_style_ink_label(armor_lbl, 18, CREAM_TXT)
	if armor_lbl:
		PaperTopHudStyle.style_label(armor_lbl, 18, CREAM_TXT, INK, 2)
	_style_ink_label(bubble_lbl, 18, INK)
	_style_ink_label(equipped_title, 17, INK)
	_style_ink_label(charms_title, 17, INK)
	_style_ink_label(refund_lbl, 15, SUB_INK)

	if btn_map:
		btn_map.texture_normal = map_clean
		_bind_texture_btn_hover(btn_map)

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
		var vbar := tab_scroll.get_v_scroll_bar()
		if vbar:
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

	if charm1_bg:
		charm1_bg.texture = sock_clean
	if charm2_bg:
		charm2_bg.texture = sock_clean

	if btn_refund:
		btn_refund.texture_normal = _load_kit("ui_btn_refund.png")
		_bind_texture_btn_hover(btn_refund)

	if btn_boss_rush:
		var rush_icon_path := "res://assets/textures/items_charms/endgame/icon_boss_rush.png"
		if ResourceLoader.exists(rush_icon_path):
			btn_boss_rush.icon = load(rush_icon_path) as Texture2D
			btn_boss_rush.expand_icon = true
		_style_kit_pill_button(btn_boss_rush, 16, Color(1.0, 0.88, 0.72, 1.0), CREAM_TXT)

	if btn_launch:
		btn_launch.texture_normal = _load_kit("ui_btn_play_red.png")
		_bind_texture_btn_hover(btn_launch)
	if launch_lbl:
		PaperTopHudStyle.style_label(launch_lbl, 19, CREAM_TXT, INK, 3)

	_style_ink_label(modal_title, 25, INK)
	_style_kit_pill_button(btn_close_map, 19, Color(0.95, 0.54, 0.44, 1.0), CREAM_TXT)

	_map_view = WorldMapView.new()
	_map_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_host.add_child(_map_view)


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
		var ip := "res://assets/textures/npcs/bookbinder/idle_%d.png" % i
		var tp := "res://assets/textures/npcs/bookbinder/talk_quest_%d.png" % i
		var fp := "res://assets/textures/companions/origami_crane/fly_%d.png" % i
		var gp := "res://assets/textures/companions/origami_crane/glow_pickup_%d.png" % i
		if ResourceLoader.exists(ip):
			_npc_idle_frames.append(load(ip) as Texture2D)
		if ResourceLoader.exists(tp):
			_npc_talk_frames.append(load(tp) as Texture2D)
		if ResourceLoader.exists(fp):
			_pet_fly_frames.append(load(fp) as Texture2D)
		if ResourceLoader.exists(gp):
			_pet_glow_frames.append(load(gp) as Texture2D)


func _load_kiri_preview_frames(wid: String) -> void:
	_preview_weapon_id = wid
	_kiri_idle_frames.clear()
	_kiri_attack_frames.clear()
	var lvl := clampi(GameManager.get_weapon_level(wid), 1, 5)
	var folder := "res://assets/textures/kiri_weapons/%s/lv%d/" % [wid, lvl]
	for i in range(2):
		var ip := "%sidle_%d.png" % [folder, i]
		if ResourceLoader.exists(ip):
			_kiri_idle_frames.append(load(ip) as Texture2D)
	for i in range(6):
		var ap := "%sattack_%d.png" % [folder, i]
		if ResourceLoader.exists(ap):
			_kiri_attack_frames.append(load(ap) as Texture2D)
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
		return "Phía trước là Boss Khủng Màn %d! Cháu nhớ nâng Khiên và gắn đủ Phù Hiệu nhé!" % nxt
	if GameManager.is_chase_level(nxt):
		return "Màn %d là Màn Rượt Đuổi! Hãy mang theo vũ khí linh hoạt và Bước Chân Gió!" % nxt
	return "Chạm vào vũ khí để xem Kiri vung thử, hoặc bấm Hoàn Xu để đổi lối chơi miễn phí!"


func select_tab(idx: int) -> void:
	_current_tab = clampi(idx, 0, 2)
	_refresh_tab_buttons()
	_rebuild_tab_content()


func _on_equipped_slot_clicked(slot_idx: int) -> void:
	_selected_slot = slot_idx
	AudioManager.play_sfx("ui_click", -5.0)
	if slot_idx < GameManager.equipped_weapons.size():
		var wid := GameManager.equipped_weapons[slot_idx]
		_preview_item_id = wid
		_trigger_kiri_showcase(wid)
	_refresh_lower_tray()
	_rebuild_tab_content()


func _on_refund_pressed() -> void:
	var refunded := 0
	var item_label := ""
	if _preview_item_id == "shield":
		refunded = GameManager.refund_shield_upgrades()
		item_label = "Khiên Giấy"
	else:
		var w := _find_weapon(_preview_item_id)
		if w != null:
			refunded = GameManager.refund_weapon_upgrades(w)
			item_label = w.weapon_name
	if refunded > 0:
		AudioManager.play_sfx("coin", -1.5, 0.04)
		_trigger_kiri_showcase(_preview_weapon_id, false)
		_trigger_npc_talk("Đã hoàn lại +%d Xu nâng cấp từ %s!" % [refunded, item_label])
		_refresh_all()


func _refresh_all() -> void:
	var lvl := clampi(GameManager.unlocked_level, 1, GameManager.MAX_LEVELS)
	var ch := GameManager.get_chapter_for_level(lvl)
	if coin_lbl:
		coin_lbl.text = "%d" % GameManager.coins
	if jade_lbl:
		jade_lbl.text = "%d/5" % GameManager.jade_shards
	if stage_lbl:
		stage_lbl.text = "Màn %d/50 · Ch.%d" % [lvl, ch]

	if outfit_icon:
		outfit_icon.texture = WeaponData.load_equipment_texture("kiri_outfit", GameManager.shield_level)
	if armor_lbl:
		armor_lbl.text = "Giáp Lv.%d · HP %d" % [GameManager.shield_level, GameManager.get_max_player_hp()]
	if pet_crane_sprite:
		pet_crane_sprite.visible = (GameManager.pet_crane_level >= 1)

	_refresh_launch_bar()
	_refresh_tab_buttons()
	_refresh_lower_tray()
	_rebuild_tab_content()


func _refresh_launch_bar() -> void:
	var nxt := clampi(GameManager.unlocked_level, 1, GameManager.MAX_LEVELS)
	if launch_lbl:
		launch_lbl.text = "Màn %d" % nxt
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
	var slot_clean_sm := _load_kit_cropped("slot_clean_sm", "ui_slot_weapon.png", Rect2i(2, 2, 262, 274), 0.36)
	for i in range(2):
		var sp := slot_panels[i] as PanelContainer
		var sb := slot_btns[i] as Button
		var active_target := (i == _selected_slot)
		sp.add_theme_stylebox_override(
			"panel",
			_make_kit_9slice_tex(
				slot_clean_sm,
				14.0, 14.0, 14.0, 18.0,
				8.0, 8.0, 8.0, 10.0,
				Color(1.18, 1.06, 0.72, 1.0) if active_target else Color(0.92, 0.88, 0.84, 1.0)
			)
		)

		if i < GameManager.equipped_weapons.size():
			var wid := GameManager.equipped_weapons[i]
			var w := _find_weapon(wid)
			var wlvl := GameManager.get_weapon_level(wid)
			sb.icon = w.get_equipment_texture(wlvl) if w else null
			sb.text = ""
			sb.tooltip_text = "%s Lv.%d" % [w.weapon_name, wlvl] if w else wid
		else:
			sb.icon = null
			sb.text = "Ô %d" % (i + 1)
			sb.add_theme_font_size_override("font_size", 17)
			sb.add_theme_color_override("font_color", SUB_INK)

	var c_btns := [charm1_btn, charm2_btn]
	for i in range(2):
		var cb := c_btns[i] as Button
		if i < GameManager.equipped_charms.size():
			var cid := GameManager.equipped_charms[i]
			var info := GameManager.get_charm_info(cid)
			var ic_path := str(info.get("icon", ""))
			cb.icon = load(ic_path) as Texture2D if ResourceLoader.exists(ic_path) else null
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
		refund_lbl.text = "+%d Xu" % refund_amt if refund_amt > 0 else "Hoàn Xu"


func _rebuild_tab_content() -> void:
	for child in grid_tab0.get_children():
		child.queue_free()
	for child in scroll_list.get_children():
		child.queue_free()

	grid_tab0.visible = (_current_tab == 0)
	tab_scroll.visible = (_current_tab != 0)

	match _current_tab:
		0:
			_build_weapons_and_shield_grid()
		1:
			_build_charms_and_pet_tab()
		2:
			_build_jade_and_challenges_tab()


func _make_kit_card(selected: bool = false, compact_rows: bool = false) -> PanelContainer:
	var card := PanelContainer.new()
	var m_side := 22.0
	var m_vert := 22.0
	var pad_x := 24.0
	var pad_t := 20.0
	var pad_b := 22.0
	var scale_f := 0.55
	var key_prefix := "sm"
	if compact_rows:
		m_side = 17.0
		m_vert = 17.0
		pad_x = 18.0
		pad_t = 13.0
		pad_b = 14.0
		scale_f = 0.42
		key_prefix = "row"
	if selected:
		var sel_clean := _load_kit_cropped("card_sel_" + key_prefix, "ui_card_selected.png", Rect2i(63, 2, 240, 299), scale_f)
		card.add_theme_stylebox_override("panel", _make_kit_9slice_tex(sel_clean, m_side, m_side, m_vert, m_vert, pad_x, pad_x, pad_t, pad_b))
	else:
		var kraft_clean := _load_kit_cropped("card_kraft_" + key_prefix, "ui_card_kraft.png", Rect2i(108, 2, 234, 296), scale_f)
		card.add_theme_stylebox_override("panel", _make_kit_9slice_tex(kraft_clean, m_side, m_side, m_vert, m_vert, pad_x, pad_x, pad_t, pad_b))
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
		name_lbl.text = w.weapon_name
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_lbl.custom_minimum_size.x = 1.0
		_style_ink_label(name_lbl, 17, INK)
		top_row.add_child(name_lbl)

		if unlocked:
			var slot_idx := GameManager.equipped_weapons.find(wid)
			if slot_idx >= 0:
				var slot_tag := Label.new()
				slot_tag.text = "[Ô%d]" % (slot_idx + 1)
				_style_ink_label(slot_tag, 14, RED_INK)
				top_row.add_child(slot_tag)

		if unlocked:
			vbox.add_child(_make_star_row(lvl))
		else:
			var locked_lbl := Label.new()
			locked_lbl.text = "Chưa mở"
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
				_trigger_npc_talk("Cần %d Xu để rèn %s cho Kiri!" % [need, w_obj.weapon_name])
			_refresh_all()
		)
		vbox.add_child(icon_btn)

		var action_btn := Button.new()
		action_btn.custom_minimum_size = Vector2(0, 38)
		if not unlocked:
			var cost := GameManager.get_weapon_unlock_cost(wid)
			action_btn.text = "Mua %d" % cost
			action_btn.icon = _tex_coin
			action_btn.expand_icon = true
			action_btn.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			action_btn.disabled = (GameManager.coins < cost)
			_style_kit_pill_button(action_btn, 17, Color(1.0, 0.65, 0.56, 1.0) if not action_btn.disabled else Color.WHITE, CREAM_TXT)
			action_btn.pressed.connect(func():
				if GameManager.buy_weapon(w_obj, cost):
					_preview_item_id = wid_ref
					_trigger_kiri_showcase(wid_ref)
					_trigger_npc_talk("Rèn xong %s rồi! Kiri thử chiêu ngay nhé!" % w_obj.weapon_name)
					_refresh_all()
			)
		else:
			var upg_cost := w.get_upgrade_cost(lvl)
			if upg_cost < 0:
				action_btn.text = "MAX ★"
				action_btn.disabled = true
				_style_kit_pill_button(action_btn, 17)
			else:
				action_btn.text = "%d" % upg_cost
				action_btn.icon = _tex_coin
				action_btn.expand_icon = true
				action_btn.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				action_btn.disabled = (GameManager.coins < upg_cost)
				_style_kit_pill_button(action_btn, 17)
			action_btn.pressed.connect(func():
				if GameManager.upgrade_weapon(w_obj):
					_preview_item_id = wid_ref
					_trigger_kiri_showcase(wid_ref)
					_trigger_npc_talk("Sắc bén tuyệt đối! %s đã lên Lv.%d!" % [w_obj.weapon_name, GameManager.get_weapon_level(wid_ref)])
					_refresh_all()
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
	sh_name.text = "Khiên Giấy"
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
		_trigger_npc_talk("Khiên & Giáp Lv.%d cho Kiri %d HP và %d lớp giáp!" % [GameManager.shield_level, GameManager.get_max_player_hp(), GameManager.get_max_shield_charges()])
		_refresh_all()
	)
	sh_vbox.add_child(sh_btn)

	var sc := GameManager.get_shield_upgrade_cost()
	var sh_upg := Button.new()
	sh_upg.custom_minimum_size = Vector2(0, 38)
	if sc < 0:
		sh_upg.text = "MAX ★"
		sh_upg.disabled = true
	else:
		sh_upg.text = "%d" % sc
		sh_upg.icon = _tex_coin
		sh_upg.expand_icon = true
		sh_upg.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		sh_upg.disabled = (GameManager.coins < sc)
	_style_kit_pill_button(sh_upg, 17)
	sh_upg.size_flags_vertical = Control.SIZE_SHRINK_END
	sh_upg.pressed.connect(func():
		if GameManager.upgrade_shield():
			_preview_item_id = "shield"
			_trigger_kiri_showcase(_preview_weapon_id, false)
			AudioManager.play_sfx("heal", -1.0, 0.03)
			_trigger_npc_talk("Bộ giáp mới giúp Kiri lên %d HP!" % GameManager.get_max_player_hp())
			_refresh_all()
	)
	sh_vbox.add_child(sh_upg)
	grid_tab0.add_child(sh_card)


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
	pet_ic.texture = load("res://assets/textures/companions/origami_crane/fly_0.png") as Texture2D
	pet_row.add_child(pet_ic)

	var pet_col := VBoxContainer.new()
	pet_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pet_col.add_theme_constant_override("separation", 2)
	pet_row.add_child(pet_col)

	var p_lvl := GameManager.pet_crane_level
	var pet_title := Label.new()
	pet_title.text = "Chim Hạc Giấy · %s" % ("Chưa mở (Màn 11)" if p_lvl <= 0 else "Lv.%d/3" % p_lvl)
	_make_wrap_label(pet_title, 18, INK)
	pet_col.add_child(pet_title)

	var pet_desc := Label.new()
	pet_desc.text = "Lv.1: Mẹo Boss | Lv.2: Mổ 14 ST | Lv.3: Mổ 22 ST (+10% Xu)"
	_make_wrap_label(pet_desc, 15, SUB_INK)
	pet_col.add_child(pet_desc)

	var p_cost := GameManager.get_pet_upgrade_cost()
	var b_pet := Button.new()
	b_pet.custom_minimum_size = Vector2(138, 38)
	if p_cost < 0:
		b_pet.text = "MAX Lv.3"
		b_pet.disabled = true
	elif p_lvl <= 0:
		b_pet.text = "Mở · %d" % p_cost
		b_pet.icon = _tex_coin
		b_pet.expand_icon = true
		b_pet.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b_pet.disabled = (GameManager.coins < p_cost)
	else:
		b_pet.text = "Nâng · %d" % p_cost
		b_pet.icon = _tex_coin
		b_pet.expand_icon = true
		b_pet.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b_pet.disabled = (GameManager.coins < p_cost)
	_style_kit_pill_button(b_pet, 16)
	b_pet.pressed.connect(func():
		if GameManager.upgrade_pet_crane():
			_pet_glow_timer = 1.6
			AudioManager.play_sfx("crane_guide", -1.0, 0.03)
			_trigger_npc_talk("Hạc Giấy đã sẵn sàng bay bên vai Kiri!")
			_refresh_all()
	)
	pet_row.add_child(b_pet)
	scroll_list.add_child(pet_card)

	var hdr := Label.new()
	hdr.text = "Phù Hiệu Giấy Thụ Động (Đang gắn %d/%d)" % [GameManager.equipped_charms.size(), GameManager.MAX_CHARMS]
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
		if ResourceLoader.exists(ic_path):
			ic.texture = load(ic_path) as Texture2D
		row.add_child(ic)

		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 1)
		row.add_child(col)

		var nm := Label.new()
		nm.text = str(c["name"])
		_make_wrap_label(nm, 16, RED_INK if equipped else INK)
		col.add_child(nm)

		var ds := Label.new()
		ds.text = str(c["desc"])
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
					_trigger_npc_talk("Đã gấp xong %s cho Kiri!" % str(c["name"]))
					_refresh_all()
			)
		else:
			cbtn.text = "Đã gắn ✓" if equipped else "Gắn"
			_style_kit_pill_button(cbtn, 16, Color(1.0, 0.86, 0.56, 1.0) if equipped else Color.WHITE, CREAM_TXT)
			cbtn.pressed.connect(func():
				GameManager.toggle_equip_charm(cid)
				AudioManager.play_sfx("ui_click", -5.0)
				_refresh_all()
			)
		vbox.add_child(cbtn)
		charm_grid.add_child(card)


func _build_jade_and_challenges_tab() -> void:
	scroll_list.add_theme_constant_override("separation", 8)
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
	j_img.texture = load("res://assets/textures/rendered/%s.png" % ("jade_complete" if GameManager.jade_shards >= 5 else "jade_shards")) as Texture2D
	j_row.add_child(j_img)

	var j_col := VBoxContainer.new()
	j_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	j_col.add_theme_constant_override("separation", 3)
	j_row.add_child(j_col)

	var j_hdr := Label.new()
	j_hdr.text = "Ngọc Bội Ánh Sáng (%d/5)" % GameManager.jade_shards
	_make_wrap_label(j_hdr, 19, INK)
	j_col.add_child(j_hdr)

	for i in range(5):
		var unlocked := (i + 1 <= GameManager.jade_shards)
		var b_lbl := Label.new()
		b_lbl.text = "%s %s" % ["✓" if unlocked else "○", JADE_CHAPTER_BUFFS[i]]
		_make_wrap_label(b_lbl, 15, INK if unlocked else SUB_INK)
		j_col.add_child(b_lbl)

	scroll_list.add_child(jade_card)

	var ch_hdr := Label.new()
	ch_hdr.text = "Thử Thách Ông Cụ Vá Sách"
	_make_wrap_label(ch_hdr, 19, INK)
	scroll_list.add_child(ch_hdr)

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
		t_lbl.text = "%s (%d/%d)" % [str(entry["title"]), int(prog["current"]), int(prog["target"])]
		_make_wrap_label(t_lbl, 18, RED_INK if (completed and not claimed) else INK)
		col.add_child(t_lbl)

		var d_lbl := Label.new()
		d_lbl.text = str(entry["desc"])
		_make_wrap_label(d_lbl, 15, SUB_INK)
		col.add_child(d_lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(130, 42)
		if claimed:
			btn.text = "Đã nhận ✓"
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
					_trigger_npc_talk("Phần thưởng +%d Xu cho sự nỗ lực của Kiri!" % got)
					_refresh_all()
			)
		else:
			btn.text = "+%d Xu" % reward
			btn.disabled = true
			_style_kit_pill_button(btn, 16)
		row.add_child(btn)
		scroll_list.add_child(card)


func _open_map_modal() -> void:
	AudioManager.play_sfx("ui_click", -5.0)
	if _map_view:
		_map_view.show_static_progress(GameManager.unlocked_level, GameManager.highest_completed_level)
	if modal_title:
		modal_title.text = "Bản Đồ Hành Trình 5 Chương · Màn %d/50" % GameManager.unlocked_level
	world_map_modal.visible = true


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
			bookbinder_sprite.texture = n_frames[int(floor(_anim_time * fps)) % n_frames.size()]

	if _kiri_attack_timer > 0.0 and not _kiri_attack_frames.is_empty() and kiri_sprite:
		_kiri_attack_timer = maxf(0.0, _kiri_attack_timer - delta)
		var progress := 1.0 - (_kiri_attack_timer / maxf(0.01, _kiri_attack_dur))
		var idx := clampi(int(floor(progress * float(_kiri_attack_frames.size()))), 0, _kiri_attack_frames.size() - 1)
		kiri_sprite.texture = _kiri_attack_frames[idx]
	elif kiri_sprite and not _kiri_idle_frames.is_empty():
		kiri_sprite.texture = _kiri_idle_frames[int(floor(_anim_time * 4.2)) % _kiri_idle_frames.size()]

	if pet_crane_sprite and pet_crane_sprite.visible:
		if _pet_glow_timer > 0.0:
			_pet_glow_timer = maxf(0.0, _pet_glow_timer - delta)
		var p_frames := _pet_glow_frames if (_pet_glow_timer > 0.0 and not _pet_glow_frames.is_empty()) else _pet_fly_frames
		if not p_frames.is_empty():
			pet_crane_sprite.texture = p_frames[int(floor(_anim_time * 9.5)) % p_frames.size()]
		var hover := sin(_anim_time * 4.2) * 8.0
		pet_crane_sprite.offset_top = hover
		pet_crane_sprite.offset_bottom = hover


func _apply_safe_area() -> void:
	PaperTopHudStyle.apply_safe_area(safe_margin, 20, 14, 20, 14, 0.06)
