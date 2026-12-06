extends Control

const JADE_CHAPTER_BUFFS: Array[String] = [
	"Ch.1 · Ngọc Gốc Rễ: +10% tốc độ chạy & giảm lún bùn",
	"Ch.2 · Ngọc Dây Nối: Tự hút Xu tầm gần (3.2m) khi di chuyển",
	"Ch.3 · Ngọc Nền Móng: Giảm 25% thời gian hồi Khiên",
	"Ch.4 · Ngọc Nhịp Cầu: Nhảy Kép cao thêm +12%",
	"Ch.5 · Ngọc Ánh Sáng: Mở khóa Đấu Trường 5 Boss"
]

@onready var safe_margin: MarginContainer = $SafeMargin
@onready var top_hud_panel: PanelContainer = $SafeMargin/MainVBox/TopHudPanel
@onready var btn_home: Button = $SafeMargin/MainVBox/TopHudPanel/TopBar/BtnHome
@onready var progress_badge: PanelContainer = $SafeMargin/MainVBox/TopHudPanel/TopBar/ProgressBadge
@onready var stage_icon: TextureRect = $SafeMargin/MainVBox/TopHudPanel/TopBar/ProgressBadge/HBox/StageIcon
@onready var progress_lbl: Label = $SafeMargin/MainVBox/TopHudPanel/TopBar/ProgressBadge/HBox/ProgressLabel
@onready var top_stats_box: HBoxContainer = $SafeMargin/MainVBox/TopHudPanel/TopBar/Stats
@onready var btn_map: Button = $SafeMargin/MainVBox/TopHudPanel/TopBar/BtnMap

@onready var stage_card: PanelContainer = $SafeMargin/MainVBox/BodyHBox/LeftStageCol/StageCard
@onready var stage_area: Control = $SafeMargin/MainVBox/BodyHBox/LeftStageCol/StageCard/StageArea
@onready var armor_badge: PanelContainer = $SafeMargin/MainVBox/BodyHBox/LeftStageCol/StageCard/StageArea/ArmorBadge
@onready var outfit_icon: TextureRect = $SafeMargin/MainVBox/BodyHBox/LeftStageCol/StageCard/StageArea/ArmorBadge/HBox/OutfitIcon
@onready var armor_lbl: Label = $SafeMargin/MainVBox/BodyHBox/LeftStageCol/StageCard/StageArea/ArmorBadge/HBox/ArmorLbl
@onready var bookbinder_bubble: PanelContainer = $SafeMargin/MainVBox/BodyHBox/LeftStageCol/StageCard/StageArea/BookbinderBubble
@onready var bubble_lbl: Label = $SafeMargin/MainVBox/BodyHBox/LeftStageCol/StageCard/StageArea/BookbinderBubble/BubbleLbl
@onready var npc_shadow: Panel = $SafeMargin/MainVBox/BodyHBox/LeftStageCol/StageCard/StageArea/NpcShadow
@onready var bookbinder_sprite: TextureRect = $SafeMargin/MainVBox/BodyHBox/LeftStageCol/StageCard/StageArea/BookbinderSprite
@onready var kiri_shadow: Panel = $SafeMargin/MainVBox/BodyHBox/LeftStageCol/StageCard/StageArea/KiriShadow
@onready var kiri_sprite: TextureRect = $SafeMargin/MainVBox/BodyHBox/LeftStageCol/StageCard/StageArea/KiriSprite
@onready var pet_crane_sprite: TextureRect = $SafeMargin/MainVBox/BodyHBox/LeftStageCol/StageCard/StageArea/PetCraneSprite

@onready var slot1_pill: PanelContainer = $SafeMargin/MainVBox/BodyHBox/LeftStageCol/LoadoutRow/Slot1Pill
@onready var slot1_icon: TextureRect = $SafeMargin/MainVBox/BodyHBox/LeftStageCol/LoadoutRow/Slot1Pill/HBox/Icon
@onready var slot1_lbl: Label = $SafeMargin/MainVBox/BodyHBox/LeftStageCol/LoadoutRow/Slot1Pill/HBox/Lbl
@onready var slot2_pill: PanelContainer = $SafeMargin/MainVBox/BodyHBox/LeftStageCol/LoadoutRow/Slot2Pill
@onready var slot2_icon: TextureRect = $SafeMargin/MainVBox/BodyHBox/LeftStageCol/LoadoutRow/Slot2Pill/HBox/Icon
@onready var slot2_lbl: Label = $SafeMargin/MainVBox/BodyHBox/LeftStageCol/LoadoutRow/Slot2Pill/HBox/Lbl

