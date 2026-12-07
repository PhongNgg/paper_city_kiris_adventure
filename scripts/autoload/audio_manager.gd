extends Node

signal audio_settings_changed(muted: bool, volume: float)

## Hệ thống âm thanh hoàn chỉnh cho Paper City: Kiri's Adventure
## - Nhạc nền (BGM) phong cách retro-indie synth/chiptune mới, âm lượng nền nhỏ hơn rõ rệt so với SFX
## - Hiệu ứng âm thanh (SFX) WAV sinh bởi Woosh-DFlow (assets/audio/sfx/*.wav), nạp sẵn vào pool phát đa âm

const BGM_STAGE_PATH: String = "res://assets/audio/bgm_stage_loop.wav"
const BGM_BOSS_PATH: String = "res://assets/audio/bgm_boss_loop.wav"
const SFX_DIR: String = "res://assets/audio/sfx/"

# BGM chủ động hạ nhỏ hơn SFX để tiếng chém, bắn, nổ và tiếng Boss luôn nổi bật rõ ràng
const TARGET_VOLUME_DB: float = -16.5
const SFX_MASTER_BOOST_DB: float = 1.5
const SILENT_DB: float = -50.0
const CROSSFADE_SEC: float = 0.45
const SFX_POOL_SIZE: int = 12

const SFX_NAMES: Array[String] = [
	"sword", "staff", "shuriken", "bow", "bomb_throw", "bomb_explode", "charge_ready",
	"jump", "double_jump", "dash", "land", "spring", "crumble", "cracked_break",
	"hit", "stomp", "shield_block", "hurt", "enemy_die",
	"coin", "crane", "crane_guide", "heal", "powerup", "ui_click", "victory",
	"boss_roar", "boss_growl", "boss_attack", "boss_slam", "boss_jump",
	"boss_telegraph", "boss_shoot", "boss_defeat",
]
const SFX_ALIASES: Dictionary = {
	"bomb": "bomb_explode",
	"boss_enrage": "boss_roar",
}

# Điều chỉnh cao độ nhẹ cho 5 Chương (Công viên sáng -> Phố cổ -> Cống ngầm trầm -> Cầu vượt nhanh -> Tháp kịch tính)
const CHAPTER_BGM_PITCH: Array[float] = [1.01, 0.98, 0.92, 1.05, 1.00]

var _stage_player: AudioStreamPlayer
var _boss_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_cursor: int = 0
var _sfx_bank: Dictionary = {}
var _sfx_last_ms: Dictionary = {}
var _current_track: String = "" # "stage" hoặc "boss"
var _fade_tween: Tween = null
var _chapter_idx: int = 0
var _boss_phase: int = 1
var is_muted: bool = false
var master_volume: float = 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_apply_bus_audio()

	_stage_player = _create_bgm_player("BgmStagePlayer", BGM_STAGE_PATH)
	_boss_player = _create_bgm_player("BgmBossPlayer", BGM_BOSS_PATH)

	for i in range(SFX_POOL_SIZE):
		var sp := AudioStreamPlayer.new()
		sp.name = "SfxVoice%d" % i
		sp.bus = "Master"
		add_child(sp)
		_sfx_pool.append(sp)

	_load_sfx_bank()
	play_stage_bgm()