@onready var tab_weapons_btn: Button = $SafeMargin/MainVBox/BodyHBox/RightPrepCol/TabRow/TabWeapons
@onready var tab_charms_btn: Button = $SafeMargin/MainVBox/BodyHBox/RightPrepCol/TabRow/TabCharms
@onready var tab_jade_btn: Button = $SafeMargin/MainVBox/BodyHBox/RightPrepCol/TabRow/TabJade
@onready var tab_panel: PanelContainer = $SafeMargin/MainVBox/BodyHBox/RightPrepCol/TabPanel
@onready var tab_content: VBoxContainer = $SafeMargin/MainVBox/BodyHBox/RightPrepCol/TabPanel/TabScroll/TabContent
@onready var btn_boss_rush: Button = $SafeMargin/MainVBox/BodyHBox/RightPrepCol/LaunchRow/BtnBossRush
@onready var btn_launch: Button = $SafeMargin/MainVBox/BodyHBox/RightPrepCol/LaunchRow/BtnLaunch

@onready var world_map_modal: ColorRect = $WorldMapModal
@onready var modal_frame: PanelContainer = $WorldMapModal/ModalFrame
@onready var modal_title: Label = $WorldMapModal/ModalFrame/ModalVBox/ModalTop/ModalTitle
@onready var btn_close_map: Button = $WorldMapModal/ModalFrame/ModalVBox/ModalTop/BtnCloseMap
@onready var map_host: PanelContainer = $WorldMapModal/ModalFrame/ModalVBox/MapHost

var _catalog: Array[WeaponData] = []
var _current_tab: int = 0
var _preview_weapon_id: String = "sword"
var _coin_lbl: Label = null
var _jade_lbl: Label = null
var _crane_lbl: Label = null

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
var _pet_base_top: float = 102.0
var _sparkles: CPUParticles2D = null
var _lunge_tween: Tween = null
var _map_view: WorldMapView = null


func _ready() -> void:
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)

	_catalog = GameManager.load_all_weapons()
	if not GameManager.equipped_weapons.is_empty():
		_preview_weapon_id = GameManager.equipped_weapons[0]

	_apply_papercraft_theme()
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


func _apply_papercraft_theme() -> void:
	PaperTopHudStyle.style_top_bar_panel(top_hud_panel, 0.0, 0.0)
	PaperTopHudStyle.style_button(btn_home, "cream", 15)
	PaperTopHudStyle.style_dark_pill(progress_badge, 14.0, 6.0)
	if stage_icon:
		stage_icon.texture = PaperTopHudStyle.load_tex("icon_stage.png")
	PaperTopHudStyle.style_label(progress_lbl, 14, PaperTopHudStyle.CREAM_TEXT)

	if top_stats_box:
		var specs := [
			{"id": "coins", "icon": "icon_coin.png", "color": PaperTopHudStyle.GOLD_TEXT},
			{"id": "jade", "icon": "icon_jade.png", "color": PaperTopHudStyle.JADE_TEXT},
			{"id": "cranes", "icon": "icon_crane.png", "color": PaperTopHudStyle.GOLD_TEXT}
		]
		for spec in specs:
			var built := PaperTopHudStyle.build_stat_pill(spec["icon"], Color.WHITE, spec["color"], null, 16)
			top_stats_box.add_child(built["panel"] as PanelContainer)
			var lbl := built["label"] as Label
			match spec["id"]:
				"coins": _coin_lbl = lbl
				"jade": _jade_lbl = lbl
				"cranes": _crane_lbl = lbl

	if btn_map:
		btn_map.icon = PaperTopHudStyle.load_tex("icon_map.png")
		btn_map.expand_icon = true
		PaperTopHudStyle.style_button(btn_map, "cream", 14)

	var frame_sb := PaperTopHudStyle.make_9slice("tophud_bar_9slice.png", 24.0, 24.0, 20.0, 22.0, 10.0, 10.0, 10.0, 10.0)
	if stage_card:
		stage_card.add_theme_stylebox_override("panel", frame_sb)
	if tab_panel:
		tab_panel.add_theme_stylebox_override("panel", PaperTopHudStyle.make_9slice("tophud_bar_9slice.png", 24.0, 24.0, 20.0, 22.0, 14.0, 14.0, 12.0, 12.0))
	if modal_frame:
		modal_frame.add_theme_stylebox_override("panel", PaperTopHudStyle.make_9slice("tophud_bar_9slice.png", 24.0, 24.0, 20.0, 22.0, 16.0, 16.0, 14.0, 14.0))

	PaperTopHudStyle.style_dark_pill(armor_badge, 10.0, 4.0)
	PaperTopHudStyle.style_label(armor_lbl, 13, PaperTopHudStyle.CREAM_TEXT, PaperTopHudStyle.INK, 2)
	PaperTopHudStyle.style_cream_badge(bookbinder_bubble, 12.0, 8.0)
	PaperTopHudStyle.style_label(bubble_lbl, 13, PaperTopHudStyle.INK, Color(1, 1, 1, 0), 0)

	PaperTopHudStyle.style_dark_pill(slot1_pill, 10.0, 6.0)
	PaperTopHudStyle.style_dark_pill(slot2_pill, 10.0, 6.0)
	PaperTopHudStyle.style_label(slot1_lbl, 13, PaperTopHudStyle.GOLD_TEXT, PaperTopHudStyle.INK, 2)
	PaperTopHudStyle.style_label(slot2_lbl, 13, PaperTopHudStyle.SKY_TEXT, PaperTopHudStyle.INK, 2)

	if npc_shadow:
		npc_shadow.visible = false
	if kiri_shadow:
		kiri_shadow.visible = false

	PaperTopHudStyle.style_button(btn_launch, "red", 20)
	if btn_boss_rush:
		var rush_icon_path := "res://assets/textures/items_charms/endgame/icon_boss_rush.png"
		if ResourceLoader.exists(rush_icon_path):
			btn_boss_rush.icon = load(rush_icon_path) as Texture2D
			btn_boss_rush.expand_icon = true
		PaperTopHudStyle.style_button(btn_boss_rush, "cream", 15)

	PaperTopHudStyle.style_label(modal_title, 20, PaperTopHudStyle.GOLD_TEXT, PaperTopHudStyle.INK, 4)
	PaperTopHudStyle.style_button(btn_close_map, "red", 14)

	_map_view = WorldMapView.new()
	_map_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_host.add_child(_map_view)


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
	stage_area.add_child(_sparkles)
	if pet_crane_sprite:
		_pet_base_top = pet_crane_sprite.offset_top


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
	_npc_talk_timer = 2.0
	if bookbinder_bubble and bubble_lbl:
		bubble_lbl.text = msg
		bookbinder_bubble.visible = true


func _pick_bookbinder_tip() -> String:
	var nxt := GameManager.unlocked_level
	if nxt % 10 == 0:
		return "Phía trước là Boss Khủng Màn %d! Nhớ nâng Khiên và gắn 2 Phù Hiệu mạnh nhất!" % nxt
	if GameManager.is_chase_level(nxt):
		return "Màn %d là Màn Rượt Đuổi! Hãy cân nhắc Phù Hiệu Bước Chân Gió nhé!" % nxt
	return "Cháu thử chọn hoặc nâng cấp vũ khí đi — Kiri sẽ múa thử ngay trên sân khấu!"


func select_tab(idx: int) -> void:
	_current_tab = clampi(idx, 0, 2)
	_refresh_tab_buttons()
	_rebuild_tab_content()