func _create_bgm_player(node_name: String, path: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = node_name
	p.bus = "Master"
	p.volume_db = SILENT_DB
	if ResourceLoader.exists(path):
		var stream := load(path)
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		elif stream is AudioStreamWAV:
			var wav := stream as AudioStreamWAV
			if wav.loop_mode == AudioStreamWAV.LOOP_DISABLED:
				wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		p.stream = stream
	p.finished.connect(func():
		if p.stream != null:
			if (node_name == "BgmStagePlayer" and _current_track == "stage") or (node_name == "BgmBossPlayer" and _current_track == "boss"):
				p.play()
	)
	add_child(p)
	return p


func set_chapter_mood(ch_idx: int) -> void:
	_chapter_idx = clampi(ch_idx, 0, CHAPTER_BGM_PITCH.size() - 1)
	if _stage_player:
		_stage_player.pitch_scale = CHAPTER_BGM_PITCH[_chapter_idx]


func set_boss_phase(phase: int) -> void:
	_boss_phase = clampi(phase, 1, 3)
	if _boss_player:
		var pitches := [1.0, 1.045, 1.095]
		_boss_player.pitch_scale = pitches[_boss_phase - 1]


func set_master_volume(vol: float) -> void:
	master_volume = clampf(vol, 0.0, 1.0)
	if master_volume > 0.01 and is_muted:
		is_muted = false
	_apply_bus_audio()
	audio_settings_changed.emit(is_muted, master_volume)


func set_sound_muted(muted: bool) -> void:
	is_muted = muted
	_apply_bus_audio()
	audio_settings_changed.emit(is_muted, master_volume)


func toggle_mute() -> bool:
	set_sound_muted(not is_muted)
	return is_muted


func _apply_bus_audio() -> void:
	var bus_idx := AudioServer.get_bus_index("Master")
	if bus_idx < 0:
		return
	var effective_mute := is_muted or master_volume <= 0.005
	AudioServer.set_bus_mute(bus_idx, effective_mute)
	if not effective_mute:
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(clampf(master_volume, 0.005, 1.0)))


func play_stage_bgm() -> void:
	set_boss_phase(1)
	_switch_track("stage")


func play_boss_bgm() -> void:
	set_boss_phase(1)
	_switch_track("boss")


func play_sfx(sfx_name: String, volume_db: float = 0.0, pitch_jitter: float = 0.05) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var stream := _sfx_bank.get(sfx_name) as AudioStream
	if stream == null or _sfx_pool.is_empty():
		return
	var now_ms := Time.get_ticks_msec()
	var prev_ms := int(_sfx_last_ms.get(sfx_name, 0))
	if now_ms - prev_ms < 32:
		return
	_sfx_last_ms[sfx_name] = now_ms

	var voice := _sfx_pool[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_pool.size()
	voice.stream = stream
	voice.volume_db = clampf(volume_db + SFX_MASTER_BOOST_DB, -14.0, 3.5)
	voice.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	voice.play()


func _switch_track(target: String) -> void:
	if DisplayServer.get_name() == "headless":
		_current_track = target
		return
	if _current_track == target:
		var active := _boss_player if target == "boss" else _stage_player
		if active and active.stream != null and not active.playing:
			active.volume_db = TARGET_VOLUME_DB
			active.play()
		return

	_current_track = target
	var incoming := _boss_player if target == "boss" else _stage_player
	var outgoing := _stage_player if target == "boss" else _boss_player

	if incoming and incoming.stream != null:
		if not incoming.playing:
			incoming.volume_db = SILENT_DB
			incoming.play()

	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()

	_fade_tween = create_tween().set_parallel(true)
	if incoming:
		_fade_tween.tween_property(incoming, "volume_db", TARGET_VOLUME_DB, CROSSFADE_SEC)
	if outgoing and outgoing.playing:
		_fade_tween.tween_property(outgoing, "volume_db", SILENT_DB, CROSSFADE_SEC)
		_fade_tween.chain().tween_callback(func():
			if _current_track == target and outgoing.playing:
				outgoing.stop()
		)


# ===================== NẠP NGÂN HÀNG SFX TỪ FILE WAV =====================

func _load_sfx_bank() -> void:
	_sfx_bank.clear()
	for sfx_name in SFX_NAMES:
		var path := SFX_DIR + sfx_name + ".wav"
		if not ResourceLoader.exists(path):
			push_warning("AudioManager: Missing SFX file at %s" % path)
			continue
		var stream := load(path) as AudioStream
		if stream == null:
			push_warning("AudioManager: Failed to load SFX at %s" % path)
			continue
		if stream is AudioStreamWAV:
			(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_DISABLED
		_sfx_bank[sfx_name] = stream

	for alias_key in SFX_ALIASES.keys():
		var target_key: String = SFX_ALIASES[alias_key]
		if _sfx_bank.has(target_key):
			_sfx_bank[alias_key] = _sfx_bank[target_key]
		else:
			push_warning("AudioManager: Missing alias target '%s' for '%s'" % [target_key, alias_key])