func _refresh_all() -> void:
	var lvl := clampi(GameManager.unlocked_level, 1, GameManager.MAX_LEVELS)
	var ch := GameManager.get_chapter_for_level(lvl)
	if progress_lbl:
		progress_lbl.text = "Màn %d/50 · Chương %d" % [lvl, ch]
	if _coin_lbl:
		_coin_lbl.text = "%d" % GameManager.coins
	if _jade_lbl:
		_jade_lbl.text = "%d/5" % GameManager.jade_shards
	if _crane_lbl:
		_crane_lbl.text = "%d/150" % GameManager.get_total_cranes_collected()

	if outfit_icon:
		outfit_icon.texture = WeaponData.load_equipment_texture("kiri_outfit", GameManager.shield_level)
	if armor_lbl:
		armor_lbl.text = "Giáp Lv.%d · HP %d" % [GameManager.shield_level, GameManager.get_max_player_hp()]

	if pet_crane_sprite:
		pet_crane_sprite.visible = (GameManager.pet_crane_level >= 1)

	_refresh_loadout_pills()
	_refresh_launch_bar()
	_refresh_tab_buttons()
	_rebuild_tab_content()


func _refresh_loadout_pills() -> void:
	var slots := [
		{"icon": slot1_icon, "lbl": slot1_lbl, "prefix": "Ô 1"},
		{"icon": slot2_icon, "lbl": slot2_lbl, "prefix": "Ô 2"}
	]
	for i in range(2):
		var s_icon := slots[i]["icon"] as TextureRect
		var s_lbl := slots[i]["lbl"] as Label
		var prefix := str(slots[i]["prefix"])
		if i < GameManager.equipped_weapons.size():
			var wid := GameManager.equipped_weapons[i]
			var w := _find_weapon(wid)
			var wlvl := GameManager.get_weapon_level(wid)
			if s_icon:
				s_icon.texture = w.get_equipment_texture(wlvl) if w else null
				s_icon.visible = (s_icon.texture != null)
			if s_lbl:
				var wname := w.weapon_name if w else wid
				s_lbl.text = "%s: %s Lv.%d" % [prefix, wname, wlvl]
		else:
			if s_icon:
				s_icon.texture = null
				s_icon.visible = false
			if s_lbl:
				s_lbl.text = "%s: Trống" % prefix


func _refresh_launch_bar() -> void:
	var nxt := clampi(GameManager.unlocked_level, 1, GameManager.MAX_LEVELS)
	if btn_launch:
		var tag := ""
		if nxt % 10 == 0:
			tag = " · BOSS KHỦNG"
		elif GameManager.is_chase_level(nxt):
			tag = " · RƯỢT ĐUỔI"
		btn_launch.text = "VÀO MÀN %d%s →" % [nxt, tag]
	if btn_boss_rush:
		var beaten := GameManager.has_beaten_game()
		btn_boss_rush.visible = beaten
		if beaten:
			if GameManager.best_boss_rush_time > 0.0:
				btn_boss_rush.text = "5 Boss (%.0fs)" % GameManager.best_boss_rush_time
			else:
				btn_boss_rush.text = "Đấu Trường 5 Boss"


func _refresh_tab_buttons() -> void:
	var claimable := GameManager.get_claimable_challenge_count()
	tab_weapons_btn.text = "Vũ Khí & Khiên"
	tab_charms_btn.text = "Phù Hiệu & Pet"
	tab_jade_btn.text = "Ngọc & Thử Thách (%d)" % claimable if claimable > 0 else "Ngọc & Thử Thách"

	var btns := [tab_weapons_btn, tab_charms_btn, tab_jade_btn]
	for i in range(btns.size()):
		PaperTopHudStyle.style_button(btns[i], "red" if i == _current_tab else "cream", 14)


func _rebuild_tab_content() -> void:
	if tab_content == null:
		return
	for child in tab_content.get_children():
		child.queue_free()

	match _current_tab:
		0:
			_build_weapons_and_shield_tab()
		1:
			_build_charms_and_pet_tab()
		2:
			_build_jade_and_challenges_tab()


func _make_card_panel(highlighted: bool = false) -> PanelContainer:
	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.24, 0.14, 0.10, 0.94) if highlighted else Color(0.18, 0.10, 0.07, 0.90)
	sb.border_color = Color(0.98, 0.78, 0.34, 1.0) if highlighted else Color(0.72, 0.56, 0.40, 0.75)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	card.add_theme_stylebox_override("panel", sb)
	return card


func _build_weapons_and_shield_tab() -> void:
	for w in _catalog:
		var wid := w.weapon_id
		var lvl := GameManager.get_weapon_level(wid)
		var unlocked := GameManager.is_weapon_unlocked(wid)
		var equipped := GameManager.is_weapon_equipped(wid)
		var card := _make_card_panel(wid == _preview_weapon_id or equipped)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var ic_btn := Button.new()
		ic_btn.custom_minimum_size = Vector2(54, 54)
		ic_btn.icon = w.get_equipment_texture(lvl)
		ic_btn.expand_icon = true
		PaperTopHudStyle.style_button(ic_btn, "cream", 12)
		var wid_preview := wid
		ic_btn.pressed.connect(func():
			_trigger_kiri_showcase(wid_preview)
			_rebuild_tab_content()
		)
		row.add_child(ic_btn)

		var info_col := VBoxContainer.new()
		info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_col.add_theme_constant_override("separation", 2)
		row.add_child(info_col)

		var title_lbl := Label.new()
		title_lbl.text = "%s · Lv.%d/5" % [w.weapon_name, lvl] if unlocked else "%s (Chưa mở)" % w.weapon_name
		PaperTopHudStyle.style_label(title_lbl, 15, PaperTopHudStyle.GOLD_TEXT if unlocked else Color(0.84, 0.76, 0.68, 0.88), PaperTopHudStyle.INK, 2)
		info_col.add_child(title_lbl)

		var dmg := w.get_damage(lvl)
		var next_dmg_str := " (+%d)" % (w.get_damage(lvl + 1) - dmg) if (unlocked and lvl < 5) else ""
		var ammo_str := " · Đạn %d" % w.get_max_ammo(lvl) if w.max_ammo > 0 else ""
		var stats_lbl := Label.new()
		stats_lbl.text = "ST %d%s · Tầm %.1fm%s" % [dmg, next_dmg_str, w.max_range, ammo_str]
		PaperTopHudStyle.style_label(stats_lbl, 12, PaperTopHudStyle.CREAM_TEXT, PaperTopHudStyle.INK, 2)
		info_col.add_child(stats_lbl)

		if not unlocked:
			var cost := GameManager.get_weapon_unlock_cost(wid)
			var btn_buy := Button.new()
			btn_buy.custom_minimum_size = Vector2(140, 42)
			btn_buy.text = "Mua (%d Xu)" % cost
			btn_buy.disabled = (GameManager.coins < cost)
			PaperTopHudStyle.style_button(btn_buy, "red", 13)
			var w_ref := w
			btn_buy.pressed.connect(func():
				if GameManager.buy_weapon(w_ref, cost):
					_trigger_kiri_showcase(w_ref.weapon_id)
					_trigger_npc_talk("Tuyệt vời! Cháu vừa rèn xong %s!" % w_ref.weapon_name)
					_refresh_all()
			)
			row.add_child(btn_buy)
		else:
			for slot_i in range(2):
				var in_slot := (slot_i < GameManager.equipped_weapons.size() and GameManager.equipped_weapons[slot_i] == wid)
				var b_slot := Button.new()
				b_slot.custom_minimum_size = Vector2(52, 42)
				b_slot.text = "Ô %d✓" % (slot_i + 1) if in_slot else "Ô %d" % (slot_i + 1)
				PaperTopHudStyle.style_button(b_slot, "red" if in_slot else "cream", 12)
				var s_idx := slot_i
				var wid_s := wid
				b_slot.pressed.connect(func():
					GameManager.equip_weapon_to_slot(wid_s, s_idx)
					_trigger_kiri_showcase(wid_s)
					_refresh_all()
				)
				row.add_child(b_slot)

			var upg_cost := w.get_upgrade_cost(lvl)
			var b_upg := Button.new()
			b_upg.custom_minimum_size = Vector2(118, 42)
			b_upg.text = "MAX Lv.5" if upg_cost < 0 else "Nâng (%d)" % upg_cost
			b_upg.disabled = (upg_cost < 0 or GameManager.coins < upg_cost)
			PaperTopHudStyle.style_button(b_upg, "cream", 12)
			var w_ref2 := w
			b_upg.pressed.connect(func():
				if GameManager.upgrade_weapon(w_ref2):
					_trigger_kiri_showcase(w_ref2.weapon_id)
					_trigger_npc_talk("Sắc bén hơn hẳn! %s đã lên Lv.%d!" % [w_ref2.weapon_name, GameManager.get_weapon_level(w_ref2.weapon_id)])
					_refresh_all()
			)
			row.add_child(b_upg)

		tab_content.add_child(card)

	# Thẻ Khiên & Giáp Giấy
	var sh_card := _make_card_panel(false)
	var sh_row := HBoxContainer.new()
	sh_row.add_theme_constant_override("separation", 10)
	sh_card.add_child(sh_row)

	var sh_ic := TextureRect.new()
	sh_ic.custom_minimum_size = Vector2(54, 54)
	sh_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sh_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sh_ic.texture = WeaponData.load_equipment_texture("shield", GameManager.shield_level)
	sh_row.add_child(sh_ic)

	var sh_col := VBoxContainer.new()
	sh_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sh_col.add_theme_constant_override("separation", 2)
	sh_row.add_child(sh_col)

	var sh_title := Label.new()
	sh_title.text = "Khiên & Giáp Giấy · Lv.%d/5" % GameManager.shield_level
	PaperTopHudStyle.style_label(sh_title, 15, PaperTopHudStyle.SKY_TEXT, PaperTopHudStyle.INK, 2)
	sh_col.add_child(sh_title)

	var sh_desc := Label.new()
	sh_desc.text = "Máu tối đa: %d HP · Khiên: %d lớp (Lv.5 tự hồi giáp)" % [GameManager.get_max_player_hp(), GameManager.get_max_shield_charges()]
	PaperTopHudStyle.style_label(sh_desc, 12, PaperTopHudStyle.CREAM_TEXT, PaperTopHudStyle.INK, 2)
	sh_col.add_child(sh_desc)

	var sc := GameManager.get_shield_upgrade_cost()
	var b_sh := Button.new()
	b_sh.custom_minimum_size = Vector2(148, 42)
	b_sh.text = "MAX Lv.5" if sc < 0 else "Nâng Lv.%d (%d Xu)" % [GameManager.shield_level + 1, sc]
	b_sh.disabled = (sc < 0 or GameManager.coins < sc)
	PaperTopHudStyle.style_button(b_sh, "red" if not b_sh.disabled else "cream", 12)
	b_sh.pressed.connect(func():
		if GameManager.upgrade_shield():
			_trigger_kiri_showcase(_preview_weapon_id, false)
			AudioManager.play_sfx("heal", -1.0, 0.03)
			_trigger_npc_talk("Bộ giáp bìa cứng mới giúp Kiri lên %d HP!" % GameManager.get_max_player_hp())
			_refresh_all()
	)
	sh_row.add_child(b_sh)
	tab_content.add_child(sh_card)


func _build_charms_and_pet_tab() -> void:
	# Thẻ Chim Hạc Giấy Pet
	var pet_card := _make_card_panel(GameManager.pet_crane_level >= 1)
	var pet_row := HBoxContainer.new()
	pet_row.add_theme_constant_override("separation", 10)
	pet_card.add_child(pet_row)

	var pet_ic := TextureRect.new()
	pet_ic.custom_minimum_size = Vector2(52, 52)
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
	pet_title.text = "Chim Hạc Giấy · %s" % ("Chưa mở (Tự mở ở Màn 11)" if p_lvl <= 0 else "Lv.%d/3" % p_lvl)
	PaperTopHudStyle.style_label(pet_title, 15, PaperTopHudStyle.GOLD_TEXT, PaperTopHudStyle.INK, 2)
	pet_col.add_child(pet_title)

	var pet_desc := Label.new()
	pet_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pet_desc.text = "Lv.1: Dẫn chuyện & Mẹo Boss | Lv.2: Tự mổ 14 ST | Lv.3: Mổ 22 ST & +10% Xu qua màn"
	PaperTopHudStyle.style_label(pet_desc, 12, PaperTopHudStyle.CREAM_TEXT, PaperTopHudStyle.INK, 2)
	pet_col.add_child(pet_desc)

	var p_cost := GameManager.get_pet_upgrade_cost()
	var b_pet := Button.new()
	b_pet.custom_minimum_size = Vector2(148, 42)
	if p_cost < 0:
		b_pet.text = "MAX Lv.3"
		b_pet.disabled = true
	elif p_lvl <= 0:
		b_pet.text = "Mở sớm (%d Xu)" % p_cost
		b_pet.disabled = (GameManager.coins < p_cost)
	else:
		b_pet.text = "Nâng Lv.%d (%d Xu)" % [p_lvl + 1, p_cost]
		b_pet.disabled = (GameManager.coins < p_cost)
	PaperTopHudStyle.style_button(b_pet, "red" if not b_pet.disabled else "cream", 12)
	b_pet.pressed.connect(func():
		if GameManager.upgrade_pet_crane():
			_pet_glow_timer = 1.6
			AudioManager.play_sfx("crane_guide", -1.0, 0.03)
			_trigger_npc_talk("Chú Hạc Giấy sẽ bay ngay bên vai hỗ trợ Kiri!")
			_refresh_all()
	)
	pet_row.add_child(b_pet)
	tab_content.add_child(pet_card)

	var hdr := Label.new()
	hdr.text = "Phù Hiệu Giấy Thụ Động (Đang gắn %d/%d ô)" % [GameManager.equipped_charms.size(), GameManager.MAX_CHARMS]
	PaperTopHudStyle.style_label(hdr, 14, PaperTopHudStyle.GOLD_TEXT, PaperTopHudStyle.INK, 2)
	tab_content.add_child(hdr)

	for c in GameManager.CHARM_CATALOG:
		var cid := str(c["id"])
		var unlocked := GameManager.is_charm_unlocked(cid)
		var equipped := GameManager.is_charm_equipped(cid)
		var card := _make_card_panel(equipped)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var ic := TextureRect.new()
		ic.custom_minimum_size = Vector2(46, 46)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var ic_path := str(c.get("icon", ""))
		if ResourceLoader.exists(ic_path):
			ic.texture = load(ic_path) as Texture2D
		row.add_child(ic)

		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 2)
		row.add_child(col)

		var nm := Label.new()
		nm.text = str(c["name"])
		PaperTopHudStyle.style_label(nm, 14, PaperTopHudStyle.GOLD_TEXT if equipped else PaperTopHudStyle.CREAM_TEXT, PaperTopHudStyle.INK, 2)
		col.add_child(nm)

		var ds := Label.new()
		ds.text = str(c["desc"])
		ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		PaperTopHudStyle.style_label(ds, 12, PaperTopHudStyle.CREAM_TEXT, PaperTopHudStyle.INK, 2)
		col.add_child(ds)

		var cbtn := Button.new()
		cbtn.custom_minimum_size = Vector2(128, 40)
		if not unlocked:
			var cost := int(c["cost"])
			cbtn.text = "Mua (%d Xu)" % cost
			cbtn.disabled = (GameManager.coins < cost)
			PaperTopHudStyle.style_button(cbtn, "red" if not cbtn.disabled else "cream", 12)
			cbtn.pressed.connect(func():
				if GameManager.buy_charm(cid):
					AudioManager.play_sfx("powerup", -2.0, 0.03)
					_trigger_npc_talk("Đã gấp xong %s cho Kiri!" % str(c["name"]))
					_refresh_all()
			)
		else:
			cbtn.text = "Đang gắn ✓" if equipped else "Gắn Phù Hiệu"
			PaperTopHudStyle.style_button(cbtn, "red" if equipped else "cream", 12)
			cbtn.pressed.connect(func():
				GameManager.toggle_equip_charm(cid)
				AudioManager.play_sfx("ui_click", -5.0)
				_refresh_all()
			)
		row.add_child(cbtn)
		tab_content.add_child(card)


func _build_jade_and_challenges_tab() -> void:
	# 5 Mảnh Ngọc Bội Showcase
	var jade_card := _make_card_panel(GameManager.jade_shards >= 5)
	var j_row := HBoxContainer.new()
	j_row.add_theme_constant_override("separation", 12)
	jade_card.add_child(j_row)

	var j_img := TextureRect.new()
	j_img.custom_minimum_size = Vector2(88, 88)
	j_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	j_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	j_img.texture = load("res://assets/textures/rendered/%s.png" % ("jade_complete" if GameManager.jade_shards >= 5 else "jade_shards")) as Texture2D
	j_row.add_child(j_img)

	var j_col := VBoxContainer.new()
	j_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	j_col.add_theme_constant_override("separation", 3)
	j_row.add_child(j_col)

	var j_hdr := Label.new()
	j_hdr.text = "Mảnh Ngọc Bội Ánh Sáng (%d/5)" % GameManager.jade_shards
	PaperTopHudStyle.style_label(j_hdr, 15, PaperTopHudStyle.JADE_TEXT, PaperTopHudStyle.INK, 2)
	j_col.add_child(j_hdr)

	for i in range(5):
		var unlocked := (i + 1 <= GameManager.jade_shards)
		var b_lbl := Label.new()
		b_lbl.text = ("%s %s" % ["✓" if unlocked else "○", JADE_CHAPTER_BUFFS[i]])
		PaperTopHudStyle.style_label(b_lbl, 12, PaperTopHudStyle.CREAM_TEXT if unlocked else Color(0.68, 0.62, 0.56, 0.8), PaperTopHudStyle.INK, 2)
		j_col.add_child(b_lbl)

	tab_content.add_child(jade_card)

	var ch_hdr := Label.new()
	ch_hdr.text = "Thử Thách Ông Cụ Vá Sách"
	PaperTopHudStyle.style_label(ch_hdr, 15, PaperTopHudStyle.GOLD_TEXT, PaperTopHudStyle.INK, 2)
	tab_content.add_child(ch_hdr)

	for entry in GameManager.CHALLENGE_CATALOG:
		var cid := str(entry["id"])
		var reward := int(entry["reward"])
		var prog := GameManager.get_challenge_progress(cid)
		var completed := bool(prog["completed"])
		var claimed := bool(prog["claimed"])

		var card := _make_card_panel(completed and not claimed)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 2)
		row.add_child(col)

		var t_lbl := Label.new()
		t_lbl.text = "%s (%d/%d)" % [str(entry["title"]), int(prog["current"]), int(prog["target"])]
		PaperTopHudStyle.style_label(t_lbl, 14, PaperTopHudStyle.GOLD_TEXT if completed else PaperTopHudStyle.CREAM_TEXT, PaperTopHudStyle.INK, 2)
		col.add_child(t_lbl)

		var d_lbl := Label.new()
		d_lbl.text = str(entry["desc"])
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		PaperTopHudStyle.style_label(d_lbl, 12, PaperTopHudStyle.CREAM_TEXT, PaperTopHudStyle.INK, 2)
		col.add_child(d_lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(128, 40)
		if claimed:
			btn.text = "Đã nhận ✓"
			btn.disabled = true
			PaperTopHudStyle.style_button(btn, "cream", 12)
		elif completed:
			btn.text = "Nhận +%d Xu" % reward
			PaperTopHudStyle.style_button(btn, "red", 12)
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
			PaperTopHudStyle.style_button(btn, "cream", 12)
		row.add_child(btn)
		tab_content.add_child(card)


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
		pet_crane_sprite.offset_top = _pet_base_top + hover
		pet_crane_sprite.offset_bottom = _pet_base_top + 86.0 + hover


func _apply_safe_area() -> void:
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	var win: Vector2i = DisplayServer.window_get_size()
	if win.x <= 0 or win.y <= 0:
		return
	safe_margin.add_theme_constant_override("margin_left", maxi(24, safe.position.x))
	safe_margin.add_theme_constant_override("margin_top", maxi(18, safe.position.y))
	safe_margin.add_theme_constant_override("margin_right", maxi(24, win.x - safe.end.x))
	safe_margin.add_theme_constant_override("margin_bottom", maxi(18, win.y - safe.end.y))
